#!/usr/bin/env python3
"""Fan the "All Outputs" sink out to every connected hardware output.

Selecting "All Outputs" plays through everything. Selecting any real output
(e.g. the built-in speakers) is normal, exclusive routing — the fan-out links
are torn down again.

This is a self-healing patchbay: instead of remembering links, it re-reads the
live PipeWire graph and makes the fan-out links match what *should* be there.
A device disappearing and coming back with a new node id therefore just works,
and so does switching the default output. Virtual sinks (Easy Effects, the
"All Outputs" sink itself, Steam/Sunshine) are never targets.

Per-device volume stays independent because a sink's monitor ports are
pre-fader (`monitor.channel-volumes` defaults to false), so each receiving
device applies its own volume to the copied signal instead of inheriting the
source's.

Reconciliation is event-driven: `pw-link --monitor` reports port/link changes
and `pw-metadata --monitor` reports default-output changes. Both are silent
unless something actually changes (including during playback), plus a slow
safety poll, so this costs nothing while idle or listening to music.
"""

import json
import os
import select
import selectors
import subprocess
import sys
import time

SAFETY_POLL_SECONDS = 10
# The virtual sink that triggers fan-out. PipeWire does not merge
# `context.objects` from config drop-ins, so this daemon creates the sink
# itself (and recreates it after a PipeWire restart).
FANOUT_SINK = "all_outputs"
SINK_ARGS = (
    "{ factory.name = support.null-audio-sink"
    " node.name = all_outputs"
    ' node.description = "All Outputs"'
    " media.class = Audio/Sink"
    " object.linger = true"
    " monitor.channel-volumes = true"
    " audio.position = [ FL FR ] }"
)
# Physical outputs only: ALSA (built-in speakers, HDMI, USB-C DACs/cards) and
# Bluetooth. Everything else is virtual and must not be a fan-out target.
OUTPUT_PREFIXES = ("alsa_output.", "bluez_output.")


def run(args):
    return subprocess.run(args, capture_output=True, text=True, check=False)


def default_sink_name(dump):
    for obj in dump:
        if obj.get("type") != "PipeWire:Interface:Metadata":
            continue
        if (obj.get("props") or {}).get("metadata.name") != "default":
            continue
        for item in obj.get("metadata", []):
            if item.get("key") != "default.audio.sink":
                continue
            value = item.get("value")
            if isinstance(value, dict):
                return value.get("name", "")
            if isinstance(value, str):
                try:
                    return json.loads(value).get("name", "")
                except json.JSONDecodeError:
                    return ""
    return ""


def reconcile():
    proc = run(["pw-dump"])
    if proc.returncode != 0 or not proc.stdout.strip():
        return
    dump = json.loads(proc.stdout)

    nodes = {}
    for obj in dump:
        if obj.get("type") != "PipeWire:Interface:Node":
            continue
        props = (obj.get("info") or {}).get("props") or {}
        name = props.get("node.name", "")
        is_sink = props.get("media.class") == "Audio/Sink"
        nodes[obj.get("id")] = {
            "name": name,
            "is_sink": is_sink,
            "is_output": is_sink and name.startswith(OUTPUT_PREFIXES),
        }

    if not any(node["name"] == FANOUT_SINK for node in nodes.values()):
        run(["pw-cli", "create-node", "adapter", SINK_ARGS])
        return

    ports_by_id = {}
    for obj in dump:
        if obj.get("type") != "PipeWire:Interface:Port":
            continue
        props = (obj.get("info") or {}).get("props") or {}
        try:
            node_id = int(props.get("node.id"))
        except (TypeError, ValueError):
            continue
        ports_by_id[obj.get("id")] = (node_id, props.get("port.name", ""))

    sink_ids = {nid for nid, node in nodes.items() if node["is_sink"]}
    output_ids = {nid for nid, node in nodes.items() if node["is_output"]}

    default_name = default_sink_name(dump)
    source = next(
        (nid for nid, node in nodes.items() if node["is_sink"] and node["name"] == default_name),
        None,
    )

    # Fan out only when "All Outputs" is the default. Selecting a real output
    # is exclusive: desired stays empty and any stale fan-out is removed.
    desired = set()
    if source is not None and nodes[source]["name"] == FANOUT_SINK:
        source_ports = [p for p in ports_by_id.values() if p[0] == source]
        for target in (nid for nid in output_ids if nid != source):
            target_ports = {p[1] for p in ports_by_id.values() if p[0] == target}
            for _, port_name in source_ports:
                if not port_name.startswith("monitor_"):
                    continue
                playback = "playback_" + port_name[len("monitor_"):]
                if playback in target_ports:
                    desired.add((source, port_name, target, playback))

    managed = []
    existing = set()
    for obj in dump:
        if obj.get("type") != "PipeWire:Interface:Link":
            continue
        props = (obj.get("info") or {}).get("props") or {}
        try:
            out_node = int(props.get("link.output.node"))
            in_node = int(props.get("link.input.node"))
            out_port = ports_by_id[int(props.get("link.output.port"))]
            in_port = ports_by_id[int(props.get("link.input.port"))]
        except (TypeError, ValueError, KeyError):
            continue
        # Only monitor -> hardware-output-playback links are ours to manage;
        # app streams and other links are left untouched.
        if in_node in output_ids and out_node in sink_ids:
            key = (out_port[0], out_port[1], in_port[0], in_port[1])
            managed.append((obj.get("id"), key))
            existing.add(key)

    for link_id, key in managed:
        if key not in desired:
            run(["pw-link", "-d", str(link_id)])

    for out_node, out_port_name, in_node, in_port_name in sorted(desired - existing):
        run(["pw-link", f"{out_node}:{out_port_name}", f"{in_node}:{in_port_name}"])


def drain(stream, seconds):
    """Consume whatever a monitor has queued, coalescing bursts of events."""
    data = b""
    deadline = time.monotonic() + seconds
    while True:
        timeout = max(0.0, deadline - time.monotonic())
        ready, _, _ = select.select([stream], [], [], timeout)
        if not ready:
            return data
        try:
            chunk = os.read(stream.fileno(), 1 << 16)
        except BlockingIOError:
            continue
        if not chunk:
            return data
        data += chunk


def watch():
    """Reconcile on graph or default-sink changes, plus a slow safety poll."""
    procs = {
        "links": subprocess.Popen(
            ["pw-link", "-l", "-m"],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        ),
        "default": subprocess.Popen(
            ["pw-metadata", "-m", "-n", "default"],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        ),
    }
    selector = selectors.DefaultSelector()
    for kind, proc in procs.items():
        os.set_blocking(proc.stdout.fileno(), False)
        selector.register(proc.stdout, selectors.EVENT_READ, kind)
    try:
        last_safety_poll = time.monotonic()
        while all(proc.poll() is None for proc in procs.values()):
            events = selector.select(timeout=5.0)
            if not events:
                if time.monotonic() - last_safety_poll >= SAFETY_POLL_SECONDS:
                    reconcile()
                    last_safety_poll = time.monotonic()
                continue
            should_reconcile = False
            for key, _ in events:
                data = drain(key.fileobj, 0.2)
                if key.data == "links":
                    should_reconcile = True
                elif b"default.audio.sink" in data:
                    # Other default metadata (mic, camera) does not matter.
                    should_reconcile = True
            if should_reconcile:
                reconcile()
                last_safety_poll = time.monotonic()
    finally:
        for proc in procs.values():
            proc.terminate()
            try:
                proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                proc.kill()
        selector.close()


def main():
    while True:
        try:
            reconcile()
            watch()
        except Exception as exc:  # keep running across transient graph errors
            print(f"audio-fanout: {exc}", file=sys.stderr)
        # The monitor exited; re-establish it shortly.
        time.sleep(2)


if __name__ == "__main__":
    main()

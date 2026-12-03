#!/usr/bin/env bash
# Add or update plugins in the flake-pinned plugin tree.
#
#   ./update.sh                       # refresh npmDepsHash from the current lockfile
#   ./update.sh opencode-foo@1.2.3    # add/update a plugin, then refresh the hash
#   ./update.sh --latest              # bump every plugin to its latest allowed version
#
# Plugin names are the npm packages listed under "dependencies" in package.json;
# default.nix turns each one into an OpenCode plugins entry automatically.
set -euo pipefail
cd "$(dirname "$0")"

if (($#)); then
  npm install --package-lock-only --ignore-scripts --no-audit --no-fund "$@"
fi

hash=$(nix run nixpkgs#prefetch-npm-deps -- package-lock.json | tail -n 1)
sed -i "s|npmDepsHash = \"[^\"]*\";|npmDepsHash = \"$hash\";|" ../default.nix
echo "npmDepsHash = \"$hash\""

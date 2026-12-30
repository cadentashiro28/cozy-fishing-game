#!/usr/bin/env bash
# Puts the newest released version on your race server, or updates it. Races in progress are cut off.
# Use: row deploy root@your-server
set -euo pipefail
here="$(dirname "$(readlink -f "$0")")"
cd "$here/.."
where="${1:-}"
if [ -z "$where" ] || [[ "$where" = -* ]]; then
	echo "Say where, for example: row deploy root@203.0.113.5" >&2
	exit 2
fi

files="$(mktemp -d)"
trap 'rm -r "$files"' EXIT
gh release download --pattern CozyFishingGame-linux.zip --dir "$files"
cp "$here/install-race-server.sh" "$here/cozy-race-server.service" "$files"
there="$(ssh "$where" mktemp -d)"
scp -q "$files"/* "$where:$there/"
ssh -t "$where" "cd '$there' && if [ \$(id -u) = 0 ]; then bash install-race-server.sh; else sudo bash install-race-server.sh; fi; result=\$?; rm -r '$there'; exit \$result"

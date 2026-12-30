#!/usr/bin/env bash
# Runs on the server, as root, sent there by deploy.sh. Works on Ubuntu and Debian.
set -euo pipefail
home=/opt/cozy-race-server

command -v unzip > /dev/null || { apt-get update -qq && apt-get install -y -qq unzip; }
mkdir -p "$home"
unzip -qo CozyFishingGame-linux.zip -d "$home/new"
chmod 755 "$home/new" "$home/new/CozyFishingGame.x86_64"
mv -f "$home/new/CozyFishingGame.x86_64" "$home/CozyFishingGame.x86_64"
rm -r "$home/new"
install -m 644 cozy-race-server.service /etc/systemd/system/
if command -v ufw > /dev/null && ufw status | grep -q "Status: active"; then
	ufw allow 24680/udp
fi
systemctl daemon-reload
systemctl enable --quiet cozy-race-server
systemctl restart cozy-race-server
sleep 3
systemctl is-active --quiet cozy-race-server || { journalctl -u cozy-race-server -n 20 --no-pager; exit 1; }
echo "The race server is running on UDP port 24680, and starts by itself if the computer restarts."

#!/bin/bash
# Installs the key press counter for the dock mascot.
set -euo pipefail
[ "$EUID" -eq 0 ] || { echo "Run this with sudo."; exit 1; }
here=$(dirname "$(readlink -f "$0")")
install -Dm755 "$here/niralia-typing" /usr/local/lib/niralia-typing
install -Dm644 "$here/niralia-typing.service" /etc/systemd/system/niralia-typing.service
systemctl daemon-reload
systemctl enable niralia-typing.service
systemctl restart niralia-typing.service
sleep 1
systemctl is-active niralia-typing.service
cat /run/niralia-typing/count
echo "Done."

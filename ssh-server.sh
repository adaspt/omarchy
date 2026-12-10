#!/usr/bin/env bash
# Optional: an SSH server, for machines I want to log in to from elsewhere. Run it any time after
# 3-config.sh. Safe to run again any time, which also picks up keys added to GitHub since.
#   - the OpenSSH server running and started at boot
#   - my GitHub account's public keys in ~/.ssh/authorized_keys
#   - password logins off, so only those keys get in
#   - port 22 open in the firewall, rate limited against brute force
# To turn it all off again: omarchy remove security sshd
set -euo pipefail

die() { echo "$*" >&2; exit 1; }

[[ $EUID -ne 0 ]] || die "Run this as your normal user, not root."
command -v omarchy >/dev/null || die "Omarchy isn't installed."

# Omarchy's own setup. It turns off passwords only once a key is authorized, and opens the port
# only after that, so a failed key fetch leaves the machine as it was.
echo "==> Setting up the SSH server"
omarchy setup security sshd --gh-keys adaspt

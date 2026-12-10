#!/usr/bin/env bash
# Apps on Omarchy, any machine. Run it after 1-lenovo.sh on the ThinkPad, first on other machines. Safe to run again any time.
#   - Omarchy's preinstalled apps removed, as Remove > Preinstalls in its menu does
#   - the whole system updated
#   - age, yazi, qBittorrent, nano, VS Code, Claude Code, Codex CLI and T3 Code installed
set -euo pipefail

restart=0

die() { echo "$*" >&2; exit 1; }

[[ $EUID -ne 0 ]] || die "Run this as your normal user, not root."
command -v omarchy >/dev/null || die "Omarchy isn't installed."
[[ -t 0 ]] || die "Run it in a terminal: removing the preinstalls asks you to confirm."

# Every web app and terminal-app launcher, and Omarchy's own apps such as LibreOffice, Obsidian,
# Pinta and Omacut. It asks first, and marks it done in ~/.local/state/omarchy/preinstalls-removed,
# so this runs once. To get them back: omarchy install preinstalls
if [[ ! -f $HOME/.local/state/omarchy/preinstalls-removed ]]; then
    echo "==> Removing Omarchy's preinstalled apps"
    omarchy remove preinstalls
fi

# Before installing anything: Omarchy's installers run pacman -S without refreshing the package
# lists, which on a fresh install are as old as the ISO, so they'd fetch versions mirrors no
# longer have, or old ones against newer libraries. After the removal, so as not to update what
# it removes. Omarchy's update takes a snapshot first, updates AUR packages and runs its
# migrations; -y skips its prompts, and a reboot it needs waits until this script is done.
echo "==> Updating the system"
omarchy update -y
# What Omarchy checks too: the running kernel's modules belong to no package once it's updated
modules=/usr/lib/modules/$(uname -r)/modules.builtin
pacman -Qo -- "$modules" &>/dev/null || restart=1

# age decrypts the secrets archive in OneDrive's Backup/
echo "==> Installing age, yazi, qBittorrent and nano"
omarchy pkg add age yazi qbittorrent nano

# Each of these only when missing: Omarchy's installers overwrite their config every time they run.
# The VS Code one writes ~/.vscode/argv.json (the keyring) and ~/.config/Code/User/settings.json
# (no self-updates, as pacman updates it), sets the Omarchy theme, then opens VS Code.
if ! omarchy pkg present visual-studio-code-bin; then
    echo "==> Installing VS Code"
    omarchy install editor vscode
fi

if ! omarchy install ai cli --check claude; then
    echo "==> Installing Claude Code"
    omarchy install ai cli claude
fi

if ! omarchy install ai cli --check codex; then
    echo "==> Installing the Codex CLI"
    omarchy install ai cli codex
fi

# An AppImage, not a package, in ~/.local/share/t3code. Stable rather than nightly
if [[ ! -e $HOME/.local/share/t3code/T3-Code.AppImage ]]; then
    echo "==> Installing T3 Code"
    omarchy install ai t3 code stable --no-launch
fi

echo
if (( restart )); then
    echo "Done. The kernel was updated: restart before long, after 4-onedrive.sh if that's next."
else
    echo "Done."
fi

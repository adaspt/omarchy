#!/usr/bin/env bash
# OneDrive, then what to restore from it. Run it after 3-config.sh, in a terminal. Safe to run again any time.
#   - OneDrive in ~/OneDrive, only the folders in config/onedrive/sync_list, kept in sync by a user
#     service. It asks you to sign in: open the link it prints in the browser, sign in, then paste
#     the address of the blank page you land on. Logs: journalctl --user -u onedrive -f
#   - from its Backup/: SSH keys and config from the encrypted secrets.tar.gz.age, which asks for
#     its passphrase, and Microsoft fonts
#   - the SSH agent
# To update the archive, see "Secrets archive" in ~/Projects/personal/dotfiles/README.md
set -euo pipefail

REPO_DIR=$(dirname "$(readlink -f "$0")")
CONFIG_DIR=$HOME/.config/onedrive
BACKUP=$HOME/OneDrive/Backup
restart=0

die() { echo "$*" >&2; exit 1; }

[[ $EUID -ne 0 ]] || die "Run this as your normal user, not root."
[[ -d $REPO_DIR/config/onedrive ]] || die "Run it from the repo: ~/Projects/personal/omarchy/4-onedrive.sh"
command -v omarchy >/dev/null || die "Omarchy isn't installed."
command -v age >/dev/null || die "age isn't installed: run 2-packages.sh first."
[[ -t 0 ]] || die "Run it in a terminal: signing in and the passphrase need you to type."

# abraunegg's client, from the AUR; Arch's own repos don't have it
echo "==> Installing the OneDrive client"
omarchy pkg aur add onedrive-abraunegg

# Copied, not linked: after a change to these, the client refuses to sync until --resync
mkdir -p "$CONFIG_DIR"
for f in config sync_list; do
    if [[ ! -f $CONFIG_DIR/$f ]]; then
        cp "$REPO_DIR/config/onedrive/$f" "$CONFIG_DIR/$f"
    elif ! cmp -s "$REPO_DIR/config/onedrive/$f" "$CONFIG_DIR/$f"; then
        echo "Note: $CONFIG_DIR/$f differs from the repo's, keeping it. To use the repo's, copy it, then: onedrive --sync --resync" >&2
    fi
done

# The service running means signing in and the first sync are done
if ! systemctl --user is-enabled --quiet onedrive; then
    if [[ ! -f $CONFIG_DIR/refresh_token ]]; then
        echo "==> Signing in to OneDrive"
        echo "Open the link below in the browser, sign in, then paste the address of the blank page you land on."
        onedrive || true  # exits non-zero, as it wasn't told to sync
        [[ -f $CONFIG_DIR/refresh_token ]] || die "OneDrive sign-in failed."
    fi

    # Backup/ first, as the rest of this script restores from it; the service syncs the rest.
    # --resync, as a first sync with a sync_list has no saved state yet
    echo "==> Syncing OneDrive Backup/"
    onedrive --sync --single-directory Backup --resync --resync-auth
    systemctl --user enable --now onedrive
fi
[[ -d $BACKUP ]] || die "$BACKUP not found. Is OneDrive synced? See: journalctl --user -u onedrive"

mkdir -p "$HOME/.ssh"

# Only when there's no key yet, so a rerun asks for no passphrase. Decrypted into
# $XDG_RUNTIME_DIR, which is in memory, so the secrets never touch the disk outside ~/.ssh.
# The archive also holds the VPN config, which stays in it for now.
if [[ ! -f $HOME/.ssh/id_ed25519 ]]; then
    archive=$BACKUP/secrets.tar.gz.age
    [[ -f $archive ]] || die "$archive not found. Is OneDrive synced? See: journalctl --user -u onedrive"
    echo "==> Decrypting the secrets archive: enter its passphrase"
    secrets=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/secrets.XXXXXX")
    trap 'rm -rf "$secrets"' EXIT
    age --decrypt "$archive" | tar -xz -C "$secrets" ssh
    echo "==> Copying SSH keys and config to ~/.ssh"
    cp -r "$secrets/ssh/." "$HOME/.ssh/"
fi
chmod -R go-rwx "$HOME/.ssh"

# gcr-ssh-agent: asks for a key's passphrase in a dialog, once, and can keep it in the keyring
if [[ ! -f $HOME/.config/environment.d/90-gcr-ssh-agent.conf ]]; then
    echo "==> Turning on the SSH agent"
    omarchy setup security ssh agent >/dev/null
    restart=1
fi

# Into a folder of their own, so they can be told apart from fonts installed later
if [[ -d $BACKUP/fonts ]] && ! diff -rq "$BACKUP/fonts" "$HOME/.local/share/fonts/backup" &>/dev/null; then
    echo "==> Copying fonts from OneDrive"
    mkdir -p "$HOME/.local/share/fonts/backup"
    cp -r "$BACKUP/fonts/." "$HOME/.local/share/fonts/backup/"
    fc-cache -f
fi

echo
if (( restart )); then
    echo "Done. Log out and back in, so every app can use the SSH agent."
else
    echo "Done."
fi
echo "OneDrive keeps syncing the rest in the background: journalctl --user -u onedrive -f"

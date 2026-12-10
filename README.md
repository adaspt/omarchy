# Omarchy setup

My settings on top of [Omarchy](https://omarchy.org/). Replaces `~/Projects/personal/dotfiles`, which
set up plain Arch with GNOME.

## Setup

Install Omarchy, then clone over HTTPS, as the SSH key only arrives in step 4:

```sh
git clone https://github.com/adaspt/omarchy.git ~/Projects/personal/omarchy
```

Run the scripts in order from a terminal in the Omarchy desktop, as your normal user. Each is safe to
run again, and its header comment lists everything it changes.

1. `./1-lenovo.sh`: ThinkPad only, first, then restart. Switches to the xe graphics driver, as
   without it the laptop sometimes restarts by itself. Also turns off the defective NVIDIA GPU, stops
   USB waking it from suspend and names it `adas-lenovo`.
2. `./2-packages.sh`: removes Omarchy's preinstalled apps after asking, updates the system, and
   installs age, yazi, qBittorrent, nano, VS Code, Claude Code, Codex CLI and T3 Code.
3. `./3-config.sh`: links `config/home` into `~`, merges in my Claude Code settings, and sets the
   power profile, keyboard layouts (US and Lithuanian, SUPER+I switches), idle timings, bar clock and
   UK formats.
4. `./4-onedrive.sh`: signs in to OneDrive and syncs it, then restores SSH keys, the SSH agent and
   Microsoft fonts from its `Backup/` folder. Asks for the secrets archive's passphrase.
5. Restart, or just log out and back in if the kernel wasn't updated.

Optional, any time after step 3:

- `./dev.sh`, for .NET 10, `dotnet ef`, Azure CLI and Azure Functions Core Tools.
- `./ssh-server.sh`, to log in to this machine over SSH with my GitHub account's keys. Passwords are
  turned off. `omarchy remove security sshd` turns it off again.

## Changing config

Files in `config/home` are linked into `~`, so editing `~/.bashrc`, `~/.config/starship.toml` and the
rest edits the repo. To add one, put it at the same path in `config/home` and run `./3-config.sh`. A
file already there is kept as `NAME.bak.TIMESTAMP`.

Claude Code's settings and OneDrive's config are copied instead: edit the repo's copy, then run the
script again.

## Troubleshooting

- ThinkPad graphics: `lspci -k -d 8086::0300` shows `Kernel driver in use: xe`, and `lspci -d 10de:`
  shows nothing. Back to i915: `sudo omarchy-boot-cmdline unset xe && sudo omarchy-boot-rebuild`,
  then restart
- OneDrive: `journalctl --user -u onedrive -f`
- SSH: `ssh -T git@github.com` greets you by name
- Hyprland: `hyprctl configerrors` shows nothing
- Back to Omarchy's version of a config file: `omarchy refresh config hypr/NAME`
- Undo an update: `omarchy update` takes a snapshot first, and the boot menu can start from one
- Preinstalled apps back: `omarchy install preinstalls`

## Still to do

Restore the VPN config and the wallpapers from OneDrive's `Backup/`.

# Omarchy setup

My setup on top of [Omarchy](https://omarchy.org/): its defaults where they're good enough, my
settings where they aren't. It replaces `~/Projects/personal/dotfiles`, which set up plain Arch with GNOME.

## Run order

Install Omarchy, put this repo in `~/Projects/personal/omarchy`, then run the scripts from a terminal
in the Omarchy desktop, as your normal user. Each is safe to run again any time.

1. **ThinkPad only:** `./1-lenovo.sh`, then **restart**. First, before anything else: without the xe
   graphics driver it sometimes restarts by itself. It also switches off the defective NVIDIA GPU,
   stops USB waking it from suspend, and names it `adas-lenovo`.
2. `./2-packages.sh`: asks you to confirm removing Omarchy's preinstalled apps, updates the whole
   system, then installs mine.
3. `./3-config.sh`: links `config/home` into `~` and applies my desktop settings.
4. `./4-onedrive.sh`: asks you to sign in to OneDrive, syncs it, then restores from its `Backup/`
   folder. It asks for the secrets archive's passphrase.
5. **Restart**, or log out and back in if `2-packages.sh` didn't update the kernel. That brings in
   the UK formats, the SSH agent and the new kernel.

Optional, any time after step 3: `./dev.sh`, for .NET 10, `dotnet ef` and the Azure tools.

The repo isn't on GitHub yet, so copy it to a new machine yourself, such as from a USB stick or with
`scp`. Once it's pushed, clone it over HTTPS, as the SSH key only arrives in step 4.

## What goes where

| Script | Changes |
|---|---|
| `1-lenovo.sh` | `config/lenovo/etc` copied to `/etc`, Omarchy's NVIDIA driver removed, kernel arguments for xe, boot images rebuilt |
| `2-packages.sh` | Preinstalled apps removed; age, yazi, qBittorrent, nano, VS Code, Codex CLI and T3 Code installed |
| `3-config.sh` | Every file in `config/home` linked into `~`; `config/claude/settings.json` merged into Claude Code's; power profile, keyboard layouts (US and Lithuanian, SUPER+I switches), idle timings, the bar's clock and UK formats set through Omarchy |
| `4-onedrive.sh` | OneDrive client and service; SSH keys and config, the SSH agent and Microsoft fonts from `Backup/` |
| `dev.sh` | .NET 10 SDK and ASP.NET, Azure CLI, Azure Functions Core Tools, `dotnet ef` |

Files in `config/home` are linked, so editing `~/.bashrc`, `~/.gitconfig`, `~/.agents/AGENTS.md`,
`~/.config/starship.toml` (the prompt) or the Hyprland files in `~/.config/hypr` edits the repo. To add one, put it in `config/home` at the same
path and run `./3-config.sh`. A file already there is kept as `NAME.bak.TIMESTAMP`.

Claude Code's settings and OneDrive's config are copied, not linked: edit the repo's copy, then run
the script again. OneDrive keeps a config that differs from the repo's, and says so.

## Checks and troubleshooting

- ThinkPad: `lspci -k -d 8086::0300` shows `Kernel driver in use: xe`, and `lspci -d 10de:` shows
  nothing. Back to i915: `sudo omarchy-boot-cmdline unset xe && sudo omarchy-boot-rebuild`, then restart
- OneDrive: `journalctl --user -u onedrive -f`
- SSH: `ssh -T git@github.com` greets you by name
- Hyprland: `hyprctl configerrors` shows nothing. Back to Omarchy's version of a file:
  `omarchy refresh config hypr/NAME`
- Undo an update: `omarchy update` takes a snapshot first, and the boot menu can start from one
- Preinstalled apps back: `omarchy install preinstalls`

## Not here

Omarchy's own installers cover these, so there's no script: `omarchy install gaming steam` and
`omarchy install gaming geforce-now`. The VPN config and the wallpapers in OneDrive's `Backup/` aren't
restored yet.

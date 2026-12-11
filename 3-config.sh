#!/usr/bin/env bash
# My settings on Omarchy, any machine. Run it after 2-packages.sh, from a terminal in the Omarchy
# desktop. Safe to run again any time, such as after editing a file in config/home.
#   - every file in config/home linked to the same place in ~, so editing either edits the repo.
#     A file that was there goes to NAME.bak.TIMESTAMP first
#       .gitconfig: read after Omarchy's ~/.config/git/config, so it wins where they differ;
#         Omarchy's other settings, such as its aliases, still apply
#       .nanorc: syntax highlighting in nano, which .gitconfig makes git's editor
#       .bashrc: Omarchy's, with my editor, aliases and dotnet settings after its defaults
#       .config/starship.toml: Omarchy's prompt, plus ahead/behind arrows for git and the
#         hostname over SSH. Omarchy only copies its version in on install. Back to it:
#         omarchy refresh config starship.toml
#       .agents/AGENTS.md: instructions for every coding agent. Omarchy links it into each one,
#         as ~/.claude/CLAUDE.md, ~/.codex/AGENTS.md and so on
#       .config/hypr: Hyprland overrides, only the files there. Omarchy keeps its own files in
#         ~/.config/hypr too, and its updates write to them. Back to Omarchy's version of one:
#         omarchy refresh config hypr/NAME
#   - config/claude/settings.json merged into Claude Code's settings
#   - balanced power profile, plugged in and on battery
#   - US and Lithuanian keyboard layouts, switched with Omarchy's SUPER+I
#   - screensaver after 8 minutes idle, lock and screen off after 10
#   - the bar's clock as "Tue 8 Dec 20:30"
#   - UK formats for dates, times, numbers and units, with the interface still in US English
set -euo pipefail

REPO_DIR=$(dirname "$(readlink -f "$0")")
HOME_DIR=$REPO_DIR/config/home
restart=0

die() { echo "$*" >&2; exit 1; }

[[ $EUID -ne 0 ]] || die "Run this as your normal user, not root."
[[ -d $HOME_DIR ]] || die "Run it from the repo: ~/Projects/personal/omarchy/3-config.sh"
command -v omarchy >/dev/null || die "Omarchy isn't installed."
[[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || die "Run it from a terminal in the Omarchy desktop: it changes the running session."

echo "==> Linking config/home into ~"
while IFS= read -r -d '' src; do
    dest=$HOME/${src#"$HOME_DIR/"}
    [[ $(readlink "$dest" 2>/dev/null) == "$src" ]] && continue
    if [[ -e $dest || -L $dest ]]; then
        backup=$dest.bak.$(date +%s)
        echo "Moving the old $dest to $backup"
        mv "$dest" "$backup"
    fi
    echo "Linking $dest"
    mkdir -p "$(dirname "$dest")"
    ln -s "$src" "$dest"
done < <(find "$HOME_DIR" -type f -print0)

# Hyprland picks up a saved file by itself, but not a new link, and a reload shows any mistakes
hyprctl reload >/dev/null
errors=$(hyprctl configerrors)
[[ -z ${errors//[[:space:]]/} ]] || die "Hyprland reports config errors: $errors"

# Merged, not linked: Claude Code rewrites the file when settings change in /config, and Omarchy
# keeps a hook in it that reports Claude's state to Herdr. Keys set in the repo's file win;
# everything else stays.
echo "==> Merging config/claude/settings.json into Claude Code's settings"
settings=$HOME/.claude/settings.json
mkdir -p "$(dirname "$settings")"
[[ -s $settings ]] || echo '{}' >"$settings"
merged=$(jq -s '.[0] * .[1]' "$settings" "$REPO_DIR/config/claude/settings.json")
if [[ $merged != "$(jq . "$settings")" ]]; then
    cp "$settings" "$settings.bak.$(date +%s)"
    printf '%s\n' "$merged" >"$settings"
    echo "Updated $settings"
fi

# Omarchy remembers a profile per power source and applies it when that changes.
# With none saved it picks performance when plugged in.
echo "==> Using the balanced power profile"
omarchy powerprofiles set ac balanced
omarchy powerprofiles set battery balanced

# The same step as ticking them in `omarchy setup keyboard`: it saves them to
# ~/.config/omarchy/keyboard-layouts for Hyprland, and sets fcitx5's running input group,
# which SUPER+I cycles through. US first, so it's the one in use after login.
echo "==> Using the US and Lithuanian keyboard layouts"
if [[ $(cat ~/.config/omarchy/keyboard-layouts 2>/dev/null) != $'XKBLAYOUT=us,lt\nXKBVARIANT=,' ]]; then
    /usr/bin/python3 "${OMARCHY_PATH:-/usr/share/omarchy}/default/input-methods/typing_setup.py" apply keyboard \
        '{"catalog":{"us":"English (US)","lt":"Lithuanian"},"overrides":{}}' \
        '["English (US)","Lithuanian"]' >/dev/null
fi

# Omarchy's idle has two steps: a screensaver, then the lock, which also turns the screens off.
# Seconds since the last input; its defaults are 150 and 300. The shell reloads shell.json on save.
echo "==> Setting the idle timings"
shell_json=$HOME/.config/omarchy/shell.json
[[ -f $shell_json ]] || die "$shell_json is missing: omarchy refresh shell puts it back."
idle='{"screensaver": 480, "lock": 600}'
if ! jq -e --argjson idle "$idle" '.idle == $idle' "$shell_json" >/dev/null; then
    updated=$(jq --argjson idle "$idle" '.idle = $idle' "$shell_json")
    printf '%s\n' "$updated" >"$shell_json"
fi

# Omarchy's is "Tuesday 20:30". Qt's format codes:
# https://doc.qt.io/qt-6/qml-qtqml-qt.html#formatDateTime-method
echo "==> Setting the bar's clock format"
clock_format="ddd d MMM HH:mm"
if [[ $(omarchy bar get omarchy.clock format) != "$clock_format" ]]; then
    omarchy bar set omarchy.clock format "$clock_format"
fi

# Generates en_GB.UTF-8 when it's missing, which asks for the password, and writes the
# LC_* variables to ~/.config/uwsm/env.d/51-omarchy-region. Apps started from now on use them.
echo "==> Using UK formats"
if [[ $(omarchy region formats) != en-GB ]]; then
    omarchy region formats en-GB
    restart=1
fi

echo
if (( restart )); then
    echo "Done. Log out and back in for every app to use the UK formats, after 4-onedrive.sh if that's next."
else
    echo "Done."
fi

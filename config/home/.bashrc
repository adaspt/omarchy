# Omarchy environment (OMARCHY_PATH + PATH), needed even for non-interactive shells
[[ -r /usr/share/omarchy/default/bash/env-bootstrap ]] && source /usr/share/omarchy/default/bash/env-bootstrap

# If not running interactively, don't do anything else (leave this above the rc source)
[[ $- != *i* ]] && return

# All the default Omarchy aliases and functions
# (don't mess with these directly, just overwrite them here!)
source "$OMARCHY_PATH/default/bash/rc"

# Mine, from config/home/.bashrc in ~/Projects/personal/omarchy (linked by 3-config.sh)

# nano, as Omarchy's editor falls back to vi over SSH. After the rc above, which only
# sets EDITOR when the session hasn't already
export EDITOR=nano
export SUDO_EDITOR=nano

alias cls='clear'
alias ta='tmux new -A -s'  # attach to the named session, or create it
alias grep='grep --color=auto'
alias diff='diff --color=auto'

# yazi, staying in the folder it was in on quitting. builtin cd, not Omarchy's zoxide cd
y() {
    local tmp cwd
    tmp=$(mktemp -t "yazi-cwd.XXXXXX")
    command yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd <"$tmp"
    [[ -n $cwd && $cwd != "$PWD" && -d $cwd ]] && builtin cd -- "$cwd"
    rm -f -- "$tmp"
}

# dotnet global tools, such as dotnet ef, which dev.sh installs
[[ -d $HOME/.dotnet/tools ]] && export PATH="$PATH:$HOME/.dotnet/tools"
# dotnet watch waits up to 1 s, not its default, for the old process to exit on a restart
export DOTNET_WATCH_PROCESS_CLEANUP_TIMEOUT_MS=1000

# dotnetup: begin
if [ -x '/home/adas/.dotnetup/dotnetup' ]; then
    eval "$('/home/adas/.dotnetup/dotnetup' env script --shell bash --dotnet --dotnetup)"
fi
# dotnetup: end

# az login in the LinasAgro Chrome profile
alias lalogin="BROWSER=\"google-chrome-stable --profile-directory='Profile 1'\" az login --tenant efb650c5-adad-4fdc-af31-7390b6f8619c --subscription 6b1947cc-b120-43b3-a816-ff7c0293630d"

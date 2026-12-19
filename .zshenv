##### ENV #####
# Skip Ubuntu's global compinit in /etc/zsh/zshrc (handled with caching in .zshrc)
skip_global_compinit=1

typeset -U path PATH fpath FPATH

export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share"
if [[ $OSTYPE == linux* && -z "${XDG_RUNTIME_DIR:-}" && -d "/run/user/$UID" ]]; then
    export XDG_RUNTIME_DIR="/run/user/$UID"
fi
export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
export EDITOR="nvim"
export VISUAL="nvim"
if [[ $OSTYPE == darwin* ]]; then
    export LANG="${LANG:-en_US.UTF-8}"
else
    export LANG="${LANG:-C.UTF-8}"
fi

[[ -d "$HOME/bin" ]] && path=("$HOME/bin" $path)
[[ -d "$HOME/.local/bin" ]] && path=("$HOME/.local/bin" $path)
[[ -d "$HOME/.opencode/bin" ]] && path=("$HOME/.opencode/bin" $path)
[[ $OSTYPE == darwin* && -d /opt/homebrew/bin ]] && path=(/opt/homebrew/bin /opt/homebrew/sbin $path)
[[ -d "$HOME/.cargo/bin" ]] && path=("$HOME/.cargo/bin" $path)

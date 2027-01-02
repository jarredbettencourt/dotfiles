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
if [[ $OSTYPE == linux* && -z "${SSH_AUTH_SOCK:-}" && -S "${XDG_RUNTIME_DIR:-}/openssh_agent" ]]; then
    export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/openssh_agent"
fi
export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
export EDITOR="nvim"
export VISUAL="nvim"
if [[ $OSTYPE == darwin* ]]; then
    export LANG="${LANG:-en_US.UTF-8}"
else
    export LANG="${LANG:-C.UTF-8}"
fi

typeset -a _prepend_path=()
[[ -d "$HOME/bin" ]] && _prepend_path+=("$HOME/bin")
[[ -d "$HOME/.local/bin" ]] && _prepend_path+=("$HOME/.local/bin")
[[ -d "$HOME/.opencode/bin" ]] && _prepend_path+=("$HOME/.opencode/bin")
[[ $OSTYPE == darwin* && -d /opt/homebrew/bin ]] && _prepend_path+=(/opt/homebrew/bin /opt/homebrew/sbin)
[[ -d "$HOME/.cargo/bin" ]] && _prepend_path+=("$HOME/.cargo/bin")
path=($_prepend_path $path)
unset _prepend_path

# Machine-local untracked secrets/env (sourced here so non-interactive
# shells such as herdr-spawned panes get them too)
[[ -r "$ZDOTDIR/local.zsh" ]] && source "$ZDOTDIR/local.zsh"

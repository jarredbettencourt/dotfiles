# Powerlevel10k instant prompt (must be first)
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# OS-specific settings
case "$OSTYPE" in
  darwin*) [[ -r "$ZDOTDIR/os/darwin.zsh" ]] && source "$ZDOTDIR/os/darwin.zsh" ;;
  linux*)
    if [[ -n ${WSL_INTEROP:-} || -r /proc/sys/fs/binfmt_misc/WSLInterop ]]; then
      [[ -r "$ZDOTDIR/os/wsl.zsh" ]] && source "$ZDOTDIR/os/wsl.zsh"
    else
      [[ -r "$ZDOTDIR/os/linux.zsh" ]] && source "$ZDOTDIR/os/linux.zsh"
    fi ;;
esac

# Completion (cached for 24h; skip_global_compinit=1 is set in ~/.zshenv)
for _comp_dir in /opt/homebrew/share/zsh/site-functions /usr/share/zsh/site-functions /usr/share/zsh/vendor-completions; do
  [[ -d "$_comp_dir" ]] && fpath=("$_comp_dir" $fpath)
done
unset _comp_dir

autoload -Uz compinit
_zcompdump="${ZDOTDIR:-$HOME}/.zcompdump"
typeset -a _zcompdump_stale=( "$_zcompdump"(N.mh+24) )
if [[ ! -f "$_zcompdump" ]] || (( $#_zcompdump_stale )); then
  compinit -d "$_zcompdump"
else
  compinit -C -d "$_zcompdump"
fi
unset _zcompdump _zcompdump_stale

zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
bindkey '^[[Z' reverse-menu-complete
_comp_options+=(globdots)

# History
HISTSIZE=100000
SAVEHIST=$HISTSIZE
HISTFILE="${ZDOTDIR:-$HOME}/.zsh_history"
setopt appendhistory
setopt sharehistory
setopt extendedhistory
setopt histignorealldups

# Directory stack (backs `d` and `1`..`9` aliases)
setopt AUTO_PUSHD
setopt PUSHD_IGNORE_DUPS
setopt PUSHD_SILENT

# Aliases
[[ -r "$ZDOTDIR/.zsh_aliases" ]] && source "$ZDOTDIR/.zsh_aliases"

# Plugins & theme
[[ -r "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && source "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
[[ -r "$ZDOTDIR/plugins/powerlevel10k/powerlevel10k.zsh-theme" ]] && source "$ZDOTDIR/plugins/powerlevel10k/powerlevel10k.zsh-theme"
[[ -f "$ZDOTDIR/.p10k.zsh" ]] && source "$ZDOTDIR/.p10k.zsh"

# Machine-local untracked overrides (never commit)
[[ -r "$ZDOTDIR/local.zsh" ]] && source "$ZDOTDIR/local.zsh"

# Must be sourced last
[[ -r "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && source "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

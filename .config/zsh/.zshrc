# Powerlevel10k instant prompt (must be first)
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# OS-specific settings
case "$OSTYPE" in
  darwin*) [[ -r "$ZDOTDIR/os/darwin.zsh" ]] && source "$ZDOTDIR/os/darwin.zsh" ;;
  linux*)
    [[ -r "$ZDOTDIR/os/linux.zsh" ]] && source "$ZDOTDIR/os/linux.zsh"
    if [[ -n ${WSL_INTEROP:-} || -r /proc/sys/fs/binfmt_misc/WSLInterop ]]; then
      [[ -r "$ZDOTDIR/os/wsl.zsh" ]] && source "$ZDOTDIR/os/wsl.zsh"
    fi ;;
esac

# Vi mode
bindkey -v
bindkey -M viins '^?' backward-delete-char
export KEYTIMEOUT=1

# Cursor shape: block in normal mode, beam in insert mode
autoload -Uz add-zle-hook-widget
_cursor_shape() {
  if [[ $KEYMAP == vicmd ]]; then
    print -n '\e[2 q'
  else
    print -n '\e[6 q'
  fi
}
add-zle-hook-widget zle-keymap-select _cursor_shape
add-zle-hook-widget zle-line-init _cursor_shape

# Edit the current command in $EDITOR with `v` in normal mode
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey -M vicmd v edit-command-line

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
  touch "$_zcompdump" # compinit leaves an unchanged dump's mtime alone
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
setopt hist_ignore_space

# Directory stack (backs `d` and `1`..`9` aliases)
setopt AUTO_PUSHD
setopt PUSHD_IGNORE_DUPS
setopt PUSHD_SILENT

# Aliases
[[ -r "$ZDOTDIR/.zsh_aliases" ]] && source "$ZDOTDIR/.zsh_aliases"

# Plugins & theme
[[ -r "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && source "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
bindkey -M viins '^F' autosuggest-accept
if (( $+commands[fzf] )); then
  _fzf_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/fzf.zsh"
  if [[ ! -r "$_fzf_cache" || "$commands[fzf]" -nt "$_fzf_cache" ]]; then
    mkdir -p "${_fzf_cache:h}"
    fzf --zsh >| "$_fzf_cache" 2>/dev/null || rm -f "$_fzf_cache"
  fi
  [[ -r "$_fzf_cache" ]] && source "$_fzf_cache"
  unset _fzf_cache
fi
bindkey -M viins '^H' backward-kill-word
[[ -r "$ZDOTDIR/plugins/powerlevel10k/powerlevel10k.zsh-theme" ]] && source "$ZDOTDIR/plugins/powerlevel10k/powerlevel10k.zsh-theme"
[[ -f "$ZDOTDIR/.p10k.zsh" ]] && source "$ZDOTDIR/.p10k.zsh"

# Machine-local untracked overrides (never commit)
[[ -r "$ZDOTDIR/local.zsh" ]] && source "$ZDOTDIR/local.zsh"

# Must be sourced last
[[ -r "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && source "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

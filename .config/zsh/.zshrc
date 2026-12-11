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

# Aliases
[[ -r "$ZDOTDIR/.zsh_aliases" ]] && source "$ZDOTDIR/.zsh_aliases"

# Plugins & theme
[[ -r "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && source "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
[[ -r "$ZDOTDIR/plugins/powerlevel10k/powerlevel10k.zsh-theme" ]] && source "$ZDOTDIR/plugins/powerlevel10k/powerlevel10k.zsh-theme"
[[ -f "$ZDOTDIR/.p10k.zsh" ]] && source "$ZDOTDIR/.p10k.zsh"

# Must be sourced last
[[ -r "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && source "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

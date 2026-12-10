autoload -Uz vcs_info
precmd() { vcs_info }

zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:git:*' check-for-changes true
zstyle ':vcs_info:git:*' stagedstr '%F{green}+%f'
zstyle ':vcs_info:git:*' unstagedstr '%F{red}*%f'
zstyle ':vcs_info:git:*' formats ' (%b%u%c)'
zstyle ':vcs_info:git:*' actionformats ' (%b|%a%u%c)'

setopt PROMPT_SUBST

PROMPT='%F{cyan}%~%f%F{yellow}${vcs_info_msg_0_}%f %(?..%F{red}[%?]%f )%(?.%F{green}.%F{red})❯%f '

[[ -r "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && source "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
[[ -r "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && source "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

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

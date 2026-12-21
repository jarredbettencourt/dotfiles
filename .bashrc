# Minimal portable interactive bash fallback (zsh is the primary shell)
case $- in
  *i*) ;;
  *) return ;;
esac

HISTCONTROL=ignoreboth
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s histappend checkwinsize

PS1='\u@\h:\w\$ '

case "$OSTYPE" in
  darwin*) alias ls='ls -G' ;;
  *) alias ls='ls --color=auto' ;;
esac
alias grep='grep --color=auto'
command -v nvim >/dev/null 2>&1 && alias vim='nvim'

[[ -r "$HOME/.bash_aliases" ]] && source "$HOME/.bash_aliases"

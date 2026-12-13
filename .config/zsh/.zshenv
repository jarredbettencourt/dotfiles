# ~/.zshenv exports ZDOTDIR. When a long-lived parent (e.g. herdr, started
# from a login shell) already exports ZDOTDIR, zsh reads this file instead
# of ~/.zshenv — so source it to keep PATH, SSH_AUTH_SOCK, etc. applying.
# Idempotent: PATH is typeset -U and the rest are plain exports.
[[ -f ~/.zshenv ]] && source ~/.zshenv

# Login shell setup (runs after /etc/zprofile, including macOS path_helper)
if [[ $OSTYPE == darwin* ]]; then
  # Direct Homebrew exports avoid spawning `brew shellenv` on every shell start
  if [[ -z "${HOMEBREW_PREFIX:-}" && -x /opt/homebrew/bin/brew ]]; then
    export HOMEBREW_PREFIX="/opt/homebrew"
    export HOMEBREW_CELLAR="/opt/homebrew/Cellar"
    export HOMEBREW_REPOSITORY="/opt/homebrew"
    export MANPATH="/opt/homebrew/share/man${MANPATH+:$MANPATH}:"
    export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"
  fi

  # Re-prepend user and Homebrew bins ahead of /etc/zprofile's path_helper
  [[ -r "$HOME/.zshenv" ]] && source "$HOME/.zshenv"
fi

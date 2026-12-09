# macOS (Apple Silicon) interactive Zsh settings
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

export CLICOLOR=1

# Windows 11 WSL2 interactive Zsh settings

# Start the locked relay if systemd --user isn't already holding the socket
if [[ -x "$HOME/.local/bin/1password-ssh-relay" ]] && command -v socat >/dev/null 2>&1 && ! ss -lnx 2>/dev/null | grep -Fq "${HOME}/.1password/agent.sock"; then
  (setsid "$HOME/.local/bin/1password-ssh-relay" >/dev/null 2>&1 &)
fi

# Add VS Code CLI if Windows PATH interop is disabled (zero 9P cost when already in PATH)
if [[ ":$PATH:" != *"/Microsoft VS Code/bin:"* ]]; then
  typeset -a _vscode_bins=( /mnt/c/Users/*/AppData/Local/Programs/Microsoft\ VS\ Code/bin(N) )
  [[ -n "${_vscode_bins[1]:-}" ]] && path+=("${_vscode_bins[1]}")
  unset _vscode_bins
fi

# Colors (populates $LS_COLORS in fresh login Zsh sessions)
if [[ -z "${LS_COLORS:-}" ]] && command -v dircolors >/dev/null 2>&1; then
  if [[ -r "$HOME/.dircolors" ]]; then
    eval "$(dircolors -b "$HOME/.dircolors")"
  else
    eval "$(dircolors -b)"
  fi
fi

# Browser opener via wslu (install: sudo apt install wslu)
if [[ -z "${BROWSER:-}" && -x /usr/bin/wslview ]]; then
  export BROWSER=/usr/bin/wslview
fi

# Portable clipboard aliases matching macOS pbcopy/pbpaste (avoid 9P stat() at startup)
alias pbcopy='/mnt/c/WINDOWS/system32/clip.exe'
alias pbpaste='/mnt/c/WINDOWS/System32/WindowsPowerShell/v1.0/powershell.exe -NoLogo -NoProfile -Command Get-Clipboard | tr -d "\r"'

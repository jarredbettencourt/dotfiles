# Windows 11 WSL2 interactive Zsh settings

# Start 1Password SSH agent relay if systemd --user service isn't already holding the socket
if command -v socat >/dev/null 2>&1 && ! ss -lnx 2>/dev/null | grep -Fq "${HOME}/.1password/agent.sock"; then
  if [[ -x "$HOME/.local/bin/1password-ssh-relay" ]]; then
    (setsid "$HOME/.local/bin/1password-ssh-relay" >/dev/null 2>&1 &)
  else
    _npiperelay="$(command -v npiperelay.exe 2>/dev/null)"
    if [[ -z "$_npiperelay" ]]; then
      typeset -a _npipe_candidates=(
        /mnt/c/Users/*/AppData/Local/Microsoft/WinGet/Links/npiperelay.exe(N)
        /mnt/c/Users/*/AppData/Local/Microsoft/WinGet/Packages/albertony.npiperelay*/npiperelay.exe(N)
      )
      _npiperelay="${_npipe_candidates[1]:-}"
      unset _npipe_candidates
    fi
    if [[ -n "$_npiperelay" && -x "$_npiperelay" ]]; then
      mkdir -p -m 700 "$HOME/.1password" && chmod 700 "$HOME/.1password"
      rm -f "${HOME}/.1password/agent.sock"
      (setsid flock -n "$HOME/.1password/.relay.lock" socat UNIX-LISTEN:"$HOME/.1password/agent.sock",fork,mode=600 EXEC:"$_npiperelay -ei -s //./pipe/openssh-ssh-agent",nofork >/dev/null 2>&1 &)
    fi
    unset _npiperelay
  fi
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

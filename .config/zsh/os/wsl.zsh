# Windows 11 WSL2 interactive Zsh settings

# Add VS Code CLI if Windows PATH interop is disabled (cached to avoid 9P glob on every start)
if [[ ":$PATH:" != *"/Microsoft VS Code/bin:"* ]]; then
  _vscode_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/vscode-bin"
  if [[ ! -f "$_vscode_cache" ]]; then
    mkdir -p "${_vscode_cache:h}"
    typeset -a _vscode_bins=( /mnt/c/Users/*/AppData/Local/Programs/Microsoft\ VS\ Code/bin(N) )
    print -r -- "${_vscode_bins[1]:-}" >| "$_vscode_cache"
    unset _vscode_bins
  fi
  _vscode_dir="$(<"$_vscode_cache")"
  [[ -n "$_vscode_dir" && -d "$_vscode_dir" ]] && path+=("$_vscode_dir")
  unset _vscode_cache _vscode_dir
fi

# Browser opener via wslu, if present (Ubuntu 26.04+ no longer packages it)
if [[ -z "${BROWSER:-}" && -x /usr/bin/wslview ]]; then
  export BROWSER=/usr/bin/wslview
fi

# WSLg PulseAudio server so agy voice dictation (/voice dictate) finds parec
# Binaries extracted to ~/.local/opt/pulseaudio-utils, symlinked into ~/.local/bin
if [[ -z "${PULSE_SERVER:-}" && -S /mnt/wslg/PulseServer ]]; then
  export PULSE_SERVER=unix:/mnt/wslg/PulseServer
fi

# Portable clipboard aliases matching macOS pbcopy/pbpaste
if (( $+commands[win32yank.exe] )); then
  alias pbcopy='win32yank.exe -i --crlf'
  alias pbpaste='win32yank.exe -o --lf'
else
  alias pbcopy='/mnt/c/WINDOWS/system32/clip.exe'
  alias pbpaste='/mnt/c/WINDOWS/System32/WindowsPowerShell/v1.0/powershell.exe -NoLogo -NoProfile -Command Get-Clipboard | tr -d "\r"'
fi

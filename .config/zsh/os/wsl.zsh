# Windows 11 WSL2 interactive Zsh settings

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

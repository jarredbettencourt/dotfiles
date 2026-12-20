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

# Portable clipboard aliases matching macOS pbcopy/pbpaste
if (( $+commands[win32yank.exe] )); then
  alias pbcopy='win32yank.exe -i --crlf'
  alias pbpaste='win32yank.exe -o --lf'
else
  alias pbcopy='/mnt/c/WINDOWS/system32/clip.exe'
  alias pbpaste='/mnt/c/WINDOWS/System32/WindowsPowerShell/v1.0/powershell.exe -NoLogo -NoProfile -Command Get-Clipboard | tr -d "\r"'
fi

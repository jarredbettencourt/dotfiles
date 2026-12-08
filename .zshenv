##### ENV #####
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_RUNTIME_DIR="/run/user/$UID"
export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
export EDITOR="nvim"
export VISUAL="nvim"
export LANG="en_US.UTF-8"
export LC_ALL="$LANG"
[ -d "$HOME/bin" ] && PATH="$HOME/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
[ -d "/mnt/c/Users/jarre/AppData/Local/Programs/Microsoft VS Code/bin" ] && PATH="$PATH:/mnt/c/Users/jarre/AppData/Local/Programs/Microsoft VS Code/bin"

##### 1Password SSH Agent (WSL2) #####
export SSH_AUTH_SOCK="$HOME/.1password/agent.sock"
if ! ss -a 2>/dev/null | grep -q "$SSH_AUTH_SOCK"; then
    mkdir -p "$HOME/.1password" && chmod 700 "$HOME/.1password"
    rm -f "$SSH_AUTH_SOCK"
    (setsid socat UNIX-LISTEN:"$SSH_AUTH_SOCK",fork,mode=600 EXEC:"/mnt/c/Users/jarre/AppData/Local/Microsoft/WinGet/Packages/albertony.npiperelay_Microsoft.Winget.Source_8wekyb3d8bbwe/npiperelay.exe -ei -s //./pipe/openssh-ssh-agent",nofork >/dev/null 2>&1 &)
fi

##### POWERLEVEL10K INSTANT PROMPT (MUST BE FIRST) #####
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

##### TMUX AUTO-START #####
#if [[ -z "$TMUX" ]]; then
#  exec tmux new-session -A -s "$USER"
#fi

##### PLATFORM SETUP #####
export GPG_TTY=$TTY

if [[ $OSTYPE == darwin* ]]; then
  [[ -r "$ZDOTDIR/os/darwin.zsh" ]] && source "$ZDOTDIR/os/darwin.zsh"
elif [[ -n ${WSL_INTEROP:-} || -r /proc/sys/fs/binfmt_misc/WSLInterop ]]; then
  [[ -r "$ZDOTDIR/os/wsl.zsh" ]] && source "$ZDOTDIR/os/wsl.zsh"
else
  [[ -r "$ZDOTDIR/os/linux.zsh" ]] && source "$ZDOTDIR/os/linux.zsh"
fi

##### ZSH MODE #####
bindkey -v  # vi keybindings
bindkey -M viins '^?' backward-delete-char
export KEYTIMEOUT=1

##### COMPLETION #####
for _comp_dir in /opt/homebrew/share/zsh/site-functions /usr/share/zsh/site-functions /usr/share/zsh/vendor-completions; do
  [[ -d "$_comp_dir" ]] && (( ${fpath[(Ie)$_comp_dir]} == 0 )) && fpath=("$_comp_dir" $fpath)
done
unset _comp_dir

autoload -Uz compinit
_zcompdump="${ZDOTDIR:-$HOME}/.zcompdump"
typeset -a _zcompdump_stale=( "$_zcompdump"(N.mh+24) )
if [[ ! -f "$_zcompdump" ]] || (( $#_zcompdump_stale )); then
  compinit -d "$_zcompdump"
else
  compinit -C -d "$_zcompdump"
fi
unset _zcompdump _zcompdump_stale

zstyle ':completion:*' menu select                     # interactive menu
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' # case-insensitive
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS} # colored completions
bindkey '^[[Z' reverse-menu-complete                  # Shift+Tab for reverse completion

##### HISTORY #####
HISTSIZE=100000          # keep a large number in memory
SAVEHIST=$HISTSIZE       # save same amount to disk
HISTFILE="$ZDOTDIR/.zsh_history"
setopt appendhistory      # append instead of overwriting
setopt sharehistory       # share across terminals
setopt extendedhistory    # include timestamp
setopt histignorealldups # remove all duplicates, not just consecutive


_comp_options+=(globdots) # With hidden files
# TODO: find a place for this file
# source $ZDOTDIR/zsh/completion.zsh

##### STACK FOR DIRECTORIES #####
setopt AUTO_PUSHD           # Push the current directory visited on the stack.
setopt PUSHD_IGNORE_DUPS    # Do not store duplicates in the stack.
setopt PUSHD_SILENT         # Do not print the directory stack after pushd or popd.

##### PLUGINS #####
# Only load the plugins you want
[[ -r "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && \
  source "$ZDOTDIR/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
if command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh) 2>/dev/null
fi

# Accept autosuggestion
bindkey -M viins '^F' autosuggest-accept

##### KEYBINDINGS #####
bindkey '^H' backward-kill-word

# Source aliases
[[ -r "$ZDOTDIR/.zsh_aliases" ]] && source "$ZDOTDIR/.zsh_aliases"

##### POWERLEVEL10K THEME #####
[[ -r "$ZDOTDIR/plugins/powerlevel10k/powerlevel10k.zsh-theme" ]] && \
  source "$ZDOTDIR/plugins/powerlevel10k/powerlevel10k.zsh-theme"
[[ -f "$ZDOTDIR/.p10k.zsh" ]] && source "$ZDOTDIR/.p10k.zsh"

##### Make VIM mode for zsh have beam/block for mode #####
cursor_mode() {
    # See https://ttssh2.osdn.jp/manual/4/en/usage/tips/vim.html for cursor shapes
    cursor_block='\e[2 q'
    cursor_beam='\e[6 q'

    function zle-keymap-select {
        if [[ ${KEYMAP} == vicmd ]] ||
            [[ $1 = 'block' ]]; then
            echo -ne $cursor_block
        elif [[ ${KEYMAP} == main ]] ||
            [[ ${KEYMAP} == viins ]] ||
            [[ ${KEYMAP} = '' ]] ||
            [[ $1 = 'beam' ]]; then
            echo -ne $cursor_beam
        fi
    }

    zle-line-init() {
        echo -ne $cursor_beam
    }

    zle -N zle-keymap-select
    zle -N zle-line-init
}

cursor_mode

##### Let me edit commands nvim #####
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey -M vicmd v edit-command-line

# Machine-local untracked overrides (never commit)
[[ -r "$ZDOTDIR/local.zsh" ]] && source "$ZDOTDIR/local.zsh"

# Must be sourced last
[[ -r "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && \
  source "$ZDOTDIR/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

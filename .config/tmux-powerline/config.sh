# shellcheck shell=bash
# Custom tmux-powerline settings; unspecified options use upstream defaults.

export TMUX_POWERLINE_THEME="theme"
export TMUX_POWERLINE_DIR_USER_THEMES="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/themes"
export TMUX_POWERLINE_DIR_USER_SEGMENTS="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/segments"
export TMUX_POWERLINE_STATUS_INTERVAL="5"

# Portable paths for optional segments.
export TMUX_POWERLINE_SEG_MAILCOUNT_MAILDIR_INBOX="$HOME/.mail/inbox/new"
export TMUX_POWERLINE_SEG_MAILCOUNT_MBOX_INBOX="/var/spool/mail/$USER"
export TMUX_POWERLINE_SEG_MAILCOUNT_MAILCHECKRC="$HOME/.mailcheckrc"
export TMUX_POWERLINE_SEG_TMUX_CONTINUUM_PATH="${XDG_CONFIG_HOME:-$HOME/.config}/tmux/plugins/tmux-continuum"

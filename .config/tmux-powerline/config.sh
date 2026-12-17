# shellcheck shell=bash
# Custom tmux-powerline settings; unspecified options use upstream defaults.

export TMUX_POWERLINE_THEME="theme"
export TMUX_POWERLINE_DIR_USER_THEMES="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/themes"
export TMUX_POWERLINE_DIR_USER_SEGMENTS="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/segments"
export TMUX_POWERLINE_STATUS_INTERVAL="5"


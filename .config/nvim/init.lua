--[[
Run AND READ `:help`.
This will open up a help window with some basic information
about reading, navigating and searching the builtin help documentation.

MOST IMPORTANTLY, we provide a keymap "<space>sh" to [s]earch the [h]elp documentation,
which is very useful when you're not exactly sure of what you're looking for.

If you experience any errors while trying to install kickstart, run `:checkhealth` for more info.
--]]

-- Set <space> as the leader key
-- See `:help mapleader`
--  NOTE: Must happen before plugins are loaded (otherwise wrong leader will be used)
--
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- Set to true if you have a Nerd Font installed and selected in the terminal
vim.g.have_nerd_font = true

-- [[ Setting options ]]
-- Source ~/.vim/vimrc so basic editing options stay shared with plain Vim on minimal servers
vim.cmd 'source ~/.vim/vimrc'

-- Neovim-only options go here (plain Vim can't parse them from vimrc)
vim.opt.inccommand = 'split' -- Live preview of :s substitutions in a split

-- Cross-platform clipboard: WSL2 -> Windows clipboard; SSH -> built-in OSC 52
if vim.fn.has 'wsl' == 1 and vim.fn.executable 'win32yank.exe' == 0 then
  local clip = vim.fn.executable 'clip.exe' == 1 and 'clip.exe' or '/mnt/c/WINDOWS/system32/clip.exe'
  local ps = vim.fn.executable 'powershell.exe' == 1 and 'powershell.exe' or '/mnt/c/WINDOWS/System32/WindowsPowerShell/v1.0/powershell.exe'
  if vim.fn.executable(clip) == 1 and vim.fn.executable(ps) == 1 then
    local ps_paste = { ps, '-NoLogo', '-NoProfile', '-c', 'if ($c = Get-Clipboard -Raw) { [Console]::Out.Write($c.Replace("`r", "")) }' }
    vim.g.clipboard = {
      name = 'WslClipboard',
      copy = { ['+'] = { clip }, ['*'] = { clip } },
      paste = { ['+'] = ps_paste, ['*'] = ps_paste },
      cache_enabled = 0,
    }
  end
end
if vim.g.clipboard == nil and vim.env.SSH_TTY ~= nil and vim.fn.has 'nvim-0.10' == 1 then
  vim.g.clipboard = 'osc52'
end

-- [[ Basic Keymaps ]]
require 'keymaps'

-- [[ Install `lazy.nvim` plugin manager ]]
require 'lazy-bootstrap'

-- [[ Configure and install plugins ]]
require 'lazy-plugins'

-- The line beneath this is called `modeline`. See `:help modeline`
-- vim: ts=2 sts=2 sw=2 et

local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local lazycommit = '85c7ff3711b730b4030d03144f6db6375044ae82' -- Keep in sync with lazy-lock.json
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
  out = vim.fn.system { 'git', '-C', lazypath, 'checkout', lazycommit }
  if vim.v.shell_error ~= 0 then
    error('Error checking out lazy.nvim:\n' .. out)
  end
end ---@diagnostic disable-next-line: undefined-field

vim.opt.rtp:prepend(lazypath)

-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Over SSH (e.g. rex into a VM), yank to the local clipboard via OSC 52
if vim.env.SSH_CONNECTION then
  vim.opt.clipboard = "unnamedplus"
  vim.g.clipboard = "osc52"
end

-- Word wrap on by default
vim.opt.wrap = true

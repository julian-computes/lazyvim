-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Over SSH, or on a non-macOS host with no display server, yank to the local
-- clipboard via OSC 52. Paste reads Neovim's own register instead of querying
-- the terminal, since many terminals don't answer OSC 52 read requests.
local no_display = vim.fn.has("mac") == 0 and not vim.env.DISPLAY and not vim.env.WAYLAND_DISPLAY
if vim.env.SSH_CONNECTION or no_display then
  local osc52 = require("vim.ui.clipboard.osc52")
  local function paste()
    return { vim.split(vim.fn.getreg(""), "\n", { plain = true }), vim.fn.getregtype("") }
  end
  vim.opt.clipboard = "unnamedplus"
  vim.g.clipboard = {
    name = "OSC 52",
    copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
  }
end

-- Word wrap on by default
vim.opt.wrap = true

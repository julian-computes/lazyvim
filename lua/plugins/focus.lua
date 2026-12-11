-- Auto-resize splits: the focused window grows (golden ratio), others shrink.
-- :FocusToggle turns it off/on, :FocusEqualise evens out the splits,
-- :FocusMaximise maximises the current one.
-- Left alone: sidebars and floats (non-file buftypes such as the snacks
-- explorer, trouble, quickfix, terminals) and every window of a diffview tab,
-- so side-by-side diffs stay evenly split.

local ignore_buftypes = { "nofile", "prompt", "popup", "quickfix", "terminal", "help" }
local ignore_filetypes = { "snacks_picker_list", "snacks_layout_box", "trouble", "qf" }

local function in_diffview()
  local lib = package.loaded["diffview.lib"]
  return lib ~= nil and lib.get_current_view() ~= nil
end

return {
  "nvim-focus/focus.nvim",
  event = "VeryLazy",
  opts = {
    autoresize = { enable = true },
    -- Leave LazyVim's cursorline/signcolumn/number settings alone.
    ui = {
      cursorline = false,
      signcolumn = false,
      number = false,
      relativenumber = false,
      hybridnumber = false,
      absolutenumber_unfocussed = false,
      winhighlight = false,
    },
  },
  config = function(_, opts)
    require("focus").setup(opts)

    local group = vim.api.nvim_create_augroup("FocusDisable", { clear = true })
    vim.api.nvim_create_autocmd("WinEnter", {
      group = group,
      desc = "Disable focus autoresize for special buftypes and diffview",
      callback = function()
        vim.w.focus_disable = vim.tbl_contains(ignore_buftypes, vim.bo.buftype) or in_diffview()
      end,
    })
    vim.api.nvim_create_autocmd("FileType", {
      group = group,
      desc = "Disable focus autoresize for sidebar filetypes",
      callback = function()
        vim.b.focus_disable = vim.tbl_contains(ignore_filetypes, vim.bo.filetype)
      end,
    })
  end,
}

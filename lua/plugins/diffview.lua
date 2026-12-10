-- Side-by-side git review (diffview.nvim), all under <leader>gv:
--   <leader>gvv  toggle: working tree vs index (staged + unstaged)
--   <leader>gvb  this branch vs its merge-base with origin
--   <leader>gvr  diff against a commit picked from the log
--   <leader>gvf  history of the current file
--   <leader>gvh  history of the repo
-- Inside a diffview: q closes it, ]h/[h jump between hunks across files,
-- <tab>/<s-tab> move between files, g? shows all keys.

local function diffview_toggle(args)
  if require("diffview.lib").get_current_view() then
    vim.cmd("DiffviewClose")
  else
    vim.cmd("DiffviewOpen " .. (args or ""))
  end
end

local close = { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } }

-- First line of every hunk in the current window, as ]c would stop on them:
-- a changed line after an unchanged one, or a line with deleted lines above it.
local function hunk_starts()
  local starts, prev_changed = {}, false
  for l = 1, vim.api.nvim_buf_line_count(0) do
    local filler = vim.fn.diff_filler(l) > 0
    local changed = vim.fn.diff_hlID(l, 1) ~= 0
    if filler or (changed and not prev_changed) then
      starts[#starts + 1] = l
    end
    prev_changed = changed
  end
  return starts
end

local function jump(win, line)
  vim.api.nvim_set_current_win(win)
  vim.api.nvim_win_set_cursor(win, { line, 0 })
  vim.cmd("normal! zz")
end

-- ]h / [h: next/previous hunk, continuing into the next/previous file at the
-- ends of the current one.
local function hunk(dir)
  return function()
    local cur = vim.api.nvim_win_get_cursor(0)[1]
    local starts = hunk_starts()
    for i = dir > 0 and 1 or #starts, dir > 0 and #starts or 1, dir do
      if (starts[i] - cur) * dir > 0 then
        return jump(0, starts[i])
      end
    end

    local view = require("diffview.lib").get_current_view()
    if not view then
      return
    end
    -- Which file is showing: diffview reuses the layout object and swaps its
    -- buffers, so compare the main window's buffer.
    local function showing()
      return vim.api.nvim_win_get_buf(view.cur_layout:get_main_win().id)
    end
    local panel = view.panel
    local count = panel.ordered_file_list and #panel:ordered_file_list() or panel:num_items()
    local before = count > 1 and showing() or nil
    local actions = require("diffview.actions")
    if dir > 0 then
      actions.select_next_entry()
    else
      actions.select_prev_entry()
    end

    -- Switching files loads the new buffers asynchronously.
    local tries = 0
    local function land()
      local layout = view.cur_layout
      tries = tries + 1
      if (showing() == before or not layout:is_files_loaded()) and tries < 100 then
        return vim.defer_fn(land, 20)
      end
      local win = layout:get_main_win().id
      local target = vim.api.nvim_win_call(win, function()
        local s = hunk_starts()
        return s[dir > 0 and 1 or #s]
      end)
      if target then
        jump(win, target)
      end
    end
    vim.defer_fn(land, 20)
  end
end

return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
    keys = {
      { "<leader>gv", "", desc = "+diff view" },
      { "<leader>gvv", function() diffview_toggle() end, desc = "Toggle Diffview" },
      { "<leader>gvb", function() diffview_toggle("origin/HEAD...HEAD") end, desc = "Branch vs origin" },
      {
        "<leader>gvr",
        function()
          Snacks.picker.git_log({
            title = "Diff against commit",
            confirm = function(picker, item)
              picker:close()
              if item and item.commit then
                vim.cmd("DiffviewOpen " .. item.commit)
              end
            end,
          })
        end,
        desc = "Diff against commit",
      },
      { "<leader>gvf", "<cmd>DiffviewFileHistory %<cr>", desc = "File history" },
      { "<leader>gvh", "<cmd>DiffviewFileHistory<cr>", desc = "Repo history" },
    },
    opts = {
      enhanced_diff_hl = true,
      view = { merge_tool = { layout = "diff3_mixed" } },
      keymaps = {
        view = {
          close,
          { "n", "]h", hunk(1), { desc = "Next hunk (across files)" } },
          { "n", "[h", hunk(-1), { desc = "Prev hunk (across files)" } },
        },
        file_panel = { close },
        file_history_panel = { close },
      },
    },
  },
  {
    -- gitsigns maps its own buffer-local ]h/[h when it attaches to a working
    -- file, which replaces the diffview mappings above. Inside a diffview, use
    -- the cross-file versions instead.
    "lewis6991/gitsigns.nvim",
    opts = function(_, opts)
      local on_attach = opts.on_attach
      opts.on_attach = function(buf)
        if on_attach then
          on_attach(buf)
        end
        for key, dir in pairs({ ["]h"] = 1, ["[h"] = -1 }) do
          local gitsigns_map = vim.api.nvim_buf_call(buf, function()
            return vim.fn.maparg(key, "n", false, true)
          end)
          vim.keymap.set("n", key, function()
            if vim.wo.diff and package.loaded["diffview"] and require("diffview.lib").get_current_view() then
              hunk(dir)()
            elseif gitsigns_map.callback then
              gitsigns_map.callback()
            end
          end, { buffer = buf, desc = gitsigns_map.desc or "Hunk" })
        end
      end
    end,
  },
}

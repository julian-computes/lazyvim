-- Git review (diffview-plus.nvim, a maintained diffview fork), all under <leader>gv:
--   <leader>gvv  toggle: working tree vs index (staged + unstaged)
--   <leader>gvb  this branch vs its merge-base with origin
--   <leader>gvr  diff against a commit picked from the log
--   <leader>gvf  history of the current file
--   <leader>gvh  history of the repo
-- Opens inline (one window, deleted lines drawn in place); g<C-x> switches to
-- side by side and back.
-- Inside a diffview: q closes it, = / - (or ]h/[h) jump between hunks across
-- files (in the file panel, = / - open the next / previous file),
-- <tab>/<s-tab> move between files, g? shows all keys.

local function diffview_toggle(args)
  if require("diffview.lib").get_current_view() then
    vim.cmd("DiffviewClose")
  else
    vim.cmd("DiffviewOpen " .. (args or ""))
  end
end

local close = { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } }

-- In the file panels, = / - open the next / previous file (in the diff
-- itself they jump between hunks, below).
local panel_keys = {
  {
    "n",
    "=",
    function() require("diffview.actions").select_next_entry() end,
    { desc = "Open the next file" },
  },
  {
    "n",
    "-",
    function() require("diffview.actions").select_prev_entry() end,
    { desc = "Open the previous file" },
  },
}

-- Hunks the inline (unified) layout has drawn in the current buffer, as
-- 1-based lines, or nil when the buffer isn't showing an inline diff.
local function inline_hunk_starts()
  local inline = package.loaded["diffview.scene.inline_diff"]
  local buf = vim.api.nvim_get_current_buf()
  if not (inline and inline.get_hunks(buf)) then
    return nil
  end
  return vim.tbl_map(function(row)
    return row + 1
  end, inline.hunk_anchor_rows(buf))
end

-- First line of every hunk in the current window, as ]c would stop on them:
-- a changed line after an unchanged one, or a line with deleted lines above it.
-- The inline layout turns diff mode off, so it uses its own hunk list instead.
local function hunk_starts()
  local inline = inline_hunk_starts()
  if inline then
    return inline
  end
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
      local win = layout:get_main_win().id
      -- The inline layout draws its diff after the file loads.
      local drawn = not layout.name:find("inline")
        or vim.api.nvim_win_call(win, inline_hunk_starts) ~= nil
      if (showing() == before or not layout:is_files_loaded() or not drawn) and tries < 100 then
        return vim.defer_fn(land, 20)
      end
      local target = vim.api.nvim_win_call(win, function()
        local s = hunk_starts()
        return s[dir > 0 and 1 or #s]
      end)
      -- A file added or deleted outright shows no hunks to find: start at the top.
      jump(win, target or 1)
    end
    vim.defer_fn(land, 20)
  end
end

return {
  {
    "dlyongemallo/diffview-plus.nvim",
    version = "*",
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
      view = {
        -- One window with deleted lines drawn inline (unified diff). Open with
        -- the cursor in the diff, not the file panel.
        default = { layout = "diff1_inline", focus_diff = true },
        file_history = { layout = "diff1_inline", focus_diff = true },
        merge_tool = { layout = "diff3_mixed", focus_diff = true },
        -- g<C-x> switches between inline and side by side.
        cycle_layouts = { default = { "diff1_inline", "diff2_horizontal" } },
      },
      keymaps = {
        view = {
          close,
          { "n", "]h", hunk(1), { desc = "Next hunk (across files)" } },
          { "n", "[h", hunk(-1), { desc = "Prev hunk (across files)" } },
          { "n", "=", hunk(1), { desc = "Next hunk (across files)" } },
          { "n", "-", hunk(-1), { desc = "Prev hunk (across files)" } },
        },
        file_panel = { close, unpack(panel_keys) },
        file_history_panel = { close, unpack(panel_keys) },
      },
      hooks = {
        -- File history ignores focus_diff when its first file is already chosen
        -- before the commit list loads, so move into the diff ourselves.
        view_opened = function(view)
          if not view.panel.num_items then
            return -- not a file history view
          end
          local tries = 0
          local function focus()
            tries = tries + 1
            local layout = view.cur_layout
            local ready = view.panel:cur_file() and layout and layout:is_files_loaded()
            if not ready then
              return tries < 250 and vim.defer_fn(focus, 20) or nil
            end
            local win = layout:get_main_win().id
            if vim.api.nvim_get_current_tabpage() ~= view.tabpage or not vim.api.nvim_win_is_valid(win) then
              return
            end
            local first = vim.api.nvim_win_call(win, hunk_starts)[1]
            jump(win, first or 1)
          end
          vim.defer_fn(focus, 20)
        end,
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
            if package.loaded["diffview"] and require("diffview.lib").get_current_view() then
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

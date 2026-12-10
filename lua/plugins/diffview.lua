-- Side-by-side git review (diffview.nvim), all under <leader>gv:
--   <leader>gvv  toggle: working tree vs index (staged + unstaged)
--   <leader>gvb  this branch vs its merge-base with origin
--   <leader>gvr  diff against a commit picked from the log
--   <leader>gvf  history of the current file
--   <leader>gvh  history of the repo
-- Inside a diffview: q closes it, <tab>/<s-tab> move between files, g? shows all keys.

local function diffview_toggle(args)
  if require("diffview.lib").get_current_view() then
    vim.cmd("DiffviewClose")
  else
    vim.cmd("DiffviewOpen " .. (args or ""))
  end
end

local close = { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } }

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
        view = { close },
        file_panel = { close },
        file_history_panel = { close },
      },
    },
  },
}

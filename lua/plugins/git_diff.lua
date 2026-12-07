-- Git diff pickers that open with the cursor on the hunk/file you're in
-- (or the nearest hunk above it in the current file), instead of at the top.
-- Both list staged, unstaged, and untracked changes.
--   <leader>gd: hunks vs HEAD
--   <leader>gD: files vs merge-base with origin (everything on this branch)

-- Finder: `git diff <base>` (staged + unstaged; HEAD unless opts.base is set,
-- in which case the merge-base with it) plus each untracked file diffed
-- against /dev/null, fed to snacks' diff parser.
local function diff_with_untracked(opts, ctx)
  local cwd = ctx:git_root()
  ctx.picker:set_cwd(cwd)
  local function run(args)
    return vim.system(args, { cwd = cwd, text = true }):wait().stdout or ""
  end
  local diff = { "git", "--no-pager", "diff", "--no-color", "--no-ext-diff" }
  local base = opts.base and { "--merge-base", opts.base } or { "HEAD" }
  local parts = { run(vim.list_extend(vim.deepcopy(diff), base)) }
  local untracked = run({ "git", "ls-files", "--others", "--exclude-standard", "-z" })
  for _, f in ipairs(vim.split(untracked, "\0", { plain = true, trimempty = true })) do
    parts[#parts + 1] = run(vim.list_extend(vim.deepcopy(diff), { "--no-index", "--", "/dev/null", f }))
  end
  return require("snacks.picker.source.diff").diff(ctx:opts({ diff = table.concat(parts), cwd = cwd }), ctx)
end

local function git_diff_here(extra)
  local file = vim.fs.normalize(vim.api.nvim_buf_get_name(0))
  local line = vim.api.nvim_win_get_cursor(0)[1]

  Snacks.picker.git_diff(vim.tbl_extend("force", extra or {}, {
    finder = diff_with_untracked,
    on_show = function(picker)
      local function select()
        if picker.closed then
          return
        end
        if picker:is_active() then
          return vim.defer_fn(select, 10) -- wait for the async finder/matcher
        end
        local best, first
        for idx, item in ipairs(picker:items()) do
          if Snacks.picker.util.path(item) == file then
            first = first or idx
            if item.pos and item.pos[1] <= line then
              best = idx
            end
          end
        end
        local target = best or first
        if target then
          picker.list:view(target)
        end
      end
      select()
    end,
  }))
end

return {
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>gd", function() git_diff_here() end, desc = "Git Diff (hunks)" },
      {
        "<leader>gD",
        function() git_diff_here({ base = "origin", group = true }) end,
        desc = "Git Diff (origin)",
      },
    },
  },
}

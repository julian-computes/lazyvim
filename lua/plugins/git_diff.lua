-- <leader>gd: hunk picker that opens with the cursor on the hunk you're in
-- (or the nearest one above it in the current file), instead of at the top.
-- Lists staged, unstaged, and untracked changes.

-- Finder: `git diff HEAD` (staged + unstaged) plus each untracked file
-- diffed against /dev/null, fed to snacks' diff parser.
local function diff_with_untracked(_, ctx)
  local cwd = ctx:git_root()
  ctx.picker:set_cwd(cwd)
  local function run(args)
    return vim.system(args, { cwd = cwd, text = true }):wait().stdout or ""
  end
  local diff = { "git", "--no-pager", "diff", "--no-color", "--no-ext-diff" }
  local parts = { run(vim.list_extend(vim.deepcopy(diff), { "HEAD" })) }
  local untracked = run({ "git", "ls-files", "--others", "--exclude-standard", "-z" })
  for _, f in ipairs(vim.split(untracked, "\0", { plain = true, trimempty = true })) do
    parts[#parts + 1] = run(vim.list_extend(vim.deepcopy(diff), { "--no-index", "--", "/dev/null", f }))
  end
  return require("snacks.picker.source.diff").diff(ctx:opts({ diff = table.concat(parts), cwd = cwd }), ctx)
end

local function git_diff_here()
  local file = vim.fs.normalize(vim.api.nvim_buf_get_name(0))
  local line = vim.api.nvim_win_get_cursor(0)[1]

  Snacks.picker.git_diff({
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
  })
end

return {
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>gd", git_diff_here, desc = "Git Diff (hunks, from here)" },
    },
  },
}

-- Shortcuts for C files. Both save the file and compile it with debug info
-- into <cwd>/target/<name> (target/ is created if missing). Compiler errors
-- open in the quickfix list.
--
--   <leader>cc  Build & Run: show the program's output in a window at the
--               bottom, keeping focus in the code (in the output window,
--               q closes it and i types input to the program)
--   <leader>dd  Build & Debug: start the debugger and run to the first breakpoint

local function compile(on_success)
  if vim.bo.filetype ~= "c" then
    vim.notify("Only works in C files", vim.log.levels.WARN)
    return
  end

  vim.cmd("write")
  local src = vim.api.nvim_buf_get_name(0)
  local outdir = vim.fn.getcwd() .. "/target"
  local out = outdir .. "/" .. vim.fn.fnamemodify(src, ":t:r")
  vim.fn.mkdir(outdir, "p")

  local cmd = { "cc", "-g", "-O0", "-Wall", "-o", out, src }
  vim.system(cmd, { text = true }, function(res)
    vim.schedule(function()
      if res.code ~= 0 then
        vim.fn.setqflist({}, " ", {
          title = table.concat(cmd, " "),
          lines = vim.split(res.stderr, "\n", { trimempty = true }),
        })
        vim.cmd("copen")
        vim.notify("Compilation failed", vim.log.levels.ERROR)
        return
      end
      on_success(out)
    end)
  end)
end

local run_buf

local function build_and_run()
  compile(function(out)
    -- Reuse one output window: close the previous run's output if it's open
    if run_buf and vim.api.nvim_buf_is_valid(run_buf) then
      vim.api.nvim_buf_delete(run_buf, { force = true })
    end

    -- Open a full-width split at the bottom without entering it, so focus
    -- stays in the code window
    run_buf = vim.api.nvim_create_buf(false, true)
    vim.bo[run_buf].bufhidden = "wipe"
    vim.api.nvim_open_win(run_buf, false, { split = "below", win = -1, height = 15 })

    -- jobstart(term) runs in the current buffer; buf_call makes run_buf
    -- current for the call without switching windows
    vim.api.nvim_buf_call(run_buf, function()
      vim.fn.jobstart({ out }, { term = true, cwd = vim.fn.getcwd() })
    end)
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = run_buf, desc = "Close output" })
  end)
end

local function build_and_debug()
  compile(function(out)
    if next(require("dap.breakpoints").get()) == nil then
      vim.notify("No breakpoints set: the program will run to completion", vim.log.levels.WARN)
    end

    require("dap").run({
      type = "codelldb",
      request = "launch",
      name = "Build & Debug " .. vim.fn.fnamemodify(out, ":t"),
      program = out,
      cwd = vim.fn.getcwd(),
    })
  end)
end

-- <leader>cc only in C buffers (elsewhere LazyVim uses it for "Run Codelens")
vim.api.nvim_create_autocmd("FileType", {
  pattern = "c",
  callback = function(ev)
    vim.keymap.set("n", "<leader>cc", build_and_run, { buffer = ev.buf, desc = "Build & Run (C)" })
  end,
})

return {
  "mfussenegger/nvim-dap",
  keys = {
    { "<leader>dd", build_and_debug, desc = "Build & Debug (C)" },
  },
}

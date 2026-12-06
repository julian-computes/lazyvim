-- <leader>dd in a C file: save, compile it with debug info, then start
-- debugging. The program runs until it hits your first breakpoint.
-- The binary goes to <cwd>/target/<name> (target/ is created if missing).

local function build_and_debug()
  if vim.bo.filetype ~= "c" then
    vim.notify("Build & Debug only works in C files", vim.log.levels.WARN)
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
        -- Put compiler errors in the quickfix list so you can jump to them
        vim.fn.setqflist({}, " ", {
          title = table.concat(cmd, " "),
          lines = vim.split(res.stderr, "\n", { trimempty = true }),
        })
        vim.cmd("copen")
        vim.notify("Compilation failed", vim.log.levels.ERROR)
        return
      end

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
  end)
end

return {
  "mfussenegger/nvim-dap",
  keys = {
    { "<leader>dd", build_and_debug, desc = "Build & Debug (C)" },
  },
}

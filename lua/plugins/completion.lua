-- Accept completions with <C-y> instead of <CR>, so Enter always inserts a newline
return {
  "saghen/blink.cmp",
  opts = {
    keymap = {
      preset = "default",
    },
    completion = {
      list = {
        -- Don't highlight the first item when the menu opens; select with <C-n>/<C-p>
        selection = { preselect = false },
      },
    },
  },
}

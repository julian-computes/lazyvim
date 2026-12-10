-- Project search on <leader>/ with fff: typo-tolerant fuzzy grep by default.
-- In the picker, <S-Tab> cycles fuzzy -> plain -> regex. Filters can go in the
-- query: *.lua, src/, !test/, git:modified. Snacks' grep stays on <leader>sg.
return {
  {
    "dmtrKovalenko/fff",
    -- Downloads a prebuilt binary, or builds it with cargo if none fits.
    build = function()
      require("fff.download").download_or_build_binary()
    end,
    lazy = false, -- fff initialises itself lazily
    opts = {
      grep = { modes = { "fuzzy", "plain", "regex" } },
    },
    keys = {
      { "<leader>/", function() require("fff").live_grep() end, desc = "Grep (fuzzy, fff)" },
    },
  },
  {
    -- LazyVim maps <leader>/ to snacks' grep; hand the key to fff.
    "folke/snacks.nvim",
    keys = {
      { "<leader>/", false },
    },
  },
}

-- Zen mode (<leader>uz) with a solid background around the centered window,
-- instead of a see-through dimmed copy of the editor behind it.
-- transparent = false paints the backdrop with Normal's background mixed with
-- black by (100 - blend)%; blend = 100 would turn the backdrop off entirely,
-- so 99 is the closest to plain editor background.
return {
  "folke/snacks.nvim",
  opts = {
    zen = {
      win = {
        backdrop = { transparent = false, blend = 99 },
      },
    },
  },
}

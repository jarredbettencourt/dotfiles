return {
  "NeogitOrg/neogit",
  dependencies = {
    "nvim-lua/plenary.nvim",         -- required
    "sindrets/diffview.nvim",        -- optional - Diff integration

    -- Single fuzzy picker (Telescope is configured in kickstart/plugins/telescope.lua)
    "nvim-telescope/telescope.nvim", -- optional
  },
  config = true
}

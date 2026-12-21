-- Temas instalados para sincronizar con ~/dotfiles/themes/apply-theme.sh
-- (tokyonight y catppuccin ya vienen incluidos con LazyVim)
return {
  {
    "sainnhe/gruvbox-material",
    lazy = true,
    config = function()
      vim.g.gruvbox_material_background = "hard"
      vim.g.gruvbox_material_better_performance = 1
    end,
  },
  {
    "shaunsingh/nord.nvim",
    lazy = true,
  },
  {
    "rose-pine/neovim",
    name = "rose-pine",
    lazy = true,
  },
}

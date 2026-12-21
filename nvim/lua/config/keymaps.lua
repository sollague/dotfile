-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<Esc>", { desc = "Exit insert mode" })

-- ── nvim-dap (F-keys estilo VS Code) ──
map("n", "<F5>", function()
  require("dap").continue()
end, { desc = "DAP Continue" })
map("n", "<F10>", function()
  require("dap").step_over()
end, { desc = "DAP Step over" })
map("n", "<F11>", function()
  require("dap").step_into()
end, { desc = "DAP Step into" })
map("n", "<F12>", function()
  require("dap").step_out()
end, { desc = "DAP Step out" })

-- ── Diffview (Source Control estilo VS Code/Kiro) ──
map("n", "<leader>gd", "<cmd>DiffviewOpen<cr>", { desc = "Git: diff de cambios (Diffview)" })
map("n", "<leader>gh", "<cmd>DiffviewFileHistory<cr>", { desc = "Git: historial de la rama" })
map("n", "<leader>gD", "<cmd>DiffviewFileHistory %<cr>", { desc = "Git: historial del archivo" })
map("n", "<leader>gc", "<cmd>DiffviewClose<cr>", { desc = "Git: cerrar Diffview" })

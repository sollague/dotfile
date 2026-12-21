return {
  -- HTML & CSS LSP + ajustes de rust-analyzer
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        html = {},
        cssls = {},
      },
    },
  },

  -- Asegurar herramientas en Mason (LSPs, formateadores y DAP)
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = {
        "lua-language-server",
        "stylua",
        "pyright",
        "ruff",
        "debugpy",
        "rust-analyzer",
        "clangd",
        "clang-format",
        "codelldb",
        "vtsls",
        "prettier",
        "html-lsp",
        "css-lsp",
        "json-lsp",
        "yaml-language-server",
      },
    },
  },

  -- Formateadores extra (clang-format para C/C++)
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
      },
    },
  },

  -- Parsers de Tree-sitter
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "bash",
        "c",
        "cpp",
        "css",
        "diff",
        "html",
        "javascript",
        "jsdoc",
        "json",
        "lua",
        "luadoc",
        "markdown",
        "markdown_inline",
        "python",
        "query",
        "regex",
        "rust",
        "toml",
        "tsx",
        "typescript",
        "vim",
        "vimdoc",
        "yaml",
      },
    },
  },
}

vim.pack.add({
    { src = "https://github.com/stevearc/conform.nvim" },
})

local conform = require("conform")
conform.setup({
    default_format_opts = {
        lsp_format = "fallback",
    },
    formatters_by_ft = {
        astro = { "biome" },
        c = { "clang-format" },
        css = { "biome-check" },
        html = { "biome" },
        go = { "gofumpt" }, -- $ go install golang.org/x/tools/gopls@latest
        javascript = { "biome-check" },
        json = { "biome" },
        jsonnet = { "jsonnetfmt" },
        kdl = { "kdlfmt" },
        lua = { "stylua" },
        ocaml = { "ocamlformat" },
        python = { "ruff_organize_imports", "ruff_format" },
        rust = { "rustfmt" },
        svelte = { "biome-check" },
        typescript = { "biome-check" },
        typescriptreact = { "biome-check" },
    },
    log_level = vim.log.levels.INFO,
})
vim.keymap.set("n", "<leader>w", conform.format, { desc = "Format buffer" })

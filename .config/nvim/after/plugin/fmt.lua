vim.pack.add({
	{ src = "https://github.com/stevearc/conform.nvim" },
})

local conform = require("conform")
conform.setup({
	default_format_opts = {
		lsp_format = "fallback",
	},
	formatters_by_ft = {
		c = { "clang-format" },
		css = { "oxfmt" },
		html = { "oxfmt" },
		go = { "gofumpt" }, -- $ go install golang.org/x/tools/gopls@latest
		javascript = { "oxfmt" },
		json = { "oxfmt" },
		jsonc = { "oxfmt" },
		kdl = { "kdlfmt" },
		lua = { "stylua" },
		markdown = { "oxfmt" },
		ocaml = { "ocamlformat" },
		python = { "ruff_organize_imports", "ruff_format" },
		svelte = { "biome-check" },
		typescript = { "oxfmt" },
		typescriptreact = { "oxfmt" },
	},
	log_level = vim.log.levels.INFO,
})
vim.keymap.set("n", "<leader>w", conform.format, { desc = "Format buffer" })

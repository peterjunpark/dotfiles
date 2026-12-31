vim.pack.add({
	{ src = "https://github.com/neovim/nvim-lspconfig" },
	{ src = "https://github.com/nvim-mini/mini.completion" },
	{ src = "https://github.com/nvim-mini/mini.snippets" },
	{ src = "https://github.com/rafamadriz/friendly-snippets" },
})

vim.lsp.enable({
	"bashls",      -- # xbps-install -S shellcheck && vp install -g bash-language-server
	"clangd",      -- # xbps-install -S clang
	"cssls",       -- # vp install -g vscode-langservers-extracted
	"gopls",       -- $ go install golang.org/x/tools/gopls@latest
	"html",        -- # vp install -g vscode-langservers-extracted
	"jsonls",      -- # vp install -g vscode-langservers-extracted
	"lua_ls",      -- # xbps-install -S lua-language-server
	"ols",         -- # github.com/DanielGavin/ols
	"tailwindcss", -- # vp install -g @tailwindcss/language-server
	"tinymist",    -- # xbps-install -S tinymist
	"tsc",         -- # vp install -g typescript
	"ty",          -- # uv tool install ty@latest
	"yamlls",      -- # vp install -g yaml-language-server
})

vim.lsp.document_color.enable()

local cmp = require("mini.completion")
cmp.setup({
	lsp_completion = { source_func = "omnifunc", auto_setup = false },
})

vim.lsp.config("*", { capabilities = cmp.get_lsp_capabilities() })

local lsp_augroup = vim.api.nvim_create_augroup("peter.lsp", { clear = true })
vim.api.nvim_create_autocmd("LspAttach", {
	group = lsp_augroup,
	callback = function(args)
		vim.bo[args.buf].omnifunc = "v:lua.MiniCompletion.completefunc_lsp"
		vim.keymap.set("n", "gd", vim.lsp.buf.definition, {
			buffer = args.buf,
			desc = "LSP: Go to definition",
		})
	end,
})

local snippets = require("mini.snippets")
snippets.setup()
vim.api.nvim_create_autocmd("InsertLeave", {
	group = lsp_augroup,
	callback = function()
		while snippets.session.get() do
			snippets.session.stop()
		end
	end,
})

vim.diagnostic.config({
	severity_sort = true,
	virtual_text = {
		prefix = "✕ ",
		current_line = true,
		virt_text_pos = "eol_right_align",
		source = "if_many",
	},
	update_in_insert = false,
})

vim.keymap.set("n", "<C-k>", vim.diagnostic.open_float, { desc = "Show diagnostics under cursor" })
vim.keymap.set("n", "<leader>lx", vim.diagnostic.setloclist, { desc = "LSP: Diagnostics to quickfix list" })
vim.keymap.set("n", "<leader>,x", function()
	vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, { desc = "Toggle diagnostics" })

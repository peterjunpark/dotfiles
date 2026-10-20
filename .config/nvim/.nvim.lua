-- Project-local config for editing this Neovim configuration.
vim.lsp.config("lua_ls", {
	settings = {
		Lua = {
			runtime = {
				version = "LuaJIT",
				path = {
					"lua/?.lua",
					"lua/?/init.lua",
				},
			},
			workspace = {
				ignoreSubmodules = true,
				checkThirdParty = false,
				library = {
					vim.env.VIMRUNTIME,
				},
			},
		},
	},
})

local nvim_config = vim.api.nvim_create_augroup("peter.nvim_config", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
	group = nvim_config,
	pattern = "lua",
	callback = function(args)
		vim.keymap.set("n", "<localleader>e", "<cmd>.lua<CR>", {
			desc = "Lua: Execute line",
			buffer = args.buf,
		})
		vim.keymap.set("v", "<localleader>e", ":lua<CR>", {
			desc = "Lua: Execute selection",
			buffer = args.buf,
		})
		vim.keymap.set("n", "<localleader>s", "<cmd>source %<CR>", {
			desc = "Lua: Source file",
			buffer = args.buf,
		})
	end,
})

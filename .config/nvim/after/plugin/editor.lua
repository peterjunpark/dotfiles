vim.pack.add({
	{ src = "https://github.com/nvim-mini/mini.hipatterns" },
	{ src = "https://github.com/nvim-mini/mini.indentscope" },
	{ src = "https://github.com/nvim-mini/mini.animate" },
	{ src = "https://github.com/nvim-mini/mini.ai" },
	{ src = "https://github.com/nvim-mini/mini.splitjoin" },
	{ src = "https://github.com/nvim-mini/mini.surround" },
})

local hipatterns = require("mini.hipatterns")
hipatterns.setup({
	highlighters = {
		fixme = { pattern = "%f[%w]()FIXME()%f[%W]", group = "MiniHipatternsFixme" },
		hack = { pattern = "%f[%w]()HACK()%f[%W]", group = "MiniHipatternsHack" },
		todo = { pattern = "%f[%w]()TODO()%f[%W]", group = "MiniHipatternsTodo" },
		note = { pattern = "%f[%w]()NOTE()%f[%W]", group = "MiniHipatternsNote" },
		hex_color = hipatterns.gen_highlighter.hex_color(),
	},
})

require("mini.indentscope").setup({
	symbol = "│",
	options = { try_as_border = true },
})

local ed_augroup = vim.api.nvim_create_augroup("peter.editor", { clear = true })
vim.api.nvim_create_autocmd("FileType", {
	group = ed_augroup,
	pattern = { "oil" },
	callback = function()
		vim.b.miniindentscope_disable = true
	end,
})
vim.api.nvim_create_autocmd("TermOpen", {
	group = ed_augroup,
	callback = function()
		vim.b.miniindentscope_disable = true
	end,
})

local animate = require("mini.animate")
animate.setup({
	cursor = { timing = animate.gen_timing.linear({ duration = 40, unit = "total" }) },
	scroll = { timing = animate.gen_timing.linear({ duration = 40, unit = "total" }) },
	resize = { timing = animate.gen_timing.linear({ duration = 40, unit = "total" }) },
	open = { timing = animate.gen_timing.linear({ duration = 40, unit = "total" }) },
	close = { timing = animate.gen_timing.linear({ duration = 40, unit = "total" }) },
})

require("mini.ai").setup()
require("mini.splitjoin").setup()
require("mini.surround").setup()

local notepad = require("notepad")
notepad.setup()
vim.keymap.set("n", "<leader>n", notepad.open, { desc = "Open notepad" })

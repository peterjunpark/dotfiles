vim.pack.add({
	{ src = "https://github.com/nvim-mini/mini.icons" },
	{ src = "https://github.com/nvim-mini/mini.notify" },
	{ src = "https://github.com/nvim-mini/mini.statuscolumn" },
	{ src = "https://github.com/nvim-mini/mini.statusline" },
	{ src = "https://github.com/nvim-mini/mini.tabline" },
})

vim.cmd.colorscheme("verdigris")

local icons = require("mini.icons")
local icons_config = {}
if vim.fn.has("wsl") == 1 then
	icons_config = { style = "ascii" }
end
icons.setup(icons_config)
icons.tweak_lsp_kind()

require("mini.notify").setup()
require("mini.statuscolumn").setup()
require("mini.statusline").setup()
require("mini.tabline").setup()

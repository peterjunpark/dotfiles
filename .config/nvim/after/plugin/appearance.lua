vim.pack.add({
	{ src = "https://github.com/nvim-mini/mini.icons" },
	{ src = "https://github.com/nvim-mini/mini.notify" },
	{ src = "https://github.com/nvim-mini/mini.statuscolumn" },
	{ src = "https://github.com/nvim-mini/mini.statusline" },
	{ src = "https://github.com/nvim-mini/mini.tabline" },
	{ src = "https://github.com/sainnhe/everforest" },
})

vim.g.everforest_background = "hard"
vim.g.everforest_better_performance = 1
vim.g.everforest_disable_italic_comment = 1
vim.g.everforest_float_style = "dim"
vim.g.everforest_pmenu_style = "dim"
vim.g.everforest_ui_contrast = "high"
vim.cmd.colorscheme("everforest")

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

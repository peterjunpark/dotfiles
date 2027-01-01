vim.pack.add({
	{ src = "https://github.com/nvim-mini/mini.icons" },
	{ src = "https://github.com/nvim-mini/mini.notify" },
	{ src = "https://github.com/nvim-mini/mini.statuscolumn" },
	{ src = "https://github.com/nvim-mini/mini.statusline" },
	{ src = "https://github.com/nvim-mini/mini.tabline" },
})

local terminal_palette = {
	"#14161B", "#C49692", "#8BBE97", "#C2AE76", "#82AAC6", "#C49DC6", "#6EC0C0", "#E0E2EA",
	"#4F5258", "#FFC0B9", "#B3F6C0", "#FCE094", "#A6DBFF", "#FFCAFF", "#8CF8F7", "#EEF1F8",
}
for i, hex in ipairs(terminal_palette) do
	vim.g["terminal_color_" .. (i - 1)] = hex
end

local icons = require("mini.icons")
local icons_config = {}
if not vim.g.have_nerd_font then
	icons_config = { style = "ascii" }
end
icons.setup(icons_config)
icons.tweak_lsp_kind()

require("mini.notify").setup()
require("mini.statuscolumn").setup()
require("mini.statusline").setup()
require("mini.tabline").setup()

-- Use undercurls instead of underlines for diagnostics.
vim.cmd([[
	highlight DiagnosticUnderlineError gui=undercurl cterm=undercurl
	highlight DiagnosticUnderlineWarn  gui=undercurl cterm=undercurl
	highlight DiagnosticUnderlineInfo  gui=undercurl cterm=undercurl
	highlight DiagnosticUnderlineHint  gui=undercurl cterm=undercurl
	highlight DiagnosticUnderlineOk    gui=undercurl cterm=undercurl
]])

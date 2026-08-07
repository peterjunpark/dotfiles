-- Reset highlighting.
vim.cmd.highlight("clear")
if vim.fn.exists("syntax_on") then
    vim.cmd.syntax("reset")
end
vim.o.termguicolors = true
vim.cmd.colorscheme("default")
vim.g.colors_name = "refault"

local colors = {
    dark = {
        blue = "NvimDarkBlue", -- #004c73
        cyan = "NvimDarkCyan", -- #007373
        green = "NvimDarkGreen", -- #005523
        grey1 = "NvimDarkGrey1", -- #07080d
        grey2 = "NvimDarkGrey2", -- #14161b
        grey3 = "NvimDarkGrey3", -- #2c2e33
        grey4 = "NvimDarkGrey4", -- #4f5258
        magenta = "NvimDarkMagenta", -- #470045
        red = "NvimDarkRed", -- #590008
        yellow = "NvimDarkYellow", -- #6b5300
        lo_blue = "NvimLightBlue", -- #a6dbff
        lo_cyan = "NvimLightCyan", -- #8cf8f7
        lo_green = "NvimLightGreen", -- #b3f6c0
        lo_grey1 = "NvimLightGrey1", -- #eef1f8
        lo_grey2 = "NvimLightGrey2", -- #e0e2ea
        lo_grey3 = "NvimLightGrey3", -- #c4c6cd
        lo_grey4 = "NvimLightGrey4", -- #9b9ea4
        lo_magenta = "NvimLightMagenta", -- #ffcaff
        lo_red = "NvimLightRed", -- #ffc0b9
        lo_yellow = "NvimLightYellow", -- #fce094
    },
    light = {
        blue = "NvimLightBlue", -- #a6dbff
        cyan = "NvimLightCyan", -- #8cf8f7
        green = "NvimLightGreen", -- #b3f6c0
        grey1 = "NvimLightGrey1", -- #eef1f8
        grey2 = "NvimLightGrey2", -- #e0e2ea
        grey3 = "NvimLightGrey3", -- #c4c6cd
        grey4 = "NvimLightGrey4", -- #9b9ea4
        magenta = "NvimLightMagenta", -- #ffcaff
        red = "NvimLightRed", -- #ffc0b9
        yellow = "NvimLightYellow", -- #fce094
        lo_blue = "NvimDarkBlue", -- #004c73
        lo_cyan = "NvimDarkCyan", -- #007373
        lo_green = "NvimDarkGreen", -- #005523
        lo_grey1 = "NvimDarkGrey1", -- #07080d
        lo_grey2 = "NvimDarkGrey2", -- #14161b
        lo_grey3 = "NvimDarkGrey3", -- #2c2e33
        lo_grey4 = "NvimDarkGrey4", -- #4f5258
        lo_magenta = "NvimDarkMagenta", -- #470045
        lo_red = "NvimDarkRed", -- #590008
        lo_yellow = "NvimDarkYellow", -- #6b5300
    },
}

local is_dark = vim.o.background == "dark"
-- local bg = is_dark and colors.dark or colors.light
local fg = is_dark and colors.light or colors.dark

local p = {
    comment = fg.grey4,
    indentscope = fg.magenta,
}

---@type table<string, vim.api.keyset.highlight>
local groups = {
    Comment = { fg = p.comment, italic = true },
    Constant = { bold = true },

    TablineSel = { bold = true, underline = true },

    -- Plugins
    -- RenderMarkdownCode = { link = "NormalFloat" },
    MiniIndentscopeSymbol = { fg = p.indentscope },
}

for group, opts in pairs(groups) do
    vim.api.nvim_set_hl(0, group, opts)
end

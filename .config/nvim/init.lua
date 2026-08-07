--                                          .-----.   .------------------------.
--                                          | === |   |.-""""""""""""""""""""-.|
--                                          |-----|   ||                      ||
--                                          | === |   ||                      ||
--                                          |-----|   ||                      ||
--                                          | === |   ||    > nvim|           ||
--                                          |-----|   ||                      ||
--                                          |:::::|   |'-....................-'|
--                                          |_o___|   `""")----------------("""`
--                                                      /:::::::::||:::::::::\
--                                                     /::========||==hjkl==::\
--                                                    '"""""""""""''"""""""""""'
vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.have_nerd_font = true

-- :options
vim.o.autoread = true
vim.o.autoindent = true
vim.o.breakindent = true
vim.o.breakindentopt = "list:-1"
vim.o.smartindent = true
vim.o.cmdwinheight = 12
vim.o.complete = ".,w,b,kspell"
vim.o.completeopt = "menuone,noselect,fuzzy,nosort"
vim.o.conceallevel = 0
vim.o.colorcolumn = "+1"
vim.o.cursorline = true
vim.o.cursorlineopt = "screenline,number"
vim.o.cursorcolumn = true
vim.o.formatoptions = "rqnl1j"
vim.o.inccommand = "split"
vim.o.infercase = true
vim.o.ignorecase = true
vim.o.iskeyword = "@,48-57,_,192-255,-"
vim.o.signcolumn = "yes"
vim.o.smartcase = true
-- vim.o.laststatus = 3
vim.o.list = true
vim.opt.listchars = {
    -- leadmultispace = "»   ",
    tab = "» ",
    nbsp = "󱁐",
    trail = "·",
    precedes = "",
    extends = "",
}
vim.o.mouse = "a"
vim.o.number = true
vim.o.numberwidth = 1
vim.o.relativenumber = true
vim.o.scrolloff = 12
-- vim.o.showmode = false
vim.o.signcolumn = "yes"
vim.o.spelloptions = "camel"
vim.o.splitkeep = "screen"
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.swapfile = false
vim.o.timeoutlen = 300
vim.o.undofile = true
vim.o.virtualedit = "block"
vim.o.winborder = "single"
vim.o.wrap = false

-- Sync clipboard between OS and Neovim.
vim.schedule(function()
    vim.o.clipboard = "unnamedplus"
end)

local ui_augroup = vim.api.nvim_create_augroup("peter.ui", { clear = true })

vim.api.nvim_create_autocmd("TextYankPost", {
    desc = "Highlight when yanking text.",
    group = ui_augroup,
    callback = function()
        vim.highlight.on_yank()
    end,
})

vim.api.nvim_create_autocmd("VimResized", {
    desc = "Resize splits when OS window is resized.",
    group = ui_augroup,
    callback = function()
        vim.cmd("tabdo wincmd =")
    end,
})

vim.api.nvim_create_autocmd("InsertEnter", {
    desc = "Show absolute line numbers in insert mode.",
    group = ui_augroup,
    callback = function()
        vim.wo.relativenumber = false
    end,
})

vim.api.nvim_create_autocmd("InsertLeave", {
    desc = "Show relative line numbers when exiting insert mode.",
    group = ui_augroup,
    callback = function()
        vim.wo.relativenumber = true
    end,
})

local function key(lhs, rhs, desc, mode)
    mode = mode or "n"
    vim.keymap.set(mode, lhs, rhs, { desc = desc })
end

key("x", [["_x]], "Yeet to black hole on x")
key("<C-n>", "<cmd>set paste<CR>m`o<Esc>``<cmd>set nopaste<CR>", "Insert blank line below")
key("<C-p>", "<cmd>set paste<CR>m`O<Esc>``<cmd>set nopaste<CR>", "Insert blank line above")
vim.keymap.set("n", "<C-/>", "gcc", { desc = "Toggle comment line", remap = true })
vim.keymap.set("v", "<C-/>", "gc", { desc = "Toggle comment selection", remap = true })
-- this one's for windows/wsl
vim.keymap.set("n", "<C-_>", "gcc", { desc = "Toggle comment line", remap = true })
vim.keymap.set("v", "<C-_>", "gc", { desc = "Toggle comment selection", remap = true })

key("<C-d>", "<C-d>zz", "Scroll half page down and center")
key("<C-u>", "<C-u>zz", "Scroll half page up and center")
key("<C-f>", "<C-f>zz", "Scroll full page down and center")
key("<C-b>", "<C-b>zz", "Scroll full page up and center")
key("J", ":m '>+1<CR>gv=gv", "Move selection down", "v")
key("K", ":m '<-2<CR>gv=gv", "Move selection up", "v")
key("g/", "<Esc>/\\%V", "Search inside selection")
key("<Esc>", "<cmd>nohlsearch<CR>", "Clear search highlights")

key("<Tab>", "<cmd>bnext<CR>", "Go to next buffer")
key("<Backspace>", "<cmd>bprev<CR>", "Go to previous buffer")

key("<leader><space>r", "<cmd>restart<CR>", "Restart Neovim")
key("<leader><space>u", vim.pack.update, "vim.pack: Update Neovim plugins")
key("<leader><space>n", "<cmd>e $MYVIMRC<CR>", "Edit Neovim config")
key("<leader><space>b", "<cmd>e ~/.bashrc<CR>", "Edit Bash config")
key("<leader><space>l", "<cmd>checkhealth vim.lsp<CR>", "LSP info")
key("<leader><space>c", function()
    if vim.o.background == "light" then
        vim.o.background = "dark"
        return
    end
    vim.o.background = "light"
end, "Toggle dark/light mode")

vim.pack.add({
    { src = "https://github.com/nvim-mini/mini.icons" },
    { src = "https://github.com/nvim-mini/mini.notify" },
    { src = "https://github.com/nvim-mini/mini.statusline" },
    { src = "https://github.com/nvim-mini/mini.tabline" },
    { src = "https://github.com/vimcolorschemes/olive-crt.nvim" },
})

vim.cmd.colorscheme("olive-crt")

local icons = require("mini.icons")
local icons_config = {}
if vim.fn.has("wsl") == 1 then
    icons_config = { style = "ascii" }
end
icons.setup(icons_config)
icons.tweak_lsp_kind()

require("mini.notify").setup()
require("mini.statusline").setup()
require("mini.tabline").setup()

vim.pack.add({
    { src = "https://github.com/lewis6991/gitsigns.nvim" },
    { src = "https://github.com/nvim-mini/mini.clue" },
    { src = "https://github.com/nvim-mini/mini.cmdline" },
    { src = "https://github.com/nvim-mini/mini.pick" },
    { src = "https://github.com/nvim-mini/mini.extra" },
    { src = "https://github.com/nvim-mini/mini.bufremove" },
    { src = "https://github.com/stevearc/oil.nvim" },
    { src = "https://github.com/MeanderingProgrammer/render-markdown.nvim" },
})

require("gitsigns").setup({
    signs = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "" },
        topdelete = { text = "" },
        changedelete = { text = "▎" },
        untracked = { text = "▎" },
    },
    signs_staged = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "" },
        topdelete = { text = "" },
        changedelete = { text = "▎" },
    },
    current_line_blame = true,
    current_line_blame_opts = {
        delay = 800,
    },
})

local clue = require("mini.clue")
clue.setup({
    triggers = {
        { mode = "n", keys = "<leader>" },
        { mode = "x", keys = "<leader>" },
        { mode = "n", keys = "<localleader>" },
        { mode = "v", keys = "<localleader>" },
        -- Built-in completion
        { mode = "i", keys = "<C-x>" },
        -- `g` key
        { mode = "n", keys = "g" },
        { mode = "x", keys = "g" },
        -- Marks
        { mode = "n", keys = "'" },
        { mode = "n", keys = "`" },
        { mode = "x", keys = "'" },
        { mode = "x", keys = "`" },
        -- Registers
        { mode = "n", keys = '"' },
        { mode = "x", keys = '"' },
        { mode = "i", keys = "<C-r>" },
        { mode = "c", keys = "<C-r>" },
        -- Window commands
        { mode = "n", keys = "<C-w>" },
        -- `z` key
        { mode = "n", keys = "z" },
        { mode = "x", keys = "z" },
    },
    clues = {
        clue.gen_clues.square_brackets(),
        clue.gen_clues.builtin_completion(),
        clue.gen_clues.g(),
        clue.gen_clues.marks(),
        clue.gen_clues.registers(),
        clue.gen_clues.windows(),
        clue.gen_clues.z(),
        { mode = "n", keys = "<leader><space>", desc = "+Settings" },
        { mode = "n", keys = "<leader>p", desc = "+Pick" },
    },
    window = {
        delay = 200,
        config = {
            width = 48,
        },
    },
})

require("mini.cmdline").setup()

local function key(lhs, rhs, desc, mode)
    mode = mode or "n"
    vim.keymap.set(mode, lhs, rhs, { desc = desc })
end

local picker = require("mini.pick")
picker.setup({
    window = {
        config = function()
            local height = math.floor(0.618 * vim.o.lines)
            local width = math.floor(0.618 * vim.o.columns)
            return {
                anchor = "NW",
                height = height,
                width = width,
                row = math.floor(0.5 * (vim.o.lines - height)),
                col = math.floor(0.5 * (vim.o.columns - width)),
            }
        end,
    },
})

local extra = require("mini.extra")
extra.setup()

local function pick_buffers()
    picker.builtin.buffers({}, {
        mappings = {
            delete = {
                char = "<C-d>",
                func = function()
                    vim.api.nvim_buf_delete(picker.get_picker_matches().current.bufnr, {})
                end,
            },
        },
    })
end
key("<leader>b", pick_buffers, "Pick: Buffers")
key("<leader>f", picker.builtin.files, "Pick: Files")
key("<leader>/", picker.builtin.grep_live, "Pick: Grep")
key("<leader>h", picker.builtin.help, "Pick: Help")
key("<leader>;", picker.builtin.resume, "Pick: Resume")
key("<leader>r", extra.pickers.registers, "Pick: Registers")
key("<leader>m", extra.pickers.marks, "Pick: Marks")
key("<leader>pc", extra.pickers.colorschemes, "Colorschemes")
key("<leader>ph", extra.pickers.hl_groups, "Highlight groups")
key("<leader>pk", extra.pickers.keymaps, "Keymaps")
key("<leader>p;", extra.pickers.commands, "Commands")

key("<leader>c", function()
    extra.pickers.lsp({ scope = "declaration" })
end, "Pick: LSP (declaration)")
key("<leader>d", function()
    extra.pickers.lsp({ scope = "definition" })
end, "Pick: LSP (definition)")
key("<leader>i", function()
    extra.pickers.lsp({ scope = "implementation" })
end, "Pick: LSP (implementation)")
key("<leader>r", function()
    extra.pickers.lsp({ scope = "references" })
end, "Pick: LSP (references)")
key("<leader>t", function()
    extra.pickers.lsp({ scope = "type_definition" })
end, "Pick: LSP (type definition)")
key("<leader>s", function()
    extra.pickers.lsp({ scope = "document_symbol" })
end, "Pick: LSP (document symbols)")
key("<leader>S", function()
    extra.pickers.lsp({ scope = "workspace_symbol_live" })
end, "Pick: LSP (workspace symbols)")

key("<leader>q", require("mini.bufremove").delete, "Delete buffer")

local oil = require("oil")
local oil_detail = false
oil.setup({
    default_file_explorer = true,
    delete_to_trash = true,
    skip_confirm_for_simple_edits = true,
    view_options = {
        show_hidden = true,
    },
    keymaps = {
        ["q"] = "actions.close",
        ["<CR>"] = "actions.select",
        ["<C-v>"] = {
            "actions.select",
            opts = { vertical = true },
            desc = "Open the entry in a vertical split",
        },
        ["<C-x>"] = {
            "actions.select",
            opts = { horizontal = true },
            desc = "Open the entry in a horizontal split",
        },
        ["<C-t>"] = { "actions.select", opts = { tab = true }, desc = "Open the entry in new tab" },
        ["<C-p>"] = "actions.preview",
        ["<C-l>"] = "actions.refresh",
        ["g?"] = "actions.show_help",
        ["gd"] = {
            desc = "Toggle file detail view",
            callback = function()
                oil_detail = not oil_detail
                if oil_detail then
                    oil.set_columns({ "icon", "permissions", "size", "mtime" })
                else
                    oil.set_columns({ "icon" })
                end
            end,
        },
        ["-"] = "actions.parent",
        ["_"] = "actions.open_cwd",
        ["`"] = "actions.cd",
        ["~"] = { "actions.cd", opts = { scope = "tab" }, desc = ":tcd to the current oil directory" },
        ["gs"] = "actions.change_sort",
        ["gx"] = "actions.open_external",
        ["g."] = "actions.toggle_hidden",
        ["g\\"] = "actions.toggle_trash",
    },
    float = {
        border = vim.o.winborder,
    },
    confirmation = {
        border = vim.o.winborder,
    },
    ssh = {
        border = vim.o.winborder,
    },
    keymaps_help = {
        border = vim.o.winborder,
    },
})
key("<leader>e", oil.open, "Oil: Current directory")

require("terminal").setup()

local render_markdown = require("render-markdown")
-- render_markdown.setup({
--     enabled = true,
-- })
key("<leader><leader>m", render_markdown.toggle, "Toggle render-markdown")

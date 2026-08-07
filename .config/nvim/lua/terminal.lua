-- Floating terminal
local M = {}

local term_buf = nil
local term_win = nil

local function get_win_config()
    local height = math.floor(0.75 * vim.o.lines)
    local width = math.floor(0.75 * vim.o.columns)
    return {
        relative = "editor",
        height = height,
        width = width,
        row = math.floor(0.5 * (vim.o.lines - height)),
        col = math.floor(0.5 * (vim.o.columns - width)),
        style = "minimal",
        border = vim.o.winborder,
    }
end

M.toggle = function()
    if term_win and vim.api.nvim_win_is_valid(term_win) then
        vim.api.nvim_win_hide(term_win)
        term_win = nil
        return
    end

    if term_buf and vim.api.nvim_buf_is_valid(term_buf) then
        term_win = vim.api.nvim_open_win(term_buf, true, get_win_config())
        vim.cmd.startinsert()
    else
        term_buf = vim.api.nvim_create_buf(false, true)
        term_win = vim.api.nvim_open_win(term_buf, true, get_win_config())
        vim.cmd.term()
        vim.cmd.startinsert()
    end
end

M.setup = function()
    vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>")
    vim.keymap.set({ "n", "t" }, "<C-\\>", M.toggle, { desc = "Toggle terminal" })
end

return M

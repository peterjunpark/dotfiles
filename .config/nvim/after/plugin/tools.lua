vim.pack.add({
	{ src = "https://github.com/lewis6991/gitsigns.nvim" },
	{ src = "https://github.com/nvim-mini/mini.clue" },
	{ src = "https://github.com/nvim-mini/mini.cmdline" },
	{ src = "https://github.com/nvim-mini/mini.pick" },
	{ src = "https://github.com/nvim-mini/mini.extra" },
	{ src = "https://github.com/nvim-mini/mini.bufremove" },
	{ src = "https://github.com/stevearc/oil.nvim" },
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
		{ mode = "n", keys = "<leader>,",       desc = "+Settings" },
		{ mode = "n", keys = "<leader><space>", desc = "+Pick" },
		{ mode = "n", keys = "<leader>l",       desc = "+LSP" },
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

picker.registry.godoc = function()
	require("godoc").pick()
end

vim.api.nvim_create_user_command("GoDoc", function(opts)
	require("godoc").pick(vim.trim(opts.args))
end, { nargs = "?", desc = "Search Go documentation" })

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
key("<leader><space>c", extra.pickers.colorschemes, "Colorschemes")
key("<leader><space>h", extra.pickers.hl_groups, "Highlight groups")
key("<leader><space>k", extra.pickers.keymaps, "Keymaps")
key("<leader><space>;", extra.pickers.commands, "Commands")

key("<leader>lc", function()
	extra.pickers.lsp({ scope = "declaration" })
end, "Pick: LSP (declaration)")
key("<leader>li", function()
	extra.pickers.lsp({ scope = "implementation" })
end, "Pick: LSP (implementation)")
key("<leader>lr", function()
	extra.pickers.lsp({ scope = "references" })
end, "Pick: LSP (references)")
key("<leader>lt", function()
	extra.pickers.lsp({ scope = "type_definition" })
end, "Pick: LSP (type definition)")
key("<leader>ls", function()
	extra.pickers.lsp({ scope = "document_symbol" })
end, "Pick: LSP (document symbols)")
key("<leader>lS", function()
	extra.pickers.lsp({ scope = "workspace_symbol_live" })
end, "Pick: LSP (workspace symbols)")

local bufremove = require("mini.bufremove")
key("<leader>q", bufremove.delete, "Delete buffer")
key("<leader>Q", function()
	local bufnr = vim.api.nvim_get_current_buf()
	local path = vim.api.nvim_buf_get_name(bufnr)

	if path == "" or vim.fn.filereadable(path) == 0 then
		vim.notify("Current buffer is not a readable file", vim.log.levels.WARN)
		return
	end

	local message = "Permanently delete " .. path .. "?"
	if vim.bo[bufnr].modified then
		message = "Discard unsaved changes and permanently delete " .. path .. "?"
	end
	if vim.fn.confirm(message, "&Yuh\n&Nah", 2) ~= 1 then
		return
	end

	if not bufremove.delete(bufnr, true) then
		return
	end

	local ok, err = vim.uv.fs_unlink(path)
	if not ok then
		vim.notify("File could not be deleted: " .. err, vim.log.levels.ERROR)
		return
	end

	vim.notify("Deleted " .. path)
end, "Delete buffer and file")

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
key("<leader>e", function()
	if vim.b.notepad then
		oil.open(vim.fn.getcwd())
	else
		oil.open()
	end
end, "Oil: Current directory")

require("terminal").setup()

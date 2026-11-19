-- Use Neovim's built-in start screen on bare startup; start typing to open notepad.
local M = {}

local defaults = {
	path = vim.fs.joinpath(vim.fn.stdpath("data"), "NOTEPAD"),
	open_on_startup = true,
	splash = true,
	template = "# Notepad\n\n",
	filetype = "markdown",
}

local opts = defaults

local notepad_augroup = vim.api.nvim_create_augroup("peter.notepad", { clear = true })

local function ensure_file()
	vim.fn.mkdir(vim.fs.dirname(opts.path), "p")
	if vim.fn.filereadable(opts.path) == 1 then
		return
	end
	-- `writefile()` terminates each line, so drop the template's trailing newline.
	local template = opts.template:gsub("\n$", "")
	vim.fn.writefile(vim.split(template, "\n", { plain = true }), opts.path)
end

local function find_notepad_buf()
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_get_name(buf) == opts.path then
			return buf
		end
	end
end

local function is_empty_startup_buffer(buf)
	return vim.api.nvim_buf_is_valid(buf)
		and vim.api.nvim_buf_get_name(buf) == ""
		and vim.bo[buf].buftype == ""
		and not vim.bo[buf].modified
		and vim.api.nvim_buf_line_count(buf) == 1
		and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
end

local function intro_will_show(buf)
	if not is_empty_startup_buffer(buf) then
		return false
	end
	if #vim.api.nvim_tabpage_list_wins(0) ~= 1 then
		return false
	end
	if vim.o.shortmess:find("I", 1, true) then
		return false
	end
	-- The intro only draws when it has room for the logo and text.
	local width = vim.api.nvim_win_get_width(0)
	local height = vim.api.nvim_win_get_height(0)
	return width >= 50 and math.floor((height - 18) / 2) >= 2
end

local function watch_start_buffer(buf)
	vim.api.nvim_create_autocmd("InsertEnter", {
		group = notepad_augroup,
		buffer = buf,
		desc = "Open notepad when typing on the start screen.",
		callback = function()
			-- `:edit` reuses the start buffer for a real file, so only act
			-- while it is still unnamed.
			if vim.api.nvim_buf_get_name(buf) == "" then
				-- Editing synchronously here resets buffer-local trigger
				-- mappings (like mini.clue's) without restoring them.
				vim.schedule(M.open)
			end
		end,
	})
end

M.open = function()
	-- Focus the notepad window if it is already visible.
	local buf = find_notepad_buf()
	if buf then
		local win = vim.fn.bufwinid(buf)
		if win ~= -1 then
			vim.api.nvim_set_current_win(win)
			return
		end
	end

	ensure_file()
	vim.cmd.edit({ args = { opts.path } })
	if opts.filetype and vim.bo.filetype ~= opts.filetype then
		vim.bo.filetype = opts.filetype
	end
	vim.b.notepad = true
end

M.startup = function()
	-- Leave the initial empty buffer alone so Neovim draws its real start screen.
	local buf = vim.api.nvim_get_current_buf()
	if opts.splash and intro_will_show(buf) then
		watch_start_buffer(buf)
	else
		M.open()
	end
end

local function should_open_on_startup()
	if not opts.open_on_startup or vim.env.NVIM_NOTEPAD == "0" then
		return false
	end
	-- No file arguments, no piped stdin, and not headless.
	if vim.fn.argc() ~= 0 or vim.uv.guess_handle(0) ~= "tty" then
		return false
	end
	return not vim.tbl_contains(vim.v.argv, "--headless")
end

M.setup = function(user_opts)
	opts = vim.tbl_deep_extend("force", defaults, user_opts or {})
	opts.path = vim.fs.normalize(vim.fn.expand(opts.path))

	vim.api.nvim_create_user_command("Notepad", M.open, {
		desc = "Open notepad",
		force = true,
	})

	if not should_open_on_startup() then
		return
	end

	if vim.v.vim_did_enter == 1 then
		M.startup()
	else
		vim.api.nvim_create_autocmd("VimEnter", {
			group = notepad_augroup,
			desc = "Watch the start screen for typing.",
			once = true,
			callback = M.startup,
		})
	end
end

return M

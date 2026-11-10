-- Go documentation browser for mini.pick
local M = {}

local section_names = {
    FUNCTIONS = true,
    TYPES = true,
    CONSTANTS = true,
    VARIABLES = true,
    EXAMPLES = true,
    BUGS = true,
}

local function run(cmd, cwd)
    local ok, proc = pcall(vim.system, cmd, { cwd = cwd, text = true, timeout = 15000 })
    if not ok then
        return nil, tostring(proc)
    end

    local res = proc:wait()
    if res.code ~= 0 then
        local err = vim.trim(res.stderr or "")
        if err == "" then
            err = table.concat(cmd, " ") .. " failed"
        end
        return nil, err
    end

    return res.stdout or ""
end

local function run_go(args, cwd)
    local cmd = { "go" }
    vim.list_extend(cmd, args)
    return run(cmd, cwd)
end

local function split_lines(text)
    text = (text or ""):gsub("\r\n", "\n")
    if text == "" then
        return {}
    end
    text = text:gsub("\n$", "")
    return vim.split(text, "\n", { plain = true })
end

local function current_package(cwd)
    local out = run_go({ "list", "-f", "{{.ImportPath}}", "." }, cwd)
    return out and vim.trim(out) or nil
end

local function doc_args(pkg, opts)
    local args = { "doc" }
    if opts.all then
        table.insert(args, "-all")
    end
    if opts.unexported then
        table.insert(args, "-u")
    end
    table.insert(args, pkg)
    return args
end

local function trim_trailing_blanks(lines)
    while #lines > 0 and lines[#lines]:match("^%s*$") do
        table.remove(lines)
    end
    return lines
end

local function is_declaration(line)
    if line:match("^%S") == nil then
        return false
    end
    return line:match("^func ") ~= nil
        or line:match("^type ") ~= nil
        or line:match("^var ") ~= nil
        or line:match("^const ") ~= nil
end

local function parse_sections(doc, pkg)
    local lines = split_lines(doc)
    local items = {}

    local first = #lines + 1
    for i, line in ipairs(lines) do
        if section_names[line] or is_declaration(line) then
            first = i
            break
        end
    end

    local package_lines = {}
    for i = 1, first - 1 do
        table.insert(package_lines, lines[i])
    end
    trim_trailing_blanks(package_lines)
    if #package_lines > 0 then
        table.insert(items, { text = "package " .. pkg, lines = package_lines })
    end

    local current
    for i = first, #lines do
        local line = lines[i]
        if section_names[line] then
            current = nil
        elseif is_declaration(line) then
            current = { text = line, lines = { line } }
            table.insert(items, current)
        elseif current ~= nil then
            table.insert(current.lines, line)
        end
    end

    for _, item in ipairs(items) do
        trim_trailing_blanks(item.lines)
    end

    return items
end

local function preview(buf_id, lines)
    vim.bo[buf_id].modifiable = true
    vim.api.nvim_buf_set_lines(buf_id, 0, -1, false, lines)
end

local function open_doc(lines)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].swapfile = false
    vim.bo[buf].filetype = "markdown"

    local height = math.max(1, math.min(#lines, math.floor(vim.o.lines * 0.5)))
    local win = vim.api.nvim_open_win(buf, true, { split = "below", win = 0 })
    vim.api.nvim_win_set_height(win, height)
    vim.wo[win].number = false
    vim.wo[win].relativenumber = false
    vim.wo[win].signcolumn = "no"
    vim.wo[win].cursorline = false
    vim.wo[win].cursorcolumn = false
    vim.wo[win].wrap = true
    vim.wo[win].linebreak = true
    vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = buf, desc = "Close Go docs" })
end

local function notify_error(err)
    vim.notify("Go doc: " .. err, vim.log.levels.ERROR)
end

function M.pick_symbols(pkg, opts)
    opts = opts or {}
    local cwd = opts.cwd or vim.fn.expand("%:p:h")

    if opts.unexported == nil then
        opts.unexported = pkg == "." or pkg == current_package(cwd)
    end

    local doc, err = run_go(doc_args(pkg, { all = true, unexported = opts.unexported }), cwd)
    if not doc then
        notify_error(err)
        return
    end

    local items = parse_sections(doc, pkg)
    if #items == 0 then
        notify_error("no documentation found for " .. pkg)
        return
    end

    MiniPick.start({
        source = {
            name = "Go doc: " .. pkg,
            cwd = cwd,
            items = items,
            preview = function(buf_id, item)
                preview(buf_id, item.lines)
            end,
            choose = function(item)
                vim.schedule(function()
                    open_doc(item.lines)
                end)
            end,
        },
    })
end

function M.pick_packages(opts)
    opts = opts or {}
    local cwd = opts.cwd or vim.fn.expand("%:p:h")

    local out, err = run_go({ "list", "all" }, cwd)
    if not out then
        notify_error(err)
        return
    end

    local packages = split_lines(out)
    if #packages == 0 then
        notify_error("no packages found in " .. cwd)
        return
    end
    table.sort(packages)

    local current = current_package(cwd)
    local cache = {}

    local function package_lines(pkg)
        if cache[pkg] == nil then
            local doc, doc_err = run_go(doc_args(pkg, { unexported = pkg == current }), cwd)
            cache[pkg] = doc and split_lines(doc) or { "go doc " .. pkg .. " failed:", "", doc_err }
        end
        return cache[pkg]
    end

    MiniPick.start({
        source = {
            name = "Go doc: packages",
            cwd = cwd,
            items = packages,
            preview = function(buf_id, pkg)
                preview(buf_id, package_lines(pkg))
            end,
            choose = function(pkg)
                vim.schedule(function()
                    M.pick_symbols(pkg, { cwd = cwd, unexported = pkg == current })
                end)
            end,
        },
    })
end

function M.pick(pkg)
    local cwd = vim.fn.expand("%:p:h")
    if pkg == nil or pkg == "" then
        return M.pick_packages({ cwd = cwd })
    end
    return M.pick_symbols(pkg, { cwd = cwd })
end

return M

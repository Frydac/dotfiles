-- Agent review notes.
--
-- Coding agents (claude / codex / rovodev, via the `review-notes` skill in
-- ~/.agents/skills/review-notes/SKILL.md) write per-hunk explanations to
-- .review/notes.txt. This module shows them as diagnostics (virtual lines)
-- and loads them into quickfix in the agent's reading order. My own line
-- comments go to .review/feedback.txt in the same format, for the agent.
--
-- Format:  /abs/path:LINE: text   or   /abs/path:START-END: text
--          indented lines continue the previous entry, '#' lines before the
--          first entry are a summary header.

local M = {}

local NOTES = 'notes.txt'
local FEEDBACK = 'feedback.txt'

local ns = {
    [NOTES] = vim.api.nvim_create_namespace('review_notes'),
    [FEEDBACK] = vim.api.nvim_create_namespace('review_feedback'),
}

local severity = {
    [NOTES] = vim.diagnostic.severity.INFO,
    [FEEDBACK] = vim.diagnostic.severity.WARN,
}

-- virtual lines drawn by us (above the hunk / above the cursor line)
local ns_virt = vim.api.nvim_create_namespace('review_virt')
local ns_cursor = vim.api.nvim_create_namespace('review_cursor')

local hl = {
    [NOTES] = 'DiagnosticVirtualTextInfo',
    [FEEDBACK] = 'DiagnosticVirtualTextWarn',
}

-- display modes cycled by M.toggle():
--   above  = full note above the first line of its hunk
--   cursor = note(s) covering the cursor line, shown above the cursor line
local modes = { 'above', 'cursor', 'off' }
local mode_idx = 1
local cursor_key = nil -- 'buf:line' last rendered in cursor mode

local state = {
    dir = nil,                           -- active .review dir
    mtime = {},                          -- [file] = 'sec.nsec' last parsed
    parsed = { [NOTES] = {}, [FEEDBACK] = {} }, -- [file] = list of entries
    header = {},                         -- summary lines of notes.txt
}

local function apply_config()
    local m = modes[mode_idx]
    for kind, id in pairs(ns) do
        vim.diagnostic.config({
            virtual_text = false,
            virtual_lines = false,
            signs = m ~= 'off' and { text = { [severity[kind]] = kind == NOTES and '◆' or '✎' } } or false,
            underline = false,
            update_in_insert = false,
        }, id)
    end
end

--- Nearest .review dir above cwd, else above the current buffer.
local function find_dir()
    local root = vim.fs.root(vim.fn.getcwd(), '.review')
    if not root then
        local name = vim.api.nvim_buf_get_name(0)
        if name ~= '' and vim.bo.buftype == '' then
            root = vim.fs.root(name, '.review')
        end
    end
    return root and (root .. '/.review') or nil
end

--- .review dir to write into, created at the git root (or cwd) if missing.
local function ensure_dir()
    local dir = find_dir()
    if dir then return dir end
    local root = vim.fs.root(vim.fn.getcwd(), '.git') or vim.fn.getcwd()
    dir = root .. '/.review'
    vim.fn.mkdir(dir, 'p')
    return dir
end

local function parse(path, base)
    local entries, header = {}, {}
    local f = io.open(path, 'r')
    if not f then return entries, header end
    local cur
    for line in f:lines() do
        if line:match('^#') then
            if not cur then table.insert(header, (line:gsub('^#+%s*', ''))) end
        elseif line:match('^%s+%S') then
            if cur then table.insert(cur.lines, (line:gsub('^%s+', ''))) end
        else
            local file, l1, l2, text = line:match('^(%S-):(%d+)%-?(%d*):%s?(.*)$')
            if file then
                if file:sub(1, 1) ~= '/' then file = base .. '/' .. file end
                cur = {
                    file = vim.fs.normalize(file),
                    lnum = tonumber(l1),
                    end_lnum = tonumber(l2) or tonumber(l1),
                    lines = { text },
                }
                table.insert(entries, cur)
            end
        end
    end
    f:close()
    return entries, header
end

local function mtime_of(path)
    local st = vim.uv.fs_stat(path)
    return st and (st.mtime.sec .. '.' .. st.mtime.nsec) or nil
end

local function set_buf(bufnr)
    if not vim.api.nvim_buf_is_loaded(bufnr) then return end
    local name = vim.fs.normalize(vim.api.nvim_buf_get_name(bufnr))
    if name == '' then return end
    local line_count = vim.api.nvim_buf_line_count(bufnr)
    for kind, entries in pairs(state.parsed) do
        local diags = {}
        for _, e in ipairs(entries) do
            if e.file == name then
                local l1 = math.min(e.lnum, line_count) - 1
                table.insert(diags, {
                    lnum = math.max(l1, 0),
                    end_lnum = math.max(math.min(e.end_lnum, line_count) - 1, 0),
                    col = 0,
                    severity = severity[kind],
                    source = kind == NOTES and 'agent' or 'me',
                    message = table.concat(e.lines, '\n'),
                })
            end
        end
        vim.diagnostic.set(ns[kind], bufnr, diags)
    end
end

--- Virtual lines for `list` of {kind, entry}, placed above 0-based `row`.
local function place_virt(bufnr, nsid, row, list)
    local indent = vim.api.nvim_buf_call(bufnr, function() return vim.fn.indent(row + 1) end)
    local pad = string.rep(' ', math.max(indent, 0))
    local vl = {}
    for _, ke in ipairs(list) do
        local kind, e = ke[1], ke[2]
        local mark = kind == NOTES and '◆ ' or '✎ '
        for i, l in ipairs(e.lines) do
            table.insert(vl, { { pad .. (i == 1 and mark or '  ') .. l, hl[kind] } })
        end
    end
    vim.api.nvim_buf_set_extmark(bufnr, nsid, row, 0, { virt_lines = vl, virt_lines_above = true })
end

--- {kind, entry} pairs for file `name`, optionally only those covering `line`.
local function entries_for(name, line)
    local res = {}
    for _, kind in ipairs({ NOTES, FEEDBACK }) do
        for _, e in ipairs(state.parsed[kind]) do
            if e.file == name and (not line or (e.lnum <= line and line <= e.end_lnum)) then
                table.insert(res, { kind, e })
            end
        end
    end
    return res
end

local function render_buf(bufnr)
    if not vim.api.nvim_buf_is_loaded(bufnr) then return end
    vim.api.nvim_buf_clear_namespace(bufnr, ns_virt, 0, -1)
    vim.api.nvim_buf_clear_namespace(bufnr, ns_cursor, 0, -1)
    if modes[mode_idx] ~= 'above' then return end
    local name = vim.fs.normalize(vim.api.nvim_buf_get_name(bufnr))
    if name == '' then return end
    local line_count = vim.api.nvim_buf_line_count(bufnr)
    -- group entries starting on the same line into one block
    local by_row, rows = {}, {}
    for _, ke in ipairs(entries_for(name)) do
        local row = math.max(math.min(ke[2].lnum, line_count) - 1, 0)
        if not by_row[row] then by_row[row] = {}; table.insert(rows, row) end
        table.insert(by_row[row], ke)
    end
    for _, row in ipairs(rows) do place_virt(bufnr, ns_virt, row, by_row[row]) end
end

local function render_cursor()
    if modes[mode_idx] ~= 'cursor' then return end
    local bufnr = vim.api.nvim_get_current_buf()
    local line = vim.fn.line('.')
    local key = bufnr .. ':' .. line
    if key == cursor_key then return end
    cursor_key = key
    for _, b in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(b) then vim.api.nvim_buf_clear_namespace(b, ns_cursor, 0, -1) end
    end
    local name = vim.fs.normalize(vim.api.nvim_buf_get_name(bufnr))
    if name == '' then return end
    local list = entries_for(name, line)
    if #list > 0 then place_virt(bufnr, ns_cursor, line - 1, list) end
end

--- Neovim hides virt_lines_above of the window's top line; when the cursor
--- sits on such a line, scroll the note into view (topfill).
local function reveal_above()
    local m = modes[mode_idx]
    if m == 'off' then return end
    local line = vim.fn.line('.')
    if line ~= vim.fn.line('w0') then return end
    local n = 0
    for _, id in ipairs({ ns_virt, ns_cursor }) do
        for _, mk in ipairs(vim.api.nvim_buf_get_extmarks(0, id, { line - 1, 0 }, { line - 1, -1 }, { details = true })) do
            if mk[4].virt_lines_above then n = n + #mk[4].virt_lines end
        end
    end
    local n_fit = math.min(n, vim.api.nvim_win_get_height(0) - 1)
    if n_fit > 0 and vim.fn.winsaveview().topfill < n_fit then
        vim.fn.winrestview({ topfill = n_fit })
    end
end

local function render_all()
    cursor_key = nil
    for _, b in ipairs(vim.api.nvim_list_bufs()) do render_buf(b) end
    render_cursor()
end

local function set_all()
    for _, b in ipairs(vim.api.nvim_list_bufs()) do set_buf(b) end
    render_all()
end

--- Re-read the review files if they changed (or `force`). Cheap to call often.
function M.refresh(force)
    local dir = find_dir()
    if dir ~= state.dir then
        state.dir, state.mtime, force = dir, {}, true
    end
    if not dir then
        if force then
            state.parsed = { [NOTES] = {}, [FEEDBACK] = {} }
            state.header = {}
            set_all()
        end
        return
    end
    local changed = {}
    for _, kind in ipairs({ NOTES, FEEDBACK }) do
        local path = dir .. '/' .. kind
        local mt = mtime_of(path)
        if force or mt ~= state.mtime[kind] then
            state.mtime[kind] = mt
            local entries, header = parse(path, vim.fs.dirname(dir))
            state.parsed[kind] = entries
            if kind == NOTES then state.header = header end
            changed[kind] = true
        end
    end
    if changed[NOTES] or changed[FEEDBACK] then
        set_all()
        if changed[NOTES] and not force and #state.parsed[NOTES] > 0 then
            vim.notify(string.format('Review: %d notes%s', #state.parsed[NOTES],
                state.header[1] and (' - ' .. state.header[1]) or ''), vim.log.levels.INFO)
        end
    end
end

--- Load agent notes into quickfix (agent's order) and jump to the first.
function M.open()
    M.refresh(true)
    local items = {}
    for _, e in ipairs(state.parsed[NOTES]) do
        table.insert(items, {
            filename = e.file,
            lnum = e.lnum,
            end_lnum = e.end_lnum,
            text = e.lines[1],
            type = 'I',
        })
        -- continuation lines as invalid items: visible in the qf window,
        -- skipped by :cnext/:cprev (]q / [q)
        for i = 2, #e.lines do
            table.insert(items, { text = '    ' .. e.lines[i], valid = 0 })
        end
    end
    if #items == 0 then
        vim.notify('Review: no notes' .. (state.dir and (' in ' .. state.dir) or ' (.review not found)'),
            vim.log.levels.WARN)
        return
    end
    vim.fn.setqflist({}, ' ', {
        title = 'Review: ' .. (state.header[1] or state.dir),
        items = items,
    })
    vim.cmd('botright copen')
    vim.cmd('cfirst')
end

--- Append a comment for the cursor line / visual range to feedback.txt.
function M.comment()
    local name = vim.api.nvim_buf_get_name(0)
    if name == '' or vim.bo.buftype ~= '' then
        vim.notify('Review: not a file buffer', vim.log.levels.WARN)
        return
    end
    local path = vim.fs.normalize(vim.fn.fnamemodify(name, ':p'))
    local l1, l2 = vim.fn.line('.'), vim.fn.line('.')
    local mode = vim.api.nvim_get_mode().mode
    if mode == 'v' or mode == 'V' or mode == '\22' then
        l1 = vim.fn.line('v')
        if l1 > l2 then l1, l2 = l2, l1 end
        vim.api.nvim_feedkeys(vim.keycode('<Esc>'), 'nx', false)
    end
    local loc = l1 == l2 and tostring(l1) or (l1 .. '-' .. l2)

    vim.ui.input({ prompt = 'Review comment (' .. vim.fn.fnamemodify(path, ':t') .. ':' .. loc .. '): ' },
        function(text)
            if not text or text:match('^%s*$') then return end
            local dir = ensure_dir()
            local f = assert(io.open(dir .. '/' .. FEEDBACK, 'a'))
            f:write(string.format('%s:%s: %s\n', path, loc, text))
            f:close()
            M.refresh(true)
        end)
end

--- Float with the full note(s) / feedback covering the cursor line.
function M.show()
    M.refresh()
    local name = vim.fs.normalize(vim.api.nvim_buf_get_name(0))
    local cur = vim.fn.line('.')
    local lines = {}
    for _, kind in ipairs({ NOTES, FEEDBACK }) do
        for _, e in ipairs(state.parsed[kind]) do
            if e.file == name and e.lnum <= cur and cur <= e.end_lnum then
                if #lines > 0 then table.insert(lines, '') end
                local loc = e.lnum == e.end_lnum and e.lnum or (e.lnum .. '-' .. e.end_lnum)
                table.insert(lines, string.format('%s %s:', kind == NOTES and '◆ agent' or '✎ me', loc))
                vim.list_extend(lines, e.lines)
            end
        end
    end
    if #lines == 0 then
        vim.notify('Review: no note on this line', vim.log.levels.INFO)
        return
    end
    vim.lsp.util.open_floating_preview(lines, 'text', { border = 'rounded', focus_id = 'review_note' })
end

function M.edit(kind)
    vim.cmd.split(vim.fn.fnameescape(ensure_dir() .. '/' .. kind))
end

function M.toggle()
    mode_idx = mode_idx % #modes + 1
    apply_config()
    render_all()
    vim.notify('Review notes: ' .. modes[mode_idx], vim.log.levels.INFO)
end

--- Done reviewing: remove notes + feedback.
function M.done()
    local dir = find_dir()
    if not dir then return end
    if vim.fn.confirm('Delete ' .. dir .. '/{' .. NOTES .. ',' .. FEEDBACK .. '}?', '&Yes\n&No', 2) ~= 1 then
        return
    end
    os.remove(dir .. '/' .. NOTES)
    os.remove(dir .. '/' .. FEEDBACK)
    M.refresh(true)
end

function M.setup()
    apply_config()

    local group = vim.api.nvim_create_augroup('user_review', { clear = true })
    -- switching back from the agent's kitty window fires FocusGained
    vim.api.nvim_create_autocmd('FocusGained', {
        group = group,
        callback = function()
            vim.cmd('silent! checktime')
            M.refresh()
        end,
    })
    vim.api.nvim_create_autocmd({ 'BufEnter', 'DirChanged' }, {
        group = group,
        callback = function() M.refresh() end,
    })
    vim.api.nvim_create_autocmd('BufReadPost', {
        group = group,
        callback = function(ev)
            set_buf(ev.buf)
            render_buf(ev.buf)
        end,
    })
    vim.api.nvim_create_autocmd({ 'CursorMoved', 'BufEnter' }, {
        group = group,
        callback = function()
            render_cursor()
            reveal_above()
        end,
    })

    vim.api.nvim_create_user_command('Review', M.open, { desc = 'Agent review notes -> quickfix' })
    vim.api.nvim_create_user_command('ReviewNotes', function() M.edit(NOTES) end, {})
    vim.api.nvim_create_user_command('ReviewFeedback', function() M.edit(FEEDBACK) end, {})
    vim.api.nvim_create_user_command('ReviewToggle', M.toggle, {})
    vim.api.nvim_create_user_command('ReviewShow', M.show, {})
    vim.api.nvim_create_user_command('ReviewDone', M.done, {})

    vim.keymap.set('n', '<leader>vv', M.open, { desc = 'Re[v]iew: agent notes to quickfix' })
    vim.keymap.set({ 'n', 'x' }, '<leader>vc', M.comment, { desc = 'Re[v]iew: [c]omment on line/selection' })
    vim.keymap.set('n', '<leader>vk', M.show, { desc = 'Re[v]iew: show full note under cursor' })
    vim.keymap.set('n', '<leader>vt', M.toggle, { desc = 'Re[v]iew: [t]oggle notes display' })
    vim.keymap.set('n', '<leader>vf', function() M.edit(FEEDBACK) end, { desc = 'Re[v]iew: edit [f]eedback' })
    vim.keymap.set('n', '<leader>vn', function() M.edit(NOTES) end, { desc = 'Re[v]iew: edit [n]otes' })

    M.refresh(true)
end

return M

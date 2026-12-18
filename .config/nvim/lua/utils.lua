local M = {}

function M.augroup(name)
    vim.api.nvim_create_augroup(name, { clear = true })
end

function M.filter(arr, fn)
    if type(arr) ~= "table" then
        return arr
    end

    local filtered = {}
    for k, v in pairs(arr) do
        if fn(v, k, arr) then
            table.insert(filtered, v)
        end
    end

    return filtered
end

M.autocmd = vim.api.nvim_create_autocmd

M.command = vim.api.nvim_create_user_command

M.buf_command = vim.api.nvim_buf_create_user_command

M.unmap = vim.keymap.del
M.map = vim.keymap.set
M.map_c = function(lhs, rhs, opts)
    vim.keymap.set("n", lhs, function()
        local ok, result = pcall(vim.cmd, rhs)
        if not ok then
            vim.api.nvim_err_writeln(result)
        end
    end, opts)
end

M.table = {}

M.table.contains = function(table, element)
    for _, value in pairs(table) do
        if value == element then
            return true
        end
    end
    return false
end

M.line_number = function()
    return vim.fn.line(".")
end

M.col_number = function()
    local line_number = M.line_number()
    return vim.fn.strchars(vim.fn.getline(line_number))
end

M.set_cursor_pos = function(line_number, col_number)
    vim.fn.setcursorcharpos({ line_number, col_number })
end

M.close_completion_menu = function()
    if vim.fn.pumvisible() ~= 0 then
        M.feed_keys(" <BS>") -- for some reason <C-y> will nuke the rest of the line if you are in completion mode and you haven't selected anything, so doing this instead
    end
end

M.feed_keys = function(keys)
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, true, true), "", false)
end

M.system = function(cmd)
    local resp = vim.system(cmd, { text = true }):wait()
    if resp.code == 0 then
        return resp.stdout:gsub("\n", "")
    else
        return nil
    end
end

M.get_visual_range = function()
    local mode = vim.fn.mode()
    if mode == "v" or mode == "V" or mode == "" then
        local start_pos = vim.fn.getpos("v")[2]
        local end_pos = vim.fn.getcurpos()[2]

        local start_line = math.min(start_pos, end_pos)
        local end_line = math.max(start_pos, end_pos)

        return { start_line, end_line }
    else
        return nil
    end
end

M.get_visual_selection = function()
    local mode = vim.fn.mode()
    if mode == "v" or mode == "V" or mode == "" then
        local start_pos = vim.fn.getpos("v")
        local end_pos = vim.fn.getcurpos()

        return table.concat(vim.fn.getregion(start_pos, end_pos, { type = mode }), "\n")
    else
        return nil
    end
end

M.git_root_path = function()
    return M.system({ "git", "rev-parse", "--show-toplevel" })
end

M.github_remote_url = function()
    local git_repo = M.system({ "git", "remote", "get-url", "origin" }):match("github%.com[:/](.+)%.git")
    if git_repo then
        return "https://github.com/" .. git_repo
    end
    return nil
end

M.git_relative_path = function()
    local git_root_path = M.git_root_path()
    if git_root_path then
        return vim.fn.expand("%:p"):sub(#git_root_path + 2)
    else
        return nil
    end
end

M.git_commit_hash = function()
    local commit_hash = M.system({ "git", "rev-parse", "HEAD" })
    if M.trim(M.system({ "git", "branch", "--remote", "--contains", commit_hash })) == "" then
        commit_hash = "main"
    end
    return commit_hash
end

M.github_pr_number = function()
    local line_number = M.line_number()
    local commit_description = M.system({
        "git",
        "log",
        "-s",
        "-1",
        "-L",
        string.format("%i,%i:%s", line_number, line_number, vim.fn.bufname()),
    })
    if commit_description then
        return commit_description:match("%(#(%d+)%)")
    else
        return nil
    end
end

M.get_github_url = function(opts)
    opts = opts or {}
    local mode = opts.mode or "blob"

    local remote_url = M.github_remote_url()
    local commit_hash = M.git_commit_hash()
    local relative_path = M.git_relative_path()

    if remote_url == nil or commit_hash == nil or relative_path == nil then
        return nil
    end

    local github_url = table.concat({ remote_url, mode, commit_hash, relative_path }, "/")

    local visual_range = M.get_visual_range()
    if visual_range then
        local start_line = visual_range[1]
        local end_line = visual_range[2]
        if start_line == end_line then
            github_url = github_url .. "#L" .. start_line
        else
            github_url = github_url .. "#L" .. start_line .. "-L" .. end_line
        end
    end

    return github_url
end

M.get_github_pr_url = function()
    local remote_url = M.github_remote_url()
    local pr_number = M.github_pr_number()

    if remote_url == nil or pr_number == nil then
        return nil
    end

    return table.concat({ remote_url, "pull", pr_number, "files" }, "/")
end

M.trim = function(s)
    return s:gsub("^%s*(.-)%s*$", "%1")
end

M.kitty_send_text = function(lines)
    if vim.uv.os_uname().sysname == "Linux" then
        M.system({ "niri", "msg", "action", "focus-column-right" })
        dest_window = vim.json.decode(M.system({ "niri", "msg", "--json", "focused-window" }), {})
        if dest_window.app_id == "kitty" then
            M.system({
                "kitten",
                "@",
                "send-text",
                "--match",
                "state:focused",
                "--bracketed-paste",
                "enable",
                M.trim(table.concat(lines, "\n")) .. "\n",
            })
            M.system({
                "kitten",
                "@",
                "send-text",
                "--match",
                "state:focused",
                "\n",
            })
        else
            print("Neighboring window is not a kitty terminal")
        end
        M.system({ "niri", "msg", "action", "focus-window-previous" })
    else
        M.system({
            "kitten",
            "@",
            "send-text",
            "--match",
            "neighbor:right",
            "--bracketed-paste",
            "enable",
            M.trim(table.concat(lines, "\n")) .. "\n",
        })
        M.system({
            "kitten",
            "@",
            "send-text",
            "--match",
            "neighbor:right",
            "\n",
        })
    end
end

M.open_url = function(url)
    if vim.uv.os_uname().sysname == "Linux" then
        M.system({ "xdg-open", url })
    else
        M.system({ "open", url })
    end
end

M.get_lsp_snippets = function()
    local params = vim.lsp.util.make_position_params(0, "utf-8")
    params.context = { triggerKind = vim.lsp.protocol.CompletionTriggerKind.Invoked }

    local responses = vim.lsp.buf_request_sync(0, "textDocument/completion", params, 200)
    if not responses then
        return {}
    end

    local snippets = {}
    for client_id, response in pairs(responses) do
        if response and response.result and not response.err then
            local completion = response.result
            local items = completion.items or completion
            for _, item in ipairs(items) do
                if item.insertTextFormat == vim.lsp.protocol.InsertTextFormat.Snippet then
                    table.insert(
                        snippets,
                        { prefix = item.filterText or item.label, body = item.insertText or item.textEdit.newText }
                    )
                end
            end
        end
    end

    return snippets
end

M.expand_snippet = function()
    local ok, snippets = pcall(require, "snippets." .. vim.bo.filetype)
    if not ok then
        snippets = {}
    end
    table.sort(snippets, function(a, b)
        return #a.prefix > #b.prefix
    end)

    local global_snippets = require("snippets.global")
    table.sort(global_snippets, function(a, b)
        return #a.prefix > #b.prefix
    end)
    vim.list_extend(snippets, global_snippets)

    local lsp_snippets = M.get_lsp_snippets()
    table.sort(lsp_snippets, function(a, b)
        return #a.prefix > #b.prefix
    end)
    vim.list_extend(snippets, lsp_snippets)

    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    local line = vim.api.nvim_get_current_line()
    local line_start = line:sub(1, col)
    local line_end = line:sub(col + 1)

    local snippet = vim.iter(snippets):find(function(x)
        return vim.endswith(line_start, x.prefix)
    end)
    if not snippet then
        vim.notify("No snippets to expand at the current position", vim.log.levels.ERROR)
        return nil
    end

    local snippet_body = snippet.body
        :gsub("%$CURRENT_YEAR", os.date("%Y"))
        :gsub("%$CURRENT_MONTH", os.date("%m"))
        :gsub("%$CURRENT_DATE", os.date("%d"))

    vim.api.nvim_set_current_line(line_start:sub(1, col - #snippet.prefix) .. line_start:sub(col + 1) .. line_end)
    vim.api.nvim_win_set_cursor(0, { row, col - #snippet.prefix })
    vim.snippet.expand(snippet_body)
end

-- Unlikely to show up in text
M.fzf_delimiter = "•"

M.fzf_pick = function(opts)
    vim.validate("opts", opts, "table")
    vim.validate("opts.command", opts.command, "string", true)
    vim.validate("opts.lines", opts.lines, "table", true)
    vim.validate("opts.preview", opts.preview, "string", true)
    vim.validate("opts.name", opts.name, "string")
    vim.validate("opts.on_exit", opts.on_exit, "function")
    vim.validate("opts.multiple", opts.multiple, "boolean", true)
    vim.validate("opts.use_path_scheme", opts.use_path_scheme, "boolean", true)
    vim.validate("opts.history_key", opts.history_key, "string", true)
    vim.validate("opts.extra_fzf_args", opts.extra_fzf_args, "string", true)

    assert((opts.command == nil) ~= (opts.lines == nil), "must pass in exactly one of `opts.command` or `opts.lines`")

    local backdrop_bufnr = vim.api.nvim_create_buf(false, true)
    vim.bo[backdrop_bufnr].buftype = "nofile"
    vim.api.nvim_set_hl(0, "DimBackdrop", { bg = "#000000", default = true })
    local backdrop_winnr = vim.api.nvim_open_win(backdrop_bufnr, false, {
        relative = "editor",
        row = 0,
        col = 0,
        width = vim.o.columns,
        height = vim.o.lines,
        style = "minimal",
        border = "",
        focusable = false,
        zindex = 40,
    })
    vim.wo[backdrop_winnr].winhighlight = "Normal:DimBackdrop"
    vim.wo[backdrop_winnr].winblend = 60

    local prev_winnr = vim.api.nvim_get_current_win()
    local term_bufnr = vim.api.nvim_create_buf(false, true)
    local term_winnr = vim.api.nvim_open_win(term_bufnr, true, {
        -- split = "below",
        -- win = -1,

        relative = "editor",
        row = math.floor(vim.o.lines * 0.10) - 1,
        col = math.floor(vim.o.columns * 0.05),
        height = math.floor(vim.o.lines * 0.80),
        width = math.floor(vim.o.columns * 0.90),
        -- title = opts.name,
        footer = opts.name,
        footer_pos = "center",
    })

    local infile = os.tmpname()
    local outfile = os.tmpname()

    if opts.lines then
        -- "S" to skip fsyncing the file
        vim.fn.writefile(opts.lines, infile, "S")
        opts.command = ("cat %s"):format(infile)
    end

    vim.fn.jobstart(
        table.concat({
            opts.command,
            "|",
            "fzf",
            "--reverse",
            "--preview-window top:75%",
            "--delimiter " .. M.fzf_delimiter,
            opts.preview and ("--preview '%s'"):format(opts.preview) or "",
            opts.multiple and "--multi" or "",
            opts.use_path_scheme and "--scheme path" or "",
            opts.history_key and ("--history '" .. vim.fs.joinpath(
                vim.fn.stdpath("data"),
                ("fzf-lua-%s-history"):format(opts.history_key)
            ) .. "'") or "",
            opts.extra_fzf_args or "",
            ">",
            outfile,
        }, " "),
        {
            term = true,
            on_exit = function()
                vim.api.nvim_win_close(term_winnr, true)
                vim.api.nvim_buf_delete(term_bufnr)
                vim.api.nvim_win_close(backdrop_winnr, true)
                vim.api.nvim_buf_delete(backdrop_bufnr)
                vim.api.nvim_set_current_win(prev_winnr)

                opts.on_exit(vim.fn.readfile(outfile))

                os.remove(outfile)
                os.remove(infile)
            end,
        }
    )
    vim.api.nvim_buf_set_name(term_bufnr, opts.name)
    vim.cmd("startinsert")
end

M.fzf_pick_files = function(opts)
    M.fzf_pick({
        name = opts.name,
        command = opts.command,
        preview = opts.preview or "bat {} --color always --style numbers",
        multiple = true,
        use_path_scheme = true,
        history_key = "files",
        on_exit = function(filenames)
            if #filenames == 1 then
                vim.cmd("edit " .. filenames[1])
            end

            if #filenames > 1 then
                local entries = vim.tbl_map(function(filename)
                    return { filename = filename }
                end, filenames)
                vim.fn.setqflist({}, " ", { items = entries, title = opts.name })
                vim.cmd("copen")
            end
        end,
    })
end

M.fzf_pick_git_files = function()
    M.fzf_pick_files({
        name = "git files",
        command = "git ls-files",
    })
end

M.fzf_pick_git_changed_files = function()
    M.fzf_pick_files({
        name = "git diff",
        command = "git diff --relative --name-only",
        preview = "git diff {} | delta --file-style omit",
    })
end

-- Assumes that you're calling this with $HOME as the CWD
M.fzf_pick_dotfiles = function()
    M.fzf_pick_files({
        name = "dotfiles",
        command = "git -C ~/.dotfiles ls-files",
    })
end

M.fzf_ripgrep = function(opts)
    vim.validate("opts", opts, "table", true)
    opts = opts or {}
    vim.validate("opts.query", opts.query, "string", true)
    vim.validate("opts.live", opts.live, "boolean", true)

    local rg_command_prefix = ("rg --column --color always --smart-case --trim --field-match-separator %s"):format(
        M.fzf_delimiter
    )
    local fzf_name = opts.query and ("ripgrep '%s'"):format(opts.query) or "ripgrep"
    M.fzf_pick({
        name = fzf_name,
        command = opts.query and ("%s '%s'"):format(rg_command_prefix, opts.query) or rg_command_prefix,
        preview = "bat --style=numbers --color=always --highlight-line {2} {1}",
        extra_fzf_args = table.concat({
            "--ansi",
            "--preview-window '+{2}/2'",
            "--with-nth '{1}  {4}'",
            opts.live and "--disabled" or "",
            opts.live and ("--bind 'start:reload:%s {q} || true'"):format(rg_command_prefix) or "",
            opts.live and ("--bind 'change:reload:sleep 0.1; %s {q} || true'"):format(rg_command_prefix) or "",
        }, " "),
        multiple = true,
        history_key = "grep",
        on_exit = function(filenames)
            if #filenames == 1 then
                vim.cmd("cexpr '" .. filenames[1]:gsub(M.fzf_delimiter, ":") .. "'")
            end

            if #filenames > 1 then
                vim.fn.setqflist({}, " ", {
                    lines = vim.tbl_map(function(x)
                        return x:gsub(M.fzf_delimiter, ":")
                    end, filenames),
                    title = fzf_name,
                })
                vim.cmd("copen")
            end
        end,
    })
end

M.fzf_pick_lsp_document_symbols = function()
    vim.lsp.buf.document_symbol({
        on_list = function(what)
            M.fzf_pick({
                name = "document symbols",
                lines = vim.tbl_map(function(item)
                    return table.concat({ item.filename, item.lnum, item.col, item.text }, M.fzf_delimiter)
                end, what.items),
                on_exit = function(items)
                    if #items == 1 then
                        print(items[1])
                        vim.cmd("edit " .. items[1]:gsub(M.fzf_delimiter, ":"))
                    end
                end,
                preview = "bat {1} --color always --style numbers --highlight-line {2}",
                extra_fzf_args = table.concat({
                    "--with-nth 4",
                    "--preview-window '+{2}/2'",
                    "--accept-nth '1..3'",
                }, " "),
            })
        end,
    })
end

M.fzf_pick_help_tag = function()
    local help_files = table.concat(vim.api.nvim_get_runtime_file("doc/*.txt", true), " ")

    M.fzf_pick({
        name = "help tags",
        command = ("rg '\\s\\*([^*\\s]+)\\*' --column --line-number --only-matching --replace '$1' -H --no-heading --field-match-separator %s -- %s"):format(
            M.fzf_delimiter,
            help_files
        ),
        on_exit = function(items)
            if #items == 1 then
                vim.cmd("help " .. items[1])
            end
        end,
        preview = "bat {1} --plain --color always --highlight-line {2} --language vimhelp",
        extra_fzf_args = table.concat({
            "--with-nth 4",
            "--preview-window '+{2}/4'",
            "--accept-nth 4",
        }, " "),
    })
end

M.fzf_pick_buffer = function()
    local buffers = vim.fn.getbufinfo({ buflisted = true })
    table.sort(buffers, function(a, b)
        return a.lastused > b.lastused
    end)

    M.fzf_pick({
        name = "buffers",
        lines = vim.tbl_map(function(buffer)
            return string.format("%d•%s•%d", buffer.bufnr, vim.fn.fnamemodify(buffer.name, ":."), buffer.lnum)
        end, buffers),
        on_exit = function(items)
            if #items == 1 then
                vim.cmd("buffer " .. items[1])
            end
        end,
        preview = "bat {2} --plain --color always --highlight-line {3}",
        extra_fzf_args = table.concat({
            "--with-nth {2}",
            "--preview-window '+{3}/2'",
            "--accept-nth 1",
            "--header-lines 1",
        }, " "),
    })
end

M.fzf_pick_line = function()
    local filename = vim.api.nvim_buf_get_name(0)
    M.fzf_pick({
        name = "lines",
        command = ("cat %s | rg -v '^\\s*$' --line-number --field-match-separator %s"):format(
            filename,
            M.fzf_delimiter
        ),
        on_exit = function(items)
            if #items == 1 then
                vim.cmd(items[1])
            end
        end,
        preview = ("bat %s --plain --color always --highlight-line {1}"):format(filename),
        extra_fzf_args = table.concat({
            "--with-nth {2}",
            "--preview-window '+{1}/2'",
            "--accept-nth 1",
        }, " "),
    })
end

return M

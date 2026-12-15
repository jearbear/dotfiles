local u = require("utils")
local theme = require("theme")

-- nvim-treesitter {{{
local ts = require("nvim-treesitter")

u.autocmd({ "FileType" }, {
    callback = function(args)
        if not vim.treesitter.language.add(args.match) then
            return
        end

        -- enable highlights
        vim.treesitter.start()
        -- enable indentation
        vim.bo.indentexpr = "v:lua.require('nvim-treesitter').indentexpr()"
    end,
    group = u.augroup("TS SETUP"),
})
-- }}}

-- nvim-treesitter-context {{{
local treesitter_context = require("treesitter-context")
treesitter_context.setup({
    enable = true,
    line_numbers = false,
    max_lines = 5,
    multiline_threshold = 1,
    trim_scope = "inner",
    separator = "─",
})

vim.api.nvim_set_hl(0, "TreesitterContext", { bg = theme.colors.mantle })
vim.api.nvim_set_hl(0, "TreesitterContextSeparator", { sp = theme.colors.mantle })
-- vim.cmd([[highlight TreesitterContext guibg=#313244]])
-- vim.cmd([[highlight TreesitterContextBottom guibg=#313244 guisp=#51576d gui=underline]])

u.map("n", "[c", treesitter_context.go_to_context)
-- }}}

-- nvim-ts-autotag {{{
-- this has a slight performance impact on macro execution
require("nvim-ts-autotag").setup({
    opts = {
        -- This is making the `>` character not work with dot repeats
        enable_close = false,
        enable_rename = true,
        enable_close_on_slash = true,
    },
})
-- }}}

-- gitsigns.nvim {{{
local gitsigns = require("gitsigns")
gitsigns.setup({
    on_attach = function(bufnr)
        u.map("n", "<Leader>gp", gitsigns.preview_hunk, { buffer = bufnr })
        u.map("n", "<Leader>gb", gitsigns.blame_line, { buffer = bufnr })
        u.map("n", "<Leader>gu", gitsigns.reset_hunk, { buffer = bufnr })
        u.map("n", "<C-S-j>", function()
            gitsigns.nav_hunk("next", { wrap = false })
        end, { buffer = bufnr })
        u.map("n", "<C-S-k>", function()
            gitsigns.nav_hunk("prev", { wrap = false })
        end, { buffer = bufnr })
    end,
    signs = {
        add = { text = "│" },
        change = { text = "│" },
        delete = { text = "_" },
        topdelete = { text = "_" },
        changedelete = { text = "│" },
        untracked = { text = "┆" },
    },
    worktrees = {
        {
            toplevel = vim.env.HOME,
            gitdir = vim.env.HOME .. "/.dotfiles",
        },
    },
})

u.map("o", "ah", ":<C-U>Gitsigns select_hunk<CR>")
u.map("x", "ah", ":<C-U>Gitsigns select_hunk<CR>")
u.map("o", "ih", ":<C-U>Gitsigns select_hunk<CR>")
u.map("x", "ih", ":<C-U>Gitsigns select_hunk<CR>")
-- }}}

-- nvim-bqf {{{
require("bqf").setup({
    auto_resize_height = true,
    func_map = {
        ptogglemode = "Z",
        stogglebuf = "`",
        filter = "K",
        filterr = "R",
    },
    preview = {
        auto_preview = true,
        win_height = 20,
        win_vheight = 20,
        winblend = 0,
        delay_syntax = 100,
        border = "single",
    },
})
-- }}}

-- mini.ai {{{
local gen_spec = require("mini.ai").gen_spec
local gen_ai_spec = require("mini.extra").gen_ai_spec
require("mini.ai").setup({
    silent = true,
    -- the defaults conflict with my line text object
    mappings = {
        around_last = "",
        inside_last = "",
    },
    custom_textobjects = {
        t = gen_spec.treesitter({ a = "@tag.outer", i = "@tag.inner" }),
        F = gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
        c = gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
        l = gen_ai_spec.line(),
        g = gen_ai_spec.buffer(),
        i = gen_ai_spec.indent(),
        n = gen_ai_spec.number(),
    },
})
-- }}}

-- mini.bufremove {{{
require("mini.bufremove").setup({})

-- u.map("n", "Q", MiniBufremove.wipeout)
-- }}}

-- mini.align {{{
require("mini.align").setup({})
-- }}}

-- mini.pairs {{{
-- require("mini.pairs").setup({
--     mappings = {
--         ["("] = { action = "open", pair = "()", neigh_pattern = "[^\\]." },
--         ["["] = { action = "open", pair = "[]", neigh_pattern = "[^\\]." },
--         ["{"] = { action = "open", pair = "{}", neigh_pattern = "[^\\]." },
--
--         [")"] = { action = "close", pair = "()", neigh_pattern = "[^\\]." },
--         ["]"] = { action = "close", pair = "[]", neigh_pattern = "[^\\]." },
--         ["}"] = { action = "close", pair = "{}", neigh_pattern = "[^\\]." },
--         [">"] = { action = "close", pair = "<>", neigh_pattern = "[^\\]." },
--
--         ['"'] = { action = "open", pair = '""', neigh_pattern = "[^\\].", register = { cr = false } },
--         ["'"] = { action = "open", pair = "''", neigh_pattern = "[^\\].", register = { cr = false } },
--         ["`"] = { action = "open", pair = "``", neigh_pattern = "[^\\].", register = { cr = false } },
--     },
-- })
-- u.map("i", "<C-h>", "v:lua.MiniPairs.bs()", { expr = true, replace_keycodes = false })
-- }}}

-- mini.completion {{{
-- require("mini.completion").setup({
--     enabled = false,
--     delay = { completion = 50, info = 50, signature = 50 },
--     window = {
--         info = { height = 25, width = 80, border = "single" },
--         signature = { height = 25, width = 80, border = "single" },
--     },
--     fallback_action = "<C-x><C-p>",
--     mappings = {
--         force_twostep = "<C-Space>",
--         force_fallback = "<C-p>",
--         scroll_down = "",
--         scroll_up = "",
--     },
--     set_vim_settings = true,
-- })
-- }}}

-- mini.icons {{{
require("mini.icons").setup({
    style = "ascii",
})
-- }}}

-- mini.surround {{{
require("mini.surround").setup({
    mappings = {
        add = "ma",
        delete = "md",
        find = "",
        find_left = "",
        highlight = "mh",
        replace = "mc",
    },
    n_lines = 20,
    search_method = "cover_or_next",
})

u.map("n", "mm", "mail", { remap = true })
u.map("n", "M", "ma$", { remap = true })
-- }}}

-- yanky.nvim {{{
local yanky = require("yanky")
yanky.setup({
    ring = {
        storage = "memory",
    },
    highlight = {
        timer = 100,
    },
})

u.map({ "n", "x" }, "y", "<Plug>(YankyYank)")

u.map({ "n", "x" }, "p", "<Plug>(YankyPutAfter)")
u.map({ "n", "x" }, "P", "<Plug>(YankyPutBefore)")
u.map({ "n" }, "=p", "<Plug>(YankyPutIndentAfterLinewise)")
u.map({ "n" }, "=P", "<Plug>(YankyPutIndentBeforeLinewise)")

u.map("n", "<C-p>", "<Plug>(YankyCycleForward)")
u.map("n", "<C-n>", "<Plug>(YankyCycleBackward)")
-- }}}

-- substitute.nvim {{{
local substitute = require("substitute")
substitute.setup({
    on_substitute = require("yanky.integration").substitute(),
    highlight_substituted_text = {
        timer = 100,
    },
})

u.map("n", "s", function()
    substitute.operator()
end)
u.map("n", "ss", function()
    substitute.line({ modifiers = { "reindent" } })
end)
u.map("x", "s", function()
    substitute.visual()
end)
u.map("n", "S", substitute.eol)
-- }}}

-- treesj {{{
local treesj = require("treesj")
treesj.setup({
    use_default_keymaps = false,
})
u.map("n", "gJ", treesj.join)
u.map("n", "gS", treesj.split)
-- }}}

-- nvim-lint {{{
require("lint").linters_by_ft = {
    sh = { "shellcheck" },
    bash = { "shellcheck" },
    -- python = { "ruff" },
    elixir = { "credo" },
    typescriptreact = { "eslint_d" },
    typescript = { "eslint_d" },
}

u.autocmd({ "BufRead", "BufWritePost" }, {
    callback = function()
        require("lint").try_lint()
    end,
    group = u.augroup("LINT"),
})
-- }}}

-- conform.nvim {{{
local conform = require("conform")

require("conform.formatters.stylua").args =
    { "--search-parent-directories", "--indent-type", "Spaces", "--stdin-filepath", "$FILENAME", "-" }

conform.setup({
    formatters_by_ft = {
        bash = { "shfmt" },
        c = { "clang-format" },
        css = { "prettierd" },
        elixir = {},
        fish = { "fish_indent" },
        html = { "biome" },
        javascript = { "biome" },
        javascriptreact = { "biome" },
        json = { "biome" },
        just = { "just" },
        kdl = { "kdlfmt" },
        lua = { "stylua" },
        sh = { "shfmt" },
        sql = { "pg_format" },
        starlark = { "ruff_fix", "ruff_format" },
        terraform = { "terraform_fmt" },
        toml = { "taplo" },
        typescript = { "biome" },
        typescriptreact = { "biome" },
        yaml = { "prettierd" },
        nix = { "alejandra" },
    },
    format_after_save = {
        -- use `{}` to format using the lsp
        lsp_format = "fallback",
    },
})
-- }}}

-- oil.nvim {{{
require("oil").setup({
    columns = {},
    keymaps = {
        ["q"] = "actions.close",
        ["<C-v>"] = "actions.select_vsplit",
        ["<C-s>"] = "actions.select_split",
        ["<C-h>"] = false,
    },
    skip_confirm_for_simple_edits = true,
    cleanup_delay_ms = 0,
    lsp_file_methods = {
        enabled = true,
        timeout_ms = 3000,
        autosave_changes = true,
    },
    columns = { { "mtime", highlight = "LineNr" } },
})

u.map_c("-", "Oil")
-- }}}

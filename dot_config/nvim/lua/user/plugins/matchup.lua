return {
    'andymass/vim-matchup',
    disable = false,
    event = "VeryLazy",
    init = function()
        -- Register before VeryLazy so this also covers opening ReturnCode.h at startup.
        -- Its large generated switch statements make automatic Tree-sitter matching stall.
        -- Keep the workaround buffer-local and filename-specific; other generated files are fine.
        vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufNewFile' }, {
            group = vim.api.nvim_create_augroup('user_matchup', { clear = true }),
            pattern = 'ReturnCode.h',
            callback = function(args)
                -- Tree-sitter delimiter matching stalls on this header's large switch statements.
                vim.b[args.buf].matchup_matchparen_enabled = 0
            end,
        })
    end,
    config = function()
        -- may set any options here
        vim.g.matchup_matchparen_offscreen = { method = "popup" }
        vim.g.matchup_delim_stopline = 1000

        -- trying to improve performance
        vim.g.matchup_matchparen_deferred = 1

        -- let g:matchup_matchparen_timeout = 300
        -- let g:matchup_matchparen_insert_timeout = 60
    end
}

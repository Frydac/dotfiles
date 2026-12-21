-- uses a character as colorcolumn iso 
-- vim.opt.colorcolumn = '+1' -- to enable
-- vim.opt.textwidth = 120
return {
    "lukas-reineke/virt-column.nvim",
    -- enabled = false,
    config = function()
        require("virt-column").setup({ highlight = "VirtColumn" })

        local function set_column_highlight()
            local highlight = vim.o.background == "light"
                and { fg = "#d6d6d6" }
                or { link = "NonText" }
            vim.api.nvim_set_hl(0, "VirtColumn", highlight)
        end

        vim.api.nvim_create_autocmd("ColorScheme", {
            group = vim.api.nvim_create_augroup("UserVirtColumnHighlight", { clear = true }),
            callback = set_column_highlight,
        })
        set_column_highlight()
    end,
}

local nightfox = {
    "EdenEast/nightfox.nvim",
    -- tag = 'v1.0.0',
    config = function()
        -- if IsNotAvailable("nightfox") then return end
        -- vim.g.lightline.colorscheme = 'nightfox'
        -- local color_lsp_cxx_magenta = "#AD7FA8"

        -- local colors = require("nightfox.colors").load()
        local palette = require("nightfox.palette").load('nightfox')
        local Color = require("nightfox.lib.color")
        local comment_brighter = Color.new(palette.comment):brighten(5):to_css()
        local nightfox = require('nightfox')
        -- local my_blue = Color.new(palette.blue):brighten(5):to_css()
        -- vim.cmd('autocmd cmds ColorScheme * highlight IndentBlanklineContextChar guifg='..util.brighten(colors.fg_gutter, 0.15))
        -- vim.cmd('autocmd cmds ColorScheme * highlight IndentBlanklineContextChar guifg='..palette.comment)
        -- nightfox.clean()
        nightfox.setup({
            options = {
                -- Compiled file's destination location
                compile_path = vim.fn.stdpath("cache") .. "/nightfox",
                compile_file_suffix = "_compiled", -- Compiled file suffix
                transparent = false,               -- Disable setting background
                terminal_colors = true,            -- Set terminal colors (vim.g.terminal_color_*) used in `:terminal`
                dim_inactive = false,              -- Non focused panes set to alternative background
                styles = {                         -- Style to be applied to different syntax groups
                    comments = "italic",           -- Value is any valid attr-list value `:help attr-list`
                    conditionals = "NONE",
                    constants = "NONE",
                    functions = "NONE",
                    keywords = "NONE",
                    numbers = "NONE",
                    operators = "NONE",
                    strings = "NONE",
                    types = "NONE",
                    variables = "NONE",
                },
                inverse = { -- Inverse highlight for different types
                    match_paren = false,
                    visual = false,
                    search = false,
                },
                modules = { -- List of various plugins and additional options
                    -- ...
                },
            },
            groups = {
                nightfox = {
                    Comment = { fg = comment_brighter },
                    IndentBlanklineContextChar = { fg = palette.bg3 },
                    IblIndent = { fg = palette.bg2 },
                    IndentBlanklineChar = { fg = palette.bg2 },
                    IblScope = { fg = palette.bg3 },
                    CursorLine = { bg = palette.bg2 },
                    LspSignatureActiveParameter = { fg = palette.cyan, bg = palette.bg2 },
                    VertSplit = { fg = palette.blue.dim },
                    NormalFloat = { bg = palette.bg2 },
                    FloatBorder = { bg = palette.bg2 },
                    MasonNormal = { bg = palette.bg0 },
                    LazyNormal = { bg = palette.bg0 },
                    WinSeparator = { fg = palette.bg0, bg = palette.bg0 },


                    -- Treesitter
                    ["@symbol"] = { fg = palette.cyan.dim },
                }
            }
        })

        -- `:help attr-list`
        -- bold
        -- underline
        -- underlineline	double underline
        -- undercurl	curly underline
        -- underdot	dotted underline
        -- underdash	dashed underline
        -- strikethrough
        -- reverse
        -- inverse		same as reverse
        -- italic
        -- standout
        -- nocombine	override attributes instead of combining them
        -- NONE		no attributes used (used to reset it)

        -- nightfox.setup({
        --     options = {
        --         styles = {
        --             comments = "italic"
        --             -- keywords = "bold",
        --             -- functions = "bold,italic"
        --         },
        --     }


        --     fox = 'nightfox',
        --     hlgroups = {
        --         Comment = {fg = comment_brighter},
        --         Todo = { bg = colors.blue_dm, fg = colors.bg },
        --         TSWarning = { bg = colors.blue_dm, fg = colors.bg },
        --
        --         -- TSNamespace = {fg = colors.blue},
        --         LspCxxHlSymNamespace = {fg = colors.blue_dm},
        --         LspCxxHlSymFunction = {fg = colors.blue_br},
        --         LspCxxHlSymClass = {fg = colors.green_dm},
        --         LspCxxHlSymTypeAlias = {fg = colors.green},
        --         LspCxxHlSymParameter = {fg = colors.fg, style = "italic"},
        --         LspCxxHlSymVariable = {fg = colors.fg, style = "none"},
        --     --     Type = {fg = colors.green},
        --         TSParameter = {fg = colors.fg},
        --         -- TSVariable = {fg = colors.fg_alt},
        --     --     -- TSNumber = {fg = color_lsp_cxx_magenta},
        --     --     TSNumber = {fg = colors.blue_br},
        --     --     String = {fg = colors.green_dm},
        --     --     Boolean = {fg = colors.yellow},
        --     --     Conditional = {fg = colors.orange},
        --     --     Repeat = {fg = colors.orange},
        --     --     -- VertSplit = {fg = colors.bg_},
        --     --
        --     --     -- Function = {fg = colors.blue, style = "bold"},
        --     --     Function = {fg = colors.blud},
        --     --     LspCxxHlSymMethod = {fg = colors.blue_dm, style = "bold"},
        --     --     -- Function = {fg = colors.blue},
        --     --     -- Type = {fg = colors.yellow_dm},
        --     --     -- LspCxxHlGroupMemberVariable = {fg = colors.fg, style = "bold"},
        --     --     LspCxxHlGroupMemberVariable = {
        --     --         fg = colors.white_dm,
        --     --         style = "bold"
        --     --     },
        --     --     TSProperty = {fg = colors.white_dm, style = "bold"},
        --     --     -- LspCxxHlNa
        --     helpCommand = {fg = colors.magenta, style = "bold"},
        --     helpExample = {fg = colors.blue },
        --     TSKeywordFunction = {fg = colors.red},
        --     LineNr = {fg = require("nightfox.util").brighten(colors.fg_gutter, 0.24)},
        --     CursorLineNr = {fg = colors.fg},
        --     -- LineNrBelow = {fg = colors.blue},
        --     -- LineNrAfter = {fg = colors.red},
        --     -- TSVariable = {fg = colors.fg},
        --
        --     -- hi default link HlSearchNear IncSearch
        --     -- hi default link HlSearchLens WildMenu  -> other
        --     -- hi default link HlSearchLensNear IncSearch -> after current
        --     -- hi default link HlSearchFloat IncSearch
        --     -- HlSearchNear = { fg = colors.fg, bg = colors.bg },
        --     HlSearchLensNear = { fg = colors.white, bg = colors.bg, style = "bold" },
        --     HlSearchLens = { fg = colors.fg_alt, bg = colors.bg_alt },
        --     -- HlSearchFloat = { fg = colors.fg, bg = colors.bg },
        --     -- IndentBlanklineContextStart = { style = "NONE" },
        --     -- VirtColumn = { fg =  }
        --     BqfPreviewBorder = { fg = colors.cyan_br },
        --
        --
        --     WinBar = { bg = colors.bg_alt, style = "bold" },
        --
        --     -- UfoFoldedFg
        --     -- UfoFoldedBg = { bg = bg_darker },
        --     -- UfoFoldedBg = { bg = colors.black },
        --     UfoFoldedEllipsis = { fg = colors.cyan }

        -- hi link helpCommand Keyword
        -- hi link helpExample Function
        --     }
        -- })
        -- nightfox.load()

        -- require('nightfox').load('nordfox')
        -- require('nightfox').load('nightfox')
        -- vim.cmd [[colorscheme palenightfall]]
    end
}

local palenightfall = {
    'JoosepAlviste/palenightfall.nvim',
    config = function()
        require('palenightfall').setup()
    end
}

local rosepine = {
    'rose-pine/neovim',
    name = 'rose-pine'
}
local tokyonight_day = {
    "folke/tokyonight.nvim",
    priority = 1000,
    config = function()
        -- vim.o.background = "light"
        -- vim.cmd("colorscheme tokyonight-day")

        -- vim.api.nvim_set_hl(0, "CursorLine", { bg = "#D8DEE9" })
        -- vim.api.nvim_set_hl(0, "CursorLineNr", { fg = "#2E3440", bg = "#D8DEE9", bold = true })
        -- vim.api.nvim_set_hl(0, "Cursor", { fg = "#2E3440", bg = "#81A1C1" })
        -- vim.api.nvim_set_hl(0, "Normal", { fg = "#2E3440" })
        vim.cmd [[colorscheme tokyonight-day]]
    end,
}

local vscode = {
    'Mofiqul/vscode.nvim',
    config = function()
        vim.o.background = 'light'
        vim.cmd [[colorscheme vscode]]
    end
}

local catppuccin = {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    config = function()
        vim.o.background = 'light'
        vim.cmd [[colorscheme catppuccin]]
    end
}


local cyberdream = {
    "scottmckendry/cyberdream.nvim",
    lazy = false,
    priority = 1000,
    config = function()
        require("cyberdream").setup({
            -- Set light or dark variant
            variant = "light", -- use "light" for the light variant. Also accepts "auto" to set dark or light colors based on the current value of `vim.o.background`
            highlights = {
                CursorLine = { bg = "#dddddd" },
                Visual = { bg = "#c0c0c0" },
            },
        })


    end
}

local function setup_colorscheme_switching()
    local function use_nightfox()
        vim.o.background = 'dark'
        vim.cmd [[colorscheme nightfox]]
    end

    local function use_cyberdream()
        vim.o.background = 'light'
        vim.cmd [[colorscheme cyberdream]]
    end

    local function toggle_colorscheme()
        if vim.g.colors_name == "nightfox" then
            use_cyberdream()
        else
            use_nightfox()
        end
    end

    vim.api.nvim_create_user_command("Light", use_cyberdream, {
        desc = "Switch to cyberdream light colorscheme",
        force = true,
    })
    vim.api.nvim_create_user_command("Dark", use_nightfox, {
        desc = "Switch to nightfox dark colorscheme",
        force = true,
    })
    vim.api.nvim_create_user_command("ToggleColorScheme", toggle_colorscheme, {
        desc = "Toggle between nightfox dark and cyberdream light colorschemes",
        force = true,
    })

    -- Load the initial colorscheme after lazy.nvim finishes startup,
    -- using Neovim's terminal background detection.
    vim.api.nvim_create_autocmd("User", {
        pattern = "LazyDone",
        once = true,
        nested = true, -- Allow ColorScheme handlers to run during startup.
        callback = function()
            if vim.o.background == "light" then
                use_cyberdream()
            else
                use_nightfox()
            end
        end,
    })
end

setup_colorscheme_switching()

return {
    nightfox,
    -- rosepine,
    -- palenightfall
    -- tokyonight_day
    -- catppuccin
    cyberdream
    -- vscode
}

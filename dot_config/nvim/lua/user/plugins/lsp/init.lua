local myhostname = "wuuut"

local function setup_mason_tool_installer()
    local server_tools = {
        "bash-language-server",
        "json-lsp",
        "lua-language-server",
        "yaml-language-server",
        "shellcheck",
        "shfmt",
    }

    require("mason-tool-installer").setup({
        ensure_installed = IS_SERVER and server_tools or {
            "bash-language-server",
            "lua-language-server",
            "typescript-language-server",
            "vim-language-server",
            "jdtls",
            "stylua",
            "shellcheck",
            "shfmt",
            "vint",
            "solargraph",
            "clangd",
            "json-lsp",
            -- "marksman",
        },
        auto_update = false,
        run_on_start = true,
        start_delay = 3000,
    })
end

local function patch_lsp_dynamic_registration()
    local handlers = vim.lsp.handlers
    if not handlers or handlers._java_language_server_register_patch then
        return
    end

    local original = handlers["client/registerCapability"]
    handlers["client/registerCapability"] = function(err, result, ctx, config)
        if result and result.registrations then
            for _, registration in ipairs(result.registrations) do
                if registration.registerOptions == vim.NIL then
                    registration.registerOptions = {}
                end
            end
        end

        local ok, response = pcall(original, err, result, ctx, config)
        if ok then
            return response
        end

        if tostring(response):find("ipairs", 1, true) then
            vim.schedule(function()
                vim.notify(
                    "Ignored invalid dynamic LSP registration from java_language_server",
                    vim.log.levels.DEBUG
                )
            end)
            return nil
        end

        error(response)
    end

    handlers._java_language_server_register_patch = true
end

local function make_capabilities()
    local capabilities = vim.lsp.protocol.make_client_capabilities()

    if IsAvailable("cmp_nvim_lsp") then
        capabilities = vim.tbl_extend(
            "force",
            capabilities,
            require("cmp_nvim_lsp").default_capabilities(capabilities)
        )
    end

    if IsAvailable("blink.cmp", false) then
        capabilities = require("blink.cmp").get_lsp_capabilities(capabilities)
    end

    return capabilities
end

local function configure_server(name, config)
    vim.lsp.config(name, config)
end

local function enable_servers(server_names)
    for _, server_name in ipairs(server_names) do
        vim.lsp.enable(server_name)
    end
end

local function configure_servers()
    configure_server("solargraph", {
        cmd = { vim.fn.stdpath("data") .. "/mason/bin/solargraph", "stdio" },
        root_markers = { ".solargraph.yml" },
    })

    configure_server("clangd", {
        cmd = {
            "clangd",
            "--background-index",
            "--clang-tidy",
        },
        on_init = function(client, _)
            client.server_capabilities.semanticTokensProvider = nil
        end,
    })

    configure_server("java_language_server", {
        cmd = { "/home/emile/.local/share/java-language-server-patched/lang_server_linux_system.sh" },
        root_dir = function(bufnr, on_dir)
            if require("user.plugins.lsp.jdtls").project_root(bufnr) then
                return
            end
            local root = vim.fs.root(bufnr, {
                "gradlew", "settings.gradle", "settings.gradle.kts",
                "build.gradle", "build.gradle.kts", "pom.xml", ".git",
            })
            if root then
                on_dir(root)
            end
        end,
        root_markers = {
            "gradlew",
            "settings.gradle",
            "settings.gradle.kts",
            "build.gradle",
            "build.gradle.kts",
            "pom.xml",
            ".git",
        },
    })

    configure_server("lua_ls", {
        settings = {
            Lua = {
                completion = { callSnippet = "Replace" },
            },
        },
    })

    configure_server("ts_ls", {
        cmd = {
            vim.fn.stdpath("data") .. "/mason/bin/typescript-language-server",
            "--stdio",
        },
        filetypes = {
            "javascript",
            "javascriptreact",
            "typescript",
            "typescriptreact",
        },
        root_markers = {
            "tsconfig.json",
            "jsconfig.json",
            "package.json",
            ".git",
        },
    })

    configure_server("jsonls", {
        cmd = { "vscode-json-language-server", "--stdio" },
        filetypes = { "json" },
        settings = {
            json = {
                validate = { enable = true },
                schemas = {},
            },
        },
    })

    configure_server("yamlls", {
        settings = {
            redhat = { telemetry = { enabled = false } },
            yaml = {
                -- Home Assistant's custom tags
                customTags = {
                    "!secret scalar",
                    "!env_var scalar",
                    "!input scalar",
                    "!include scalar",
                    "!include_dir_list scalar",
                    "!include_dir_merge_list scalar",
                    "!include_dir_named scalar",
                    "!include_dir_merge_named scalar",
                },
            },
        },
    })

    configure_server("cmake", {
        cmd = { "cmake-language-server" },
        filetypes = { "cmake" },
        root_markers = {
            "CMakeLists.txt",
            ".git",
            "build",
        },
        init_options = {
            buildDirectory = "build",
        },
    })
end

local function setup_lsp()
    local capabilities = make_capabilities()

    patch_lsp_dynamic_registration()
    require("user.plugins.lsp.on_attach").setup()

    vim.lsp.config("*", {
        capabilities = capabilities,
    })

    require("mason-lspconfig").setup({
        -- Keep custom-managed servers on the explicit vim.lsp.enable path.
        -- false = don't auto-enable any installed mason server (default is
        -- true = enable ALL installed). marksman was the only thing relying
        -- on auto-enable, and it's disabled here because it crash-loops on the
        -- Wine `z: -> /` symlink when scanning $HOME (see ~/.ignore).
        automatic_enable = false,
    })

    configure_servers()
    if IS_SERVER then
        enable_servers({ "bashls", "jsonls", "lua_ls", "yamlls" })
        return
    end

    require("user.plugins.lsp.jdtls").setup(capabilities)
    enable_servers({
        "solargraph",
        "clangd",
        "ts_ls",
        "lua_ls",
        "java_language_server",
        "jsonls",
        "cmake",
    })

    if vim.fn.hostname() == myhostname then
        require("user.plugins.lsp.ccls").setup()
    end
end

local lsp_config = {
    "neovim/nvim-lspconfig",
    dependencies = {
        "williamboman/mason.nvim",
        "mfussenegger/nvim-jdtls",
        "williamboman/mason-lspconfig.nvim",
        "WhoIsSethDaniel/mason-tool-installer.nvim",
        {
            "j-hui/fidget.nvim",
            tag = "v1.0.0",
            opts = {},
        },
        { "m-pilia/vim-ccls" },
        {
            "glepnir/lspsaga.nvim",
            enabled = false,
            branch = "main",
            config = function()
                require("lspsaga").setup({})
            end,
        },
        require("user.plugins.lsp.lazydev"),
        { "lvimuser/lsp-inlayhints.nvim" },
        {
            "SmiteshP/nvim-navbuddy",
            dependencies = {
                "SmiteshP/nvim-navic",
                "MunifTanjim/nui.nvim",
            },
            opts = {
                window = { size = "90%" },
                lsp = { auto_attach = true },
            },
        },
        {
            "smjonas/inc-rename.nvim",
            config = function()
                require("inc_rename").setup({})
            end,
        },
    },
    config = function()
        require("mason").setup()
        setup_mason_tool_installer()
        setup_lsp()
    end,
}

return {
    lsp_config,
}

return {
    "NickvanDyke/opencode.nvim",
    dependencies = {
        {
            -- `snacks.nvim` integration is recommended, but optional
            ---@module "snacks" <- Loads `snacks.nvim` types for configuration intellisense
            "folke/snacks.nvim",
            optional = true,
            opts = {
                input = {}, -- Enhances `ask()`
                picker = { -- Enhances `select()`
                    actions = {
                        opencode_send = function(...) return require("opencode").snacks_picker_send(...) end,
                    },
                    win = {
                        input = {
                            keys = {
                                ["<a-a>"] = { "opencode_send", mode = { "n", "i" } },
                            },
                        },
                    },
                },
            },
        },
    },
    config = function()
        ---@type opencode.Opts
        vim.g.opencode_opts = {
            -- Your configuration, if any — see `lua/opencode/config.lua`, or "goto definition" on the type or field.
            -- The `provider` option has been removed for maintenance reasons. 
            -- Please use the simpler `server` option instead, and/or manage your `opencode` how you do other programs. See `README.
            -- md#server` for details. Sorry for the inconvenience!
            -- Press ENTER or type command to continue
        }

        -- Required for `opts.events.reload`.
        vim.o.autoread = true

        -- Recommended/example keymaps.
        vim.keymap.set({ "n", "x" },
            "<C-a>",
            function()
                require("opencode").ask("@this: ", { submit = true })
            end,
            { desc = "Ask opencode…" })
        vim.keymap.set({ "n", "x" },
            "<C-x>",
            function()
                require("opencode").select()
            end,
            { desc = "Execute opencode action…" })
        vim.keymap.set({ "n", "t" },
            "<C-.>",
            function()
                require("opencode").toggle()
                vim.cmd("mode")
            end,
            { desc = "Toggle opencode" })

        vim.keymap.set({ "n", "x" },
            "go",
            function()
                return require("opencode").operator("@this ")
            end,
            { desc = "Add range to opencode", expr = true })
        vim.keymap.set("n",
            "goo",
            function()
                return require("opencode").operator("@this ") .. "_"
            end,
            { desc = "Add line to opencode", expr = true })

        -- You may want these if you stick with the opinionated "<C-a>" and "<C-x>" above — otherwise consider "<leader>o…".
        vim.keymap.set("n",
            "+",
            "<C-a>",
            { desc = "Increment under cursor", noremap = true })
        vim.keymap.set("n",
            "-",
            "<C-x>",
        { desc = "Decrement under cursor", noremap = true })
    end,
}

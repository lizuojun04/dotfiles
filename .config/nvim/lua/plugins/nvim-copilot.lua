return {
    "zbirenbaum/copilot.lua",
    cmd = "Copilot",
    event = "InsertEnter",
    config = function()
        require("copilot").setup({
            copilot_node_command = vim.fn.expand("$HOME") .. "/.nvm/versions/node/v24.13.0/bin/node",
            suggestion = {
                auto_trigger = true,
                debounce = 100,
                keymap = {
                    accept = "<M-L>",
                    accept_word = "<M-F>",
                    accept_line = "<M-J>",
                    next = "<C-]>",
                    prev = "<C-[>",
                    dismiss = "<M-K>",
                }
            },
            server_opts_overrides = {
                proxy = "http://127.0.0.1:7890",
            }
        })
    end,
}

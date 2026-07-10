-- local M = {
-- 	"nvim-treesitter/nvim-treesitter",
-- 	build = ":TSUpdate",
-- }
--
-- function M.config()
--     require('nvim-treesitter.configs').setup({
--         ensure_installed = {
--             "cpp",
--             "python",
--             "verilog",
--             "lua",
--             "asm",
--             "markdown",
--             "markdown_inline",
--             "latex",
--             "html",
--             "css",
--             "scss",
--             "javascript",
--             "typescript",
--             "tsx",
--             "json",
--             "rust"
--         },
--         sync_install = false,
--         auto_install = true,
--         highlight = {
--             enable = true,
--             additional_vim_regex_highlighting = { 'markdown' },
--         }
--     })
-- end

-- return M

return {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    version = "v0.10.0",
    event = { "BufReadPost", "BufNewFile" },
    config = function()
        local configs = require("nvim-treesitter.configs")

        configs.setup({
            ensure_installed = {
                "cpp",
                "python",
                "verilog",
                "lua",
                "asm",
                "markdown",
                "markdown_inline",
                "latex",
                "html",
                "css",
                "scss",
                "javascript",
                "typescript",
                "tsx",
                "json",
                "rust",
                "bash",
                "yaml"
            },

            highlight = {
                enable = true,
                -- 0.11.x 下建议设为 false，除非你发现某些语言渲染不正常
                    additional_vim_regex_highlighting = { 'markdown' },
            },
        })
    end,
}

-- return {
--     "nvim-treesitter/nvim-treesitter",
--     build = ":TSUpdate",
--     opts = {
--         ensure_installed = {
--             "python",
--             "verilog",
--             "lua",
--             "asm",
--             "markdown",
--             "markdown_inline",
--             "latex",
--             "html",
--             "css",
--             "scss",
--             "javascript",
--             "typescript",
--             "tsx",
--             "json",
--             "rust"
--         },
--         highlight = {
--             enable = true,
--             additional_vim_regex_highlighting = { 'markdown' },
--         },
--         auto_install = true,
--     },
--     config = function(_, opts)
--         require("nvim-treesitter.configs").setup(opts)
--     end
-- }

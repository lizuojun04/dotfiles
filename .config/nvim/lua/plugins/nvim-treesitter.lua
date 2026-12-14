return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    -- 已验证 Neovim 0.13.0 和 tree-sitter CLI 0.27.2，升级时同步检查解析器。
    commit = "194492ac65136f5ad94e1815624cc8c2c59851c1",
    lazy = false,
    build = ":TSUpdate",
    config = function()
        require("nvim-treesitter").install({
            "asm", "bash", "cpp", "css", "html", "javascript", "json", "latex", "lua",
            "markdown", "markdown_inline", "python", "rust", "scss", "systemverilog",
            "tsx", "typescript", "yaml",
        })

        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("TreesitterHighlight", { clear = true }),
            callback = function(ev)
                local lang = vim.treesitter.language.get_lang(ev.match)
                if lang and not vim.treesitter.highlighter.active[ev.buf] and vim.treesitter.language.add(lang) then
                    vim.treesitter.start(ev.buf, lang)
                end
            end,
        })
    end,
}

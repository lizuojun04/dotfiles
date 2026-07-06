return {
    -- "iamcco/markdown-preview.nvim",
    "git@github.com:iamcco/markdown-preview.nvim.git",
    cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
    build = "cd app && npm install",
    init = function()
        vim.g.mkdp_filetypes = { "markdown" }
    end,
    ft = { "markdown" },
    config = function()
        vim.g.mkdp_markdown_css = vim.fn.expand('~') .. '/.config/nvim/styles/github-markdown-css.css'
    end
}

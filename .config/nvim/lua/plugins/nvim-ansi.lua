return {
    '0xferrous/ansi.nvim',
    init = function()
        vim.filetype.add({
            extension = {
                log = "log",
                ansi = "ansi",
            },
        })
    end,
    config = function()
        require('ansi').setup({
            auto_enable = true,        -- Auto-enable for configured filetypes
            auto_enable_stdin = true,  -- Auto-enable for piped stdin content
            filetypes = { 'log', 'ansi' },
            -- 'classic' - Traditional ANSI colors (muted, original)
            -- 'modern' - Modern terminal colors (vibrant, like Windows Terminal)
            -- 'catppuccin' - Soft pastel colors
            -- 'dracula' - Dracula theme colors
            -- 'onedark' - One Dark theme colors
            -- 'gruvbox' - Gruvbox dark colors (like bat uses)
            -- 'gruvbox_dark' - Same as 'gruvbox'
            -- 'gruvbox_light' - Gruvbox light variant
            -- 'terminal' - Try to use your terminal's actual colors
            theme = 'classic'
        })
    end
}

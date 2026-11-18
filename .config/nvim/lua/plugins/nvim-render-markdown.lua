return {
    'MeanderingProgrammer/render-markdown.nvim',
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.nvim' },            -- if you use the mini.nvim suite
    -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.icons' },        -- if you use standalone mini plugins
    -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' }, -- if you prefer nvim-web-devicons
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    opts = {
        anti_conceal = {
            enabled = false,
        },
        win_options = {
            concealcursor = {
                rendered = "nc",
            },
        },
        latex = {
            enabled = false, -- 可按照自己需求来确认是否开启
            render_modes = true,
            converter = { 'utftex' },
            highlight = 'RenderMarkdownMath',
            position = 'above',
            top_pad = 0,
            bottom_pad = 0,
        },
        code = {
            border = 'thin',
            inline_pad = 1,
        },
        bullet = {
            icons = {
                '', '', '', '󱓜'
            }
        },
        pipe_table = {
            enabled = true,
            render_modes = false,
            preset = 'round',
            cell = 'padded',
            wrap = true,
            cell_offset = function()
                return 0
            end,
            padding = 1,
            min_width = 0,
            -- border = {
            --     '┏', '┳', '┓',
            --     '┣', '╋', '┫',
            --     '┗', '┻', '┛',
            --     '┃', '━',
            -- },
            border_enabled = true,
            border_virtual = false,
            alignment_indicator = '━',
            head = 'RenderMarkdownTableHead',
            row = 'RenderMarkdownTableRow',
            style = 'full',
        },
    },
}


vim.api.nvim_create_autocmd("ColorScheme", {
    pattern = "*",
    callback = function()
        local pale_yellow = '#FFD700'
        local pale_green = '#8AFF8A'
        local pale_blue = '#00FFFF'

        vim.api.nvim_set_hl(0, 'NvimTreeGitDirtyIcon', { fg = pale_yellow })

        vim.api.nvim_set_hl(0, 'NvimTreeGitNewIcon', { fg = pale_green })

        vim.api.nvim_set_hl(0, 'NvimTreeGitStagedIcon', { fg = pale_blue })

        vim.api.nvim_set_hl(0, 'CursorLine', { bg = '#0f191e'})

        vim.api.nvim_set_hl(0, '@markup.raw.markdown_inline', { fg = '#2ab6c6', bg= '#052525' })

        vim.api.nvim_set_hl(0, '@markup.heading.3.markdown', { fg = '#0bb0e3', bg = '#002025'})
        vim.api.nvim_set_hl(0, 'RenderMarkdownH3Bg', { bg = '#002025'})

        vim.api.nvim_set_hl(0, 'String', { fg = '#20c080'})

        vim.api.nvim_set_hl(0, "FloatBorder", {
            fg = "#27a1b9", -- 边框颜色
            bg = "NONE",    -- 背景透明
        })
        -- vim.api.nvim_set_hl(0, '@markup.heading.3.markdown', { fg = '#2ad0e0', bg = '#0a2030'})
        -- vim.api.nvim_set_hl(0, 'RenderMarkdownH3Bg', { bg = '#0a2030'})

        -- #5de4c7
        -- #5fb3a1
        -- #44cda8
        -- vim.api.nvim_set_hl(0, '@keyword.function', { fg = '#15c292' })

        -- vim.api.nvim_set_hl(0, '@constructor', { fg = '#5fb3a1' })

        -- vim.api.nvim_set_hl(0, '@keyword', { fg = '#5de4c7'})

        -- vim.api.nvim_set_hl(0, 'Visual', { bg = '#004040' })
        -- vim.api.nvim_set_hl(0, 'Visual', { bg = '#204a75' })
    end,
})


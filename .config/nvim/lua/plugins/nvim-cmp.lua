-- lua/plugins/nvim-cmp.lua

return {
    'hrsh7th/nvim-cmp',
    version = false,
    -- event = "InsertEnter", 

    -- 依赖项：所有用于 nvim-cmp 的源和片段插件
    dependencies = {
        'hrsh7th/cmp-nvim-lsp',
        'hrsh7th/cmp-buffer',
        'hrsh7th/cmp-path',
        { "L3MON4D3/LuaSnip", build = "make install_jsregexp" },  -- 支持片段中的正则转换
        'saadparwaiz1/cmp_luasnip',     -- cmp 与 LuaSnip 的桥梁
        -- 移除了 cmp-cmdline 和 lspkind-nvim (后者因加载问题被移除)
    },

    config = function()
        local cmp = require('cmp')
        local luasnip = require('luasnip')

        -- 当从补全菜单中确认一个项目时，触发 nvim-autopairs 的逻辑
        local cmp_autopairs = require('nvim-autopairs.completion.cmp')
        cmp.event:on(
            'confirm_done',
            cmp_autopairs.on_confirm_done()
        )
        -- 配置 nvim-cmp

        cmp.setup({
            -- 1. 片段引擎集成
            snippet = {
                expand = function(args)
                    luasnip.lsp_expand(args.body)
                end,
            },

            -- 2. 补全菜单外观 (使用 nvim-cmp 默认格式)
            formatting = {
                format = function(entry, vim_item)
                    vim_item.menu = ({
                        buffer = "[Buf]",
                        nvim_lsp = "[LSP]",
                        luasnip = "[Snip]",
                        path = "[Path]",
                    })[entry.source.name]
                    return vim_item
                end,
            },

            -- 3. 映射 (Keybindings)
            mapping = cmp.mapping.preset.insert({
                ['<C-n>'] = cmp.mapping.select_next_item(),
                ['<C-p>'] = cmp.mapping.select_prev_item(),
                ['<C-b>'] = cmp.mapping.scroll_docs(-4),
                ['<C-f>'] = cmp.mapping.scroll_docs(4),
                ['<CR>'] = cmp.mapping.confirm({ select = true }),
                ['<S-Space>'] = cmp.mapping.complete(),
                -- Tab/Shift+Tab 导航和片段跳转
                ['<Tab>'] = function(fallback)
                    if cmp.visible() then
                        cmp.select_next_item()
                    elseif luasnip.expand_or_jumpable() then
                        luasnip.expand_or_jump()
                    else
                        fallback()
                    end
                end,
                ['<S-Tab>'] = function(fallback)
                    if cmp.visible() then
                        cmp.select_prev_item()
                    elseif luasnip.jumpable(-1) then
                        luasnip.jump(-1)
                    else
                        fallback()
                    end
                end,
            }),
            
            -- 4. 补全源顺序
            sources = cmp.config.sources({
                { name = 'nvim_lsp' },
                { name = 'luasnip' },
                { name = 'buffer' },
                { name = 'path' },
            }),
            
            -- 5. 行为设置
            completion = {
                completeopt = 'menu,menuone,noselect',
            },

            window = {
                completion = {
                    border = "rounded",
                    winhighlight = "Normal:Pmenu,FloatBorder:FloatBorder,CursorLine:PmenuSel,Search:None",
                },
                documentation = {
                    border = "rounded",
                    winhighlight = "FloatBorder:FloatBorder",
                },
            },

            experimental = {
                ghost_text = true,
            }
        })
    end,
}

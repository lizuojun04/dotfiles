local M = {
    'hrsh7th/cmp-cmdline',
    dependencies = { 'hrsh7th/nvim-cmp' }, 
    -- event = "CmdlineEnter",
}

function M.config()
    local cmp = require('cmp')
        
    -- 命令行模式下的补全 (例如输入 : 或 / 时)
    cmp.setup.cmdline(':', {
        mapping = cmp.mapping.preset.cmdline(),
        sources = cmp.config.sources({
            { name = 'cmdline' }, -- 优先命令补全
            { name = 'path' },
        })
    })
     -- 搜索模式下的补全
    cmp.setup.cmdline('/', {
        mapping = cmp.mapping.preset.cmdline(),
        sources = {{ name = 'buffer' }}
    })
end

return M

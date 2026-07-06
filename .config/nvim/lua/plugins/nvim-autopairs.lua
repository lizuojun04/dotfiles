local M = {
    'windwp/nvim-autopairs',
    event = "InsertEnter",
}
function M.config()
    local npairs = require('nvim-autopairs')
        
    -- 设置 nvim-autopairs
    npairs.setup({
        -- 启用 Tree-sitter 检查，避免在注释或字符串中错误地闭合
        check_ts = true, 
        ts_config = {
            lua = { 'string', 'source' },
            python = { 'string', 'comment' },
            markdown = { 'link_title', 'link_text' },
        },
        
        -- 默认开启 <CR> 和 <BS> 映射，实现智能换行和删除
        map_cr = true, 
        map_bs = true, 
    })
end

return M

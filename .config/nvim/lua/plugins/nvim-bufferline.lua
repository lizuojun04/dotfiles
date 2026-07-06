local M = {
    'akinsho/bufferline.nvim',
    version = "*",
    dependencies = 'nvim-tree/nvim-web-devicons'
}

function M.config()
    vim.opt.termguicolors = true
    require("bufferline").setup{
        options = {
            numbers = function(opts)
                return string.format('%s·%s', opts.raise(opts.id), opts.lower(opts.ordinal))
            end,
            -- for warning, error
            diagnostics = "nvim_lsp",
            diagnostics_indicator = function(count, level, diagnostics_dict, context)
                local s = " "
                for e, n in pairs(diagnostics_dict) do
                    local sym = e == "error" and " "
                        or (e == "warning" and " " or " ")
                    s = s .. n .. sym
                end
                return s
            end,
            -- end
            offsets = {
                {
                    filetype = "NvimTree",
                    text = "Filexplorer",
                    highlight = "NvimTreeNormal",
                    text_align = "left",
                    separator = true,
                }
            },
        },
    }
end

return M

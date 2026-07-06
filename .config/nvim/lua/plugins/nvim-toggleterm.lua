return {
    'akinsho/toggleterm.nvim',
    version = "*",
    -- config = true
    config = function()
        require("toggleterm").setup{
            start_in_insert = false,
            size = function(term)
                if term.direction == "horizontal" then
                    return 15
                elseif term.direction == "vertical" then
                    return vim.o.columns * 0.4
                else
                    return 20
                end
            end,
            float_opts = {
                border = "curved",
            },
            highlight = {
                FloatBorder = {
                    guifg = "#2ac3de"
                }
            }
        }
    end
}

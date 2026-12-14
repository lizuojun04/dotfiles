return {
    'akinsho/toggleterm.nvim',
    -- 上游 PR #673 适配 Neovim 0.13，正式版合并后可恢复 version = "*"。
    commit = "17ef2f7209df969ee2466d8896e3614d75da6032",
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

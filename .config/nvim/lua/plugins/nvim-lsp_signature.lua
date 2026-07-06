vim.api.nvim_set_hl(0, "CustomSignatureActive", {
    -- style 属性:
    bold = false,
    italic = false,
    underline = false,
    fg = '#00BFFF',
    -- bg = "#000000",
})
return {
    "ray-x/lsp_signature.nvim",
    event = "InsertEnter",
    opts = {
        bind = true,
        handler_opts = {
            border = "rounded"
        },
        select_signature_key = "<C-l>",
        hint_enable = false,
        hint_prefix = "→ ",
        hi_parameter = "CustomSignatureActive",
    }
}

vim.g.mapleader = ' '

vim.keymap.set('n', '<leader>s', '<cmd>w<CR>', { desc = "Save File" })
vim.keymap.set('n', '<leader>S', '<cmd>wa<CR>', { desc = "Save All Files" })
vim.keymap.set('i', 'jk', '<Esc>')
vim.keymap.set('n', '<leader>j', '<cmd>BufferLineCycleNext<CR>')
vim.keymap.set('n', '<leader>k', '<cmd>BufferLineCyclePrev<CR>')
vim.keymap.set('n', '<M-h>', '<C-w>h')
vim.keymap.set('n', '<M-j>', '<C-w>j')
vim.keymap.set('n', '<M-k>', '<C-w>k')
vim.keymap.set('n', '<M-l>', '<C-w>l')
vim.keymap.set({'i', 't'}, '<M-h>', [[<C-\><C-n><C-w>h]])
vim.keymap.set({'i', 't'}, '<M-j>', [[<C-\><C-n><C-w>j]])
vim.keymap.set({'i', 't'}, '<M-k>', [[<C-\><C-n><C-w>k]])
vim.keymap.set({'i', 't'}, '<M-l>', [[<C-\><C-n><C-w>l]])
vim.keymap.set('i', 'jl', '<Esc>A', {desc = "Jump to End of Line"})
-- vim.api.nvim_set_keymap('t', '<Esc>', '<C-\\><C-n>', { noremap = true, silent = true })
vim.keymap.set('n', '<leader>e', '<cmd>NvimTreeToggle<CR>',
    {
        silent = true,
        desc = "file explorer"
    }
)
vim.keymap.set('n', '<leader>l', '<cmd>nohlsearch<CR>',
    {
        silent = true,
        desc = "no hl search"
    }
)
vim.keymap.set('n', '<leader><space>', '<cmd>set wrap!<CR>',
    {
        silent = true,
        desc = "toggle wrap"
    }
)

-- for safe_buffer_delete
local function is_file_buffer(bufnr)
    local loaded = vim.api.nvim_buf_is_loaded(bufnr)
    local buftype = vim.bo[bufnr].buftype
    local bufname = vim.api.nvim_buf_get_name(bufnr)
    return loaded and buftype == "" and vim.bo[bufnr].filetype ~= "NvimTree" and bufname ~= ""
end

local function safe_buffer_delete_final()
    local current_buf = vim.api.nvim_get_current_buf()
    local file_buffer_count = 0
    local buffers = vim.api.nvim_list_bufs()
    for _, bufnr in ipairs(buffers) do
        if is_file_buffer(bufnr) then
            file_buffer_count = file_buffer_count + 1
        end
    end

    if file_buffer_count <= 1 and is_file_buffer(current_buf) then
        vim.cmd("bd")
    else
        local status, err = pcall(vim.cmd, "bp | bd #")
        if not status then
            vim.cmd("bd")
        end
    end
end

vim.keymap.set('n', '<leader>w', safe_buffer_delete_final, { desc = "Robust Buffer Delete Final" })
-- end


vim.keymap.set({'t'}, '<Space>', '<Space>', {
    noremap = true,
    silent = true,
    desc = "Disable Leader space delay in terminal"
})

vim.api.nvim_set_keymap('n', '<M-t>', '<cmd>ToggleTerm<CR>', { desc = "Toggle Term", silent = true, noremap = true })
vim.api.nvim_set_keymap('t', '<M-t>', [[<C-\><C-n>:ToggleTerm<CR>]], { noremap = true, silent = true, desc = "Hide Terminal" })
vim.api.nvim_set_keymap('t', 'jk', '<C-\\><C-n>', { noremap = true, silent = true })


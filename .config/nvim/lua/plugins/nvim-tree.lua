local M = {
	"nvim-tree/nvim-tree.lua",
	version = "*",
	lazy = false,
	dependencies = {
        "nvim-tree/nvim-web-devicons",
    },
}

local function my_on_attach(bufnr)
    local api = require "nvim-tree.api"

    local function opts(desc)
        return { desc = "nvim-tree: " .. desc, buffer = bufnr, noremap = true, silent = true, nowait = true }
    end

    -- default mappings
    api.config.mappings.default_on_attach(bufnr)

    -- custom mappings
    vim.keymap.set('n', '<leader>[', api.tree.change_root_to_parent,        opts('Up'))
    vim.keymap.set('n', '<leader>]', api.tree.change_root_to_node,          opts("CD"))
end

function M.config()
	require("nvim-tree").setup {
        on_attach = my_on_attach,
        sync_root_with_cwd = true,
        view = {
            width = 33
        },
		git = {
			enable = true,
		},
        diagnostics = {
            enable = true,
            show_on_dirs = true
        },
        renderer = {
              indent_markers = {
                enable = true,
              },
              -- highlight_git = "name",
              icons = {
                  glyphs = {
                      folder = {
                          arrow_closed = "⏵",
                          arrow_open = "⏷"
                      },
                      git = {
                          unstaged = "󰺕",
                          staged = "",
                          untracked = "󰸳", -- "❖",
                          deleted = "",
                          ignored = "󱥸"
                      }
                  }
              }
        },
    }
    vim.api.nvim_create_user_command('NTR', function(opts)
        local path = opts.args or vim.fn.getcwd() -- 如果不传参数，使用当前工作目录
        -- 调用 NvimTree API 切换根目录
        local api = require('nvim-tree.api')

        if api.tree then
            -- 检查 tree.change_root 是否存在，存在则使用它
            api.tree.change_root(path)
            if not api.tree.is_visible() then
                api.tree.open( { path = path } )
            end
        else
            -- 兼容旧版本或确保在 API 未完全加载时的 fallback 逻辑
            vim.cmd.cd(path)
            vim.cmd.NvimTreeOpen()
        end
    end, {
        desc = 'Change NvimTree Root Directory (NTR)',
        nargs = '?', -- 接受 0 或 1 个参数
        complete = 'dir', -- 参数补全为目录名
    })
    vim.api.nvim_set_hl(0, "NvimTreeGitDeletedIcon",   { fg = "#db4b4b"})
    -- vim.api.nvim_set_hl(0, "NvimTreeGitDirtyHL",   { fg = "#0DC3DE"})
end

return M


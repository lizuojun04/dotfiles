-- 设置基础选项
local opt = vim.opt

-- 文件编码和格式
opt.encoding = "utf-8"
opt.fileencoding = "utf-8"
opt.fileencodings = "utf-8,gbk,gb18030,latin1"

-- UI/外观设置
opt.number = true             -- 显示行号
opt.relativenumber = true     -- 显示相对行号（推荐用于Vim操作）
opt.termguicolors = true      -- 启用 24 位真彩色
-- opt.mouse = "a"               -- 在所有模式下启用鼠标
opt.signcolumn = "yes"        -- 总是显示符号列（用于LSP/Git提示）
opt.cmdheight = 1             -- 命令栏高度
opt.winborder = "rounded"

-- 搜索设置
opt.ignorecase = true         -- 搜索时忽略大小写
opt.smartcase = true          -- 如果搜索包含大写字母，则开启大小写敏感

-- 缩进和制表符
opt.shiftwidth = 4            -- 自动缩进的宽度设为 4 个空格
opt.expandtab = true          -- 将 Tab 转换为空格
opt.autoindent = true         -- 开启自动缩进
opt.smartindent = true        -- 智能缩进
opt.wrap = false              -- 不自动换行

vim.opt.tabstop = 4        -- Tab 键占用的空格数
vim.opt.shiftwidth = 4     -- 自动缩进时使用的空格数
vim.opt.autoindent = true  -- 自动将新行缩进到上一行的级别
vim.opt.smartindent = true -- 智能缩进，尤其针对 C 风格的语言 (推荐)
vim.opt.filetype.indent = true -- 启用文件类型缩进

-- 备份和撤销
opt.backup = false            -- 不创建备份文件
opt.writebackup = false       -- 不创建写备份文件
opt.undofile = true           -- 启用永久撤销功能

vim.api.nvim_set_hl(0, "SignColumn", { bg = "none" }) -- 设置背景透明

opt.cursorline = true

vim.opt.shell = 'zsh'

-- 开启自动折行
vim.opt.wrap = true
-- 优化折行体验：不在单词中间断开
vim.opt.linebreak = true
-- 折行后保持与上一行相同的缩进
vim.opt.breakindent = true

-- 分割窗口时，光标保持在右侧
opt.splitright = true

-- 复制到的剪切板
opt.clipboard:append("unnamedplus")

-- 使用 Neovim 0.10+ 内置的 OSC 52 支持
-- 这允许在远程 SSH/Tmux 环境下直接复制到本地电脑
-- vim.g.clipboard = {
--   name = 'OSC 52',
--   copy = {
--     ['+'] = require('vim.ui.clipboard.osc52').copy('+'),
--     ['*'] = require('vim.ui.clipboard.osc52').copy('*'),
--   },
--   paste = {
--     ['+'] = require('vim.ui.clipboard.osc52').paste('+'),
--     ['*'] = require('vim.ui.clipboard.osc52').paste('*'),
--   },
-- }
--

return {
    "ibhagwan/fzf-lua",
    lazy = false,
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
        local fzf = require("fzf-lua")
        
        fzf.setup({

            grep = {
                -- 使用 --exclude-dir 排除目录
                -- 注意：如果有多个目录，需要多次使用 --exclude-dir 或使用 {dir1,dir2} 语法
                grep_opts = "--binary-files=without-match --line-number --recursive --color=auto --perl-regexp "
                            .. "--exclude-dir=.git "
                            .. "--exclude-dir=.venv "
                            .. "--exclude-dir=target "
                            .. "--exclude-dir=.cache "
                            .. "--exclude-dir=__pycache__ "
                            .. "--exclude-dir=node_modules -e"
            },

            files = {
                find_opts = [[-type f \! -path '*/.git/*' \! -path '*/.jj/*' \! -path '*/.venv/*' \! -path '*/target/*' \! -path '*/node_modules/*' \! -path '*/.cache/*' \! -path '*/__pycache__/*' ]],
            },
            winopts = {
                split = "belowright new",
                height = 0.85,
                width = 0.80,
                row = 0.35,
                col = 0.50,
                preview = {
                    layout = "flex",
                    scrollbar = "float",
                },
            },
            previewers = {
                bat = {
                    cmd = "bat",
                    args = "--color=always --style=numbers,changes",
                },
            },
            hls = {
                normal = "Normal",
                border = "FloatBorder",
                help_normal = "Normal",
                help_border = "FloatBorder",
                preview_normal = "Normal",
                preview_border = "FloatBorder",
                preview_title = "Title",
                cursor = "Cursor",
                cursorline = "CursorLine",
                cursorlinenr = "CursorLineNr",
                search = "IncSearch",
            },
            keymap = {
                builtin = {
                    ["<C-S-j>"] = "preview-page-down",
                    ["<C-S-k>"] = "preview-page-up",
                    ["<C-S-e>"] = "preview-down",
                    ["<C-S-y>"] = "preview-up",
                }
            }
        })
        vim.api.nvim_create_user_command("FFC", function(opts)
            local cwd = opts.args ~= "" and opts.args or vim.fn.getcwd()
            fzf.files({ cwd = cwd })
            end, {
                nargs = "?",
                complete = "dir",
                desc = "FzfLua files with specific CWD"
            })
        vim.api.nvim_create_user_command("FCD", function (opts)
            local start_path = opts.args ~= "" and vim.fn.expand(opts.args) or "."
            local safe_path = vim.fn.shellescape(start_path)
            local cmd = "find -L " .. safe_path .. " -name .git -prune -o -type d -print"
            fzf.fzf_exec(cmd, {
                prompt = "cd [".. start_path .. "] > ",
                previewer = false,
                actions = {
                    ["default"] = function(selected)
                        local dir = selected[1]
                        if dir then
                            vim.cmd("cd " .. dir)
                            print("change dir to : " .. dir)
                        end
                    end
                }
            })
        end, {
            nargs = "?",
            complete = "dir",
            desc = "Fzf Change Directory"
        })

    end,
    keys = {
        { "<leader>ff", "<cmd>FzfLua files<cr>", desc = "Find Files (Fzf)" },
        { "<leader>fl", "<cmd>FzfLua live_grep<cr>", desc = "Grep String (Fzf)" },
        { "<leader>fb", "<cmd>FzfLua buffers<cr>", desc = "Find Buffers (Fzf)" },
        { "<leader>fh", "<cmd>FzfLua help_tags<cr>", desc = "Help Tags (Fzf)" },
    },
}

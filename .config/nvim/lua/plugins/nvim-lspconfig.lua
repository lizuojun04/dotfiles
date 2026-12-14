return {
	"neovim/nvim-lspconfig",
    -- event = "InsertEnter",
	dependencies = {
		-- 通过mason来自动安装语言服务器并启用
		{ "mason-org/mason.nvim", opts = {} },
		{
			"mason-org/mason-lspconfig.nvim",
			opts = {
				ensure_installed = {
					"lua_ls",
					"marksman",
                    "pyright",
                    "clangd",
                    "svlangserver",
                    "texlab",
					"cssls",
                    "ts_ls",
					"html",
                    "jsonls",
                    "bashls",
                    "yamlls"
				},
				automatic_enable = {
					exclude = {},
				},
			},
		},
        {
            "WhoIsSethDaniel/mason-tool-installer.nvim",
            opts = {
                ensure_installed = {
                    "shellcheck"
                }
            }
        },
	},
	config = function()
		-- 快捷键的映射
        local opts = { noremap = true, silent = true }
        vim.keymap.set("n", "<leader>h", vim.lsp.buf.hover, opts)         -- <space>h显示提示文档
        vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)           -- gd跳转到定义
        vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, opts)          -- gD跳转到声明(例如c语言中的头文件中的原型、一个变量的extern声明)
        vim.keymap.set("n", "go", vim.lsp.buf.type_definition, opts)      -- go跳转到变量类型定义的位置(例如一些自定义类型)
        vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)           -- gr跳转到引用了对应变量或函数的位置
        vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)       -- <space>rn变量重命名
        vim.keymap.set("n", "<leader>aw", vim.lsp.buf.code_action, opts)  -- <space>aw可以在出现警告或错误的地方打开建议的修复方法
        vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, opts) -- <space>d浮动窗口显示所在行警告或错误信息
        vim.keymap.set("n", "<leader>-", function()
            vim.diagnostic.jump({ count = -1, float = true })
        end, { desc = "跳转到上一条诊断" })
        vim.keymap.set("n", "<leader>=", function()
            vim.diagnostic.jump({ count = 1, float = true })
        end, { desc = "跳转到下一条诊断" })
		-- vim.keymap.set({ 'n', 'x' }, '<leader>f', function() vim.lsp.buf.format({ async = true }) end, opts) -- <space>f进行代码格式化

		-- 诊断信息的图标
		vim.diagnostic.config({
			signs = {
				text = {
					[vim.diagnostic.severity.ERROR] = "✘",
					[vim.diagnostic.severity.WARN]  = "▲",
					[vim.diagnostic.severity.HINT]  = "⚑",
					[vim.diagnostic.severity.INFO]  = "»",
				},
			},
		})

        -- 使用 Neovim 内置的行内提示，保留原有的开关命令。
        local hints = vim.lsp.inlay_hint
        hints.enable(true)
        vim.api.nvim_create_user_command("InlayHintsToggle", function()
            local filter = { bufnr = 0 }
            hints.enable(not hints.is_enabled(filter), filter)
        end, { desc = "切换当前缓冲区的行内提示" })
        vim.api.nvim_create_user_command("InlayHintsEnable", function()
            hints.enable(true)
        end, { desc = "全局启用行内提示" })
        vim.api.nvim_create_user_command("InlayHintsDisable", function()
            hints.enable(false)
        end, { desc = "全局禁用行内提示" })

        local capabilities = vim.lsp.protocol.make_client_capabilities()
        capabilities.offsetEncoding = { "utf-16" }

		vim.lsp.config("lua_ls", {
			settings = {
				["Lua"] = {
					hint = { -- Lua开启hints
						enable = true, -- necessary
					},
					diagnostics = {
						-- 忽略掉vim配置时一些全局变量语言服务器找不到的警告
						globals = {
							"vim",
							"require",
							"opts",
						},
					},
				},
			},
		})
        vim.lsp.enable("lua_ls")

        vim.lsp.config('pyright', {
            settings = {
                python = {
                    -- pythonPath = get_python_path()
                    -- pythonPath = '/home/lizuojun/Remote/compiler/App/miniconda3/envs/decaf/bin/python3.10'
                }
            }
        })
        vim.lsp.enable("pyright")

        vim.lsp.config("rust_analyzer", {
            capabilities = capabilities,
            settings = {
                ["rust-analyzer"] = {
                    check = {
                        command = "clippy",
                    },
                    procMacro = {
                        enable = true,
                    },
                    cargo = {
                        allFeatures = true,
                    },
                },
            },
        })
        vim.lsp.enable("rust_analyzer")

        vim.lsp.config("bashls", {
            filetypes = {
                "sh",
                "bash",
                "zsh"
            },
        })
        vim.lsp.enable("bashls")

        vim.lsp.config("clangd", {
            capabilities = capabilities,
            cmd = {
                "clangd",
                "--background-index",
                "--clang-tidy",
                "--header-insertion=iwyu",
                "--completion-style=detailed",
                "--function-arg-placeholders",
                "--fallback-style=llvm",
            }
        })
        vim.lsp.enable("clangd")

        vim.lsp.config("yamlls", {
            settings = {
                yaml = {
                    -- schemas = {
                    --     ["https://json.schemastore.org/github-workflow.json"] = ".github/workflows/*",
                    --     ["https://raw.githubusercontent.com/compose-spec/compose-spec/master/schema/compose-spec.json"] = "*docker-compose*.yml",
                    -- },
                    validate = true,
                    completion = true,
                    hover = true,
                    format = {
                        enable = true,
                    },
                },
            },
        })
        vim.lsp.enable("yamlls")

	end,
}

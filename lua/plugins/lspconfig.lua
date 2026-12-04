return {
	{
		"neovim/nvim-lspconfig",
		dependencies = {
			"saghen/blink.cmp",
			{
				"folke/lazydev.nvim",
				opts = {
					library = {
						{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
					},
				},
			},
		},

		config = function()
			local capabilities = require("blink.cmp").get_lsp_capabilities()

			local keymap = vim.keymap

			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("UserLspConfig", {}),
				callback = function(ev)
					-- Buffer local mappings.
					-- See `:help vim.lsp.*`
					local opts = { buffer = ev.buf, silent = true }

					-- Code
					opts.desc = "See available code actions"
					keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts) -- see available code actions

					opts.desc = "Smart rename"
					keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts) -- smart rename

					-- Diagnostics and location list
					opts.desc = "Show buffer diagnostics"
					keymap.set("n", "<leader>xb", function()
						vim.diagnostic.setloclist({
							open = true, -- 自动打开位置列表窗口
							-- severity = vim.diagnostic.severity.WARN, -- 可选: 只显示警告及以上级别
							-- scope = "buffer", -- 默认就是 buffer，可以省略
						})
					end, opts) -- show diagnostics

					opts.desc = "Open location list"
					keymap.set("n", "<leader>xo", "<cmd>lopen<CR>", opts)

					opts.desc = "Close location list"
					keymap.set("n", "<leader>xc", "<cmd>lclose<CR>", opts)

					opts.desc = "Restart LSP"
					keymap.set("n", "<leader>rs", ":LspRestart<CR>", opts) -- restart LSP
				end,
			})

			local on_attach = function(client, bufnr)
				if client:supports_method("textDocument/formatting") then
					vim.api.nvim_create_autocmd("BufWritePre", {
						group = vim.api.nvim_create_augroup(
							"FormatOnSaveNullLs_" .. bufnr,
							{ clear = true }
						),
						buffer = bufnr,
						callback = function()
							vim.lsp.buf.format({
								bufnr = bufnr,
								async = true,
								filter = function(c)
									return c.name == "null-ls"
								end,
							})
						end,
					})
					--					print("None-ls: Formatting on save enabled for buffer " .. bufnr)
				end
			end

			vim.lsp.config("lua_ls", {
				capabilities = capabilities,
				on_attach = on_attach,
			})

			vim.lsp.config("pyright", {
				capabilities = capabilities,
				-- on_attach = on_attach,
			})

			vim.lsp.config("ruff", {
				capabilities = capabilities,
				on_attach = on_attach,
			})

			vim.lsp.config("gopls", {
				capabilities = capabilities,
				on_attach = on_attach,
				settings = {
					gopls = {
						completeUnimported = true,
						usePlaceholders = true,
						analyses = {
							unusedparams = true,
						},
					},
				},
			})

			vim.lsp.config("clangd", {
				capabilities = capabilities,
				on_attach = on_attach,
				cmd = {
					"clangd",
					"--compile-commands-dir=./build", -- (可选) 如果你的 compile_commands.json 不在项目根目录
					"--query-driver=/usr/bin/gcc,/usr/bin/g++", -- (可选) 如果你的项目用 GCC 编译
					-- "--all-scopes-completion",
					-- "--pch-storage=memory",
					-- "--clang-tidy",
					-- "--completion-style=detailed",
				},
			})

			vim.lsp.config("ts_ls", {
				capabilities = capabilities,
			})

			vim.lsp.config("rust_analyzer", {
				root_markers = { "Cargo.toml" },
			})
		end,
	},
}

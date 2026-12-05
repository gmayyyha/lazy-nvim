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
			if vim.g.autoformat == nil then
				vim.g.autoformat = true
			end

			vim.diagnostic.config({
				underline = true,
				update_in_insert = false,
				severity_sort = true,
				virtual_text = {
					spacing = 4,
					source = "if_many",
					prefix = "●",
				},
				float = {
					border = "rounded",
					source = true,
				},
				signs = {
					text = {
						[vim.diagnostic.severity.ERROR] = "󰅚 ",
						[vim.diagnostic.severity.WARN] = "󰀪 ",
						[vim.diagnostic.severity.HINT] = "󰌶 ",
						[vim.diagnostic.severity.INFO] = "󰋽 ",
					},
				},
			})

			local capabilities = require("blink.cmp").get_lsp_capabilities()
			local keymap = vim.keymap

			local function format_buffer(bufnr)
				bufnr = bufnr or vim.api.nvim_get_current_buf()
				local format_clients = vim.lsp.get_clients({
					bufnr = bufnr,
					method = "textDocument/formatting",
				})
				if #format_clients == 0 then
					return false
				end
				local has_dedicated = vim.iter(format_clients):any(function(c)
					return c.name == "null-ls" or c.name == "ruff"
				end)
				vim.lsp.buf.format({
					bufnr = bufnr,
					timeout_ms = 2000,
					filter = has_dedicated and function(c)
						return c.name == "null-ls" or c.name == "ruff"
					end or nil,
				})
				return true
			end

			-- Expand code action range to the whole current line when cursor is not directly inside a diagnostic span
			local function line_code_action_range(bufnr)
				local mode = vim.api.nvim_get_mode().mode
				if mode == "v" or mode == "V" or mode == "\22" then
					return nil
				end
				bufnr = bufnr or vim.api.nvim_get_current_buf()
				local row, col = unpack(vim.api.nvim_win_get_cursor(0))
				local lnum = row - 1
				local line_diags = vim.diagnostic.get(bufnr, { lnum = lnum })
				if #line_diags == 0 then
					return nil
				end
				for _, d in ipairs(line_diags) do
					local ecol = d.end_col or d.col
					if d.col <= col and (col < ecol or (d.col == ecol and col == d.col)) then
						return nil
					end
				end
				local line_len = #(vim.api.nvim_buf_get_lines(bufnr, lnum, lnum + 1, false)[1] or "")
				return {
					start = { row, 0 },
					["end"] = { row, line_len },
				}
			end

			local function smart_code_action()
				vim.lsp.buf.code_action({
					range = line_code_action_range(),
				})
			end

			local function apply_resolved_action(action, client, bufnr)
				local ctx = { bufnr = bufnr, client_id = client.id, method = "textDocument/codeAction" }
				local function exec(act)
					if act.edit then
						vim.lsp.util.apply_workspace_edit(act.edit, client.offset_encoding)
					end
					if act.command then
						local cmd = type(act.command) == "table" and act.command or act
						client:exec_cmd(cmd, ctx)
					end
				end
				if type(action.command) == "string" then
					return exec(action)
				end
				if
					not (action.edit and action.command)
					and client:supports_method("codeAction/resolve", bufnr)
				then
					local res = client:request_sync("codeAction/resolve", action, 2000, bufnr)
					if res and res.result then
						return exec(res.result)
					end
				end
				exec(action)
			end

			local function is_suppression_title(title)
				if type(title) ~= "string" then
					return false
				end
				local lower = title:lower()
				return lower:find("disable ", 1, true) ~= nil
					or lower:find("ignore ", 1, true) ~= nil
					or lower:find("suppress ", 1, true) ~= nil
					or lower:find("noqa", 1, true) ~= nil
			end

			local function quickfix_action()
				local bufnr = vim.api.nvim_get_current_buf()
				local win = vim.api.nvim_get_current_win()
				local clients =
					vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/codeAction" })
				if #clients == 0 then
					vim.notify("No LSP codeAction client attached", vim.log.levels.INFO)
					return
				end

				local mode = vim.api.nvim_get_mode().mode
				local row = vim.api.nvim_win_get_cursor(win)[1]
				local line_len = #(vim.api.nvim_buf_get_lines(bufnr, row - 1, row, false)[1] or "")
				local lsp_diags = {}
				for _, d in ipairs(vim.diagnostic.get(bufnr, { lnum = row - 1 })) do
					if d.user_data and d.user_data.lsp then
						lsp_diags[#lsp_diags + 1] = d.user_data.lsp
					end
				end

				local choices = {}
				for _, client in ipairs(clients) do
					local params
					if mode == "v" or mode == "V" or mode == "\22" then
						params = vim.lsp.util.make_given_range_params(
							nil,
							nil,
							bufnr,
							client.offset_encoding
						)
					else
						params = vim.lsp.util.make_given_range_params(
							{ row, 0 },
							{ row, line_len },
							bufnr,
							client.offset_encoding
						)
					end
					params.context = {
						diagnostics = lsp_diags,
						triggerKind = vim.lsp.protocol.CodeActionTriggerKind.Invoked,
					}
					local res = client:request_sync("textDocument/codeAction", params, 2000, bufnr)
					for _, action in ipairs((res and res.result) or {}) do
						local is_qf = action.kind
							and (
								action.kind == "quickfix"
								or vim.startswith(action.kind, "quickfix.")
							)
						if
							not action.disabled
							and (is_qf or (not action.kind and client.name == "null-ls"))
						then
							choices[#choices + 1] = { action = action, client = client }
						end
					end
				end

				if #choices == 0 then
					vim.notify("No quickfix available on current line", vim.log.levels.INFO)
					return
				end

				local preferred = vim.tbl_filter(function(item)
					return item.action.isPreferred == true
				end, choices)
				if #preferred == 1 then
					return apply_resolved_action(preferred[1].action, preferred[1].client, bufnr)
				end

				local real_fixes = vim.tbl_filter(function(item)
					return not is_suppression_title(item.action.title)
				end, choices)
				if #real_fixes == 1 then
					return apply_resolved_action(real_fixes[1].action, real_fixes[1].client, bufnr)
				end
				if #choices == 1 then
					return apply_resolved_action(choices[1].action, choices[1].client, bufnr)
				end

				vim.ui.select(choices, {
					prompt = "Quick Fix:",
					kind = "codeaction",
					format_item = function(item)
						return string.format("%s [%s]", item.action.title, item.client.name)
					end,
				}, function(choice)
					if choice then
						apply_resolved_action(choice.action, choice.client, bufnr)
					end
				end)
			end

			local function autofix_buffer(bufnr)
				bufnr = bufnr or vim.api.nvim_get_current_buf()
				local clients =
					vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/codeAction" })
				local applied = 0

				for _, kind in ipairs({ "source.fixAll", "source.organizeImports" }) do
					for _, client in ipairs(clients) do
						local last_line = vim.api.nvim_buf_line_count(bufnr)
						local last_col = #(
							vim.api.nvim_buf_get_lines(
								bufnr,
								last_line - 1,
								last_line,
								false
							)[1] or ""
						)
						local params = vim.lsp.util.make_given_range_params(
							{ 1, 0 },
							{ last_line, last_col },
							bufnr,
							client.offset_encoding
						)
						local lsp_diags = {}
						for _, d in ipairs(vim.diagnostic.get(bufnr)) do
							if d.user_data and d.user_data.lsp then
								lsp_diags[#lsp_diags + 1] = d.user_data.lsp
							end
						end
						params.context = {
							only = { kind },
							diagnostics = lsp_diags,
							triggerKind = vim.lsp.protocol.CodeActionTriggerKind.Invoked,
						}
						local res = client:request_sync(
							"textDocument/codeAction",
							params,
							3000,
							bufnr
						)
						for _, action in ipairs((res and res.result) or {}) do
							if
								not action.disabled
								and (
									not action.kind
									or action.kind == kind
									or vim.startswith(action.kind, kind .. ".")
								)
							then
								apply_resolved_action(action, client, bufnr)
								applied = applied + 1
							end
						end
					end
				end

				local formatted = format_buffer(bufnr)
				if applied == 0 and not formatted then
					vim.notify("No auto-fix or formatter available for buffer", vim.log.levels.INFO)
				end
			end

			vim.api.nvim_create_user_command("LspAutoFix", function()
				autofix_buffer(0)
			end, { desc = "Auto-fix all issues, organize imports, and format buffer" })

			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
				callback = function(ev)
					local client = vim.lsp.get_client_by_id(ev.data.client_id)
					if client and client.name == "ruff" then
						-- Let pyright handle hover documentation without duplicate popups
						client.server_capabilities.hoverProvider = false
					end

					if client and client:supports_method("textDocument/formatting", ev.buf) then
						vim.api.nvim_create_autocmd("BufWritePre", {
							group = vim.api.nvim_create_augroup(
								"FormatOnSave_" .. ev.buf,
								{ clear = true }
							),
							buffer = ev.buf,
							callback = function()
								if vim.g.autoformat then
									format_buffer(ev.buf)
								end
							end,
						})
					end

					-- Buffer local mappings.
					-- See `:help vim.lsp.*`
					local opts = { buffer = ev.buf, silent = true }

					if client and client:supports_method("textDocument/hover", ev.buf) then
						opts.desc = "Hover Documentation"
						keymap.set("n", "K", vim.lsp.buf.hover, opts)
					end

					-- Code Actions & Auto-Fix
					opts.desc = "Code Action"
					keymap.set({ "n", "x" }, "<leader>ca", smart_code_action, opts)

					opts.desc = "Quick Fix Diagnostic"
					keymap.set({ "n", "x" }, "<leader>cq", quickfix_action, opts)

					opts.desc = "Auto Fix All & Format"
					keymap.set("n", "<leader>cA", function()
						autofix_buffer(ev.buf)
					end, opts)

					opts.desc = "Smart rename"
					keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)

					-- Diagnostics and location list
					opts.desc = "Show buffer diagnostics"
					keymap.set("n", "<leader>xb", function()
						vim.diagnostic.setloclist({
							open = true,
						})
					end, opts)

					opts.desc = "Open location list"
					keymap.set("n", "<leader>xo", "<cmd>lopen<CR>", opts)

					opts.desc = "Close location list"
					keymap.set("n", "<leader>xc", "<cmd>lclose<CR>", opts)

					opts.desc = "Restart LSP"
					keymap.set("n", "<leader>rs", ":LspRestart<CR>", opts)
				end,
			})

			-- Share completion & navigation capabilities across all enabled LSP servers
			vim.lsp.config("*", {
				capabilities = capabilities,
			})

			vim.lsp.config("lua_ls", {
				settings = {
					Lua = {
						hint = { enable = true },
					},
				},
			})

			vim.lsp.config("pyright", {})

			vim.lsp.config("ruff", {})

			vim.lsp.config("gopls", {
				settings = {
					gopls = {
						completeUnimported = true,
						usePlaceholders = true,
						analyses = {
							unusedparams = true,
						},
						hints = {
							assignVariableTypes = true,
							compositeLiteralFields = true,
							constantValues = true,
							functionTypeParameters = true,
							parameterNames = true,
							rangeVariableTypes = true,
						},
					},
				},
			})

			vim.lsp.config("clangd", {
				-- Doxygen comments use the normal C/C++ filetypes in Neovim 0.12.
				filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
				cmd = {
					"clangd",
					"--background-index",
					"--clang-tidy",
					"--compile-commands-dir=./build", -- 若不存在会自动回退查找当前与父目录
					"--query-driver=/usr/bin/gcc,/usr/bin/g++",
				},
			})

			vim.lsp.config("ts_ls", {
				settings = {
					typescript = {
						inlayHints = {
							includeInlayParameterNameHints = "literals",
							includeInlayFunctionLikeReturnTypeHints = true,
							includeInlayVariableTypeHints = false,
						},
					},
					javascript = {
						inlayHints = {
							includeInlayParameterNameHints = "literals",
							includeInlayFunctionLikeReturnTypeHints = true,
						},
					},
				},
			})

			vim.lsp.config("rust_analyzer", {
				root_markers = { "Cargo.toml", "rust-project.json", ".git" },
			})
		end,
	},
}

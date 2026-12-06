local parent_scoped_caps = {
	["local.definition.enum"] = true,
	["local.definition.field"] = true,
	["local.definition.function"] = true,
	["local.definition.macro"] = true,
	["local.definition.method"] = true,
	["local.definition.namespace"] = true,
	["local.definition.type"] = true,
}

local function has_lsp_method(method, buf)
	return #vim.lsp.get_clients({ bufnr = buf or 0, method = method }) > 0
end

local function goto_definition()
	if has_lsp_method("textDocument/definition") then
		return Snacks.picker.lsp_definitions()
	end

	local word = vim.fn.expand("<cword>")
	if word == "" then
		return
	end

	local buf = vim.api.nvim_get_current_buf()
	local ok, parser = pcall(vim.treesitter.get_parser, buf)
	if ok and parser then
		parser:parse(true)
		local query = vim.treesitter.query.get(parser:lang(), "locals")
		if query then
			local cursor = vim.api.nvim_win_get_cursor(0)
			local cur_row, cur_col = cursor[1] - 1, cursor[2]
			local fname = vim.api.nvim_buf_get_name(buf)

			local scopes = {}
			local defs = {}
			for _, tree in ipairs(parser:trees()) do
				for id, node, meta in query:iter_captures(tree:root(), buf) do
					local cap = query.captures[id]
					if cap == "local.scope" then
						scopes[node:id()] = node
					elseif
						cap:find("^local%.definition")
						and cap ~= "local.definition.associated"
					then
						if vim.treesitter.get_node_text(node, buf) == word then
							defs[#defs + 1] = { node = node, cap = cap, meta = meta or {} }
						end
					end
				end
			end

			local function find_enclosing_scope(node, want_parent)
				local cur = node:parent()
				local found = nil
				while cur do
					if scopes[cur:id()] then
						if not want_parent or found then
							return cur
						end
						found = cur
					end
					cur = cur:parent()
				end
				return found
			end

			local in_scope = {}
			local all_matches = {}
			for _, def in ipairs(defs) do
				local srow, scol, erow, ecol = def.node:range()
				local on_cursor = (srow == cur_row and scol <= cur_col and cur_col < ecol)
				if not on_cursor then
					local want_parent = parent_scoped_caps[def.cap] or false
					for k, v in pairs(def.meta) do
						if type(k) == "string" and k:find("%.scope$") and v == "parent" then
							want_parent = true
						end
					end
					local scope = find_enclosing_scope(def.node, want_parent)
					local entry = {
						srow = srow,
						scol = scol,
						erow = erow,
						ecol = ecol,
						scope_bytes = scope and scope:byte_length() or math.huge,
					}
					all_matches[#all_matches + 1] = entry
					if not scope or vim.treesitter.is_in_node_range(scope, cur_row, cur_col) then
						in_scope[#in_scope + 1] = entry
					end
				end
			end

			local candidates = #in_scope > 0 and in_scope or all_matches
			if #candidates > 0 then
				table.sort(candidates, function(a, b)
					if a.scope_bytes ~= b.scope_bytes then
						return a.scope_bytes < b.scope_bytes
					end
					if a.srow ~= b.srow then
						return a.srow < b.srow
					end
					return a.scol < b.scol
				end)

				local unique = {}
				local seen = {}
				for _, c in ipairs(candidates) do
					local key = c.srow .. ":" .. c.scol
					if not seen[key] then
						seen[key] = true
						unique[#unique + 1] = c
					end
				end

				if
					#unique == 1
					or (#in_scope > 0 and unique[1].scope_bytes < unique[2].scope_bytes)
				then
					local target = unique[1]
					vim.cmd("normal! m'")
					vim.api.nvim_win_set_cursor(0, { target.srow + 1, target.scol })
					return
				end

				local items = {}
				for _, u in ipairs(unique) do
					local line_text = vim.api.nvim_buf_get_lines(buf, u.srow, u.srow + 1, false)[1]
						or ""
					items[#items + 1] = {
						buf = buf,
						file = fname ~= "" and fname or nil,
						pos = { u.srow + 1, u.scol },
						end_pos = { u.erow + 1, u.ecol },
						line = line_text,
						text = (fname ~= "" and fname or "[Buffer]") .. " " .. line_text,
					}
				end
				return Snacks.picker.pick({
					title = "Definitions (" .. word .. ")",
					items = items,
					format = "file",
					auto_confirm = true,
					jump = { tagstack = true, reuse_win = true },
				})
			end
		end
	end

	local ok_tags, tags = pcall(vim.fn.taglist, "^" .. vim.pesc(word) .. "$")
	if ok_tags and tags and #tags > 0 then
		return Snacks.picker.tags({
			title = "Definitions (" .. word .. ")",
			search = "^" .. vim.pesc(word) .. "$",
			auto_confirm = true,
			jump = { tagstack = true, reuse_win = true },
		})
	end

	pcall(vim.cmd, "normal! gd")
end

local function goto_declaration()
	if has_lsp_method("textDocument/declaration") then
		return Snacks.picker.lsp_declarations()
	end
	pcall(vim.cmd, "normal! gD")
end

local function goto_references()
	if has_lsp_method("textDocument/references") then
		return Snacks.picker.lsp_references()
	end
	if vim.fn.executable("rg") == 1 then
		return Snacks.picker.grep_word()
	end
	local word = vim.fn.expand("<cword>")
	if word ~= "" then
		return Snacks.picker.lines({ search = word })
	end
end

local function document_symbols()
	if has_lsp_method("textDocument/documentSymbol") then
		return Snacks.picker.lsp_symbols()
	end
	return Snacks.picker.treesitter()
end

return {
	"folke/snacks.nvim",
	priority = 1000,
	lazy = false,
	---@type snacks.Config
	opts = {
		dashboard = {
			enabled = true,
			preset = {
				---@type snacks.dashboard.Item[]
				keys = {
					{
						icon = " ",
						key = "f",
						desc = "Find File",
						action = ":lua Snacks.dashboard.pick('files')",
					},
					{ icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
					{
						icon = " ",
						key = "g",
						desc = "Find Text",
						action = ":lua Snacks.dashboard.pick('live_grep')",
					},
					{
						icon = " ",
						key = "r",
						desc = "Recent Files",
						action = ":lua Snacks.dashboard.pick('oldfiles')",
					},
					{
						icon = " ",
						key = "c",
						desc = "Config",
						action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})",
					},
					{ icon = " ", key = "s", desc = "Restore Session", section = "session" },
					{
						icon = "󰒲 ",
						key = "l",
						desc = "Lazy",
						action = ":Lazy",
						enabled = package.loaded.lazy ~= nil,
					},
					{ icon = " ", key = "q", desc = "Quit", action = ":qa" },
				},
				header = [[
                                                                             
               ████ ██████           █████      ██                     
              ███████████             █████                             
              █████████ ███████████████████ ███   ███████████   
             █████████  ███    █████████████ █████ ██████████████   
            █████████ ██████████ █████████ █████ █████ ████ █████   
          ███████████ ███    ███ █████████ █████ █████ ████ █████  
         ██████  █████████████████████ ████ █████ █████ ████ ██████ 
]]
					.. "v"
					.. vim.version().major
					.. "."
					.. vim.version().minor
					.. "."
					.. vim.version().patch,
			},
			sections = {
				{ section = "header" },
				{
					section = "keys",
					indent = 1,
					padding = 1,
				},
				{
					section = "recent_files",
					icon = " ",
					title = "Recent Files",
					indent = 3,
					padding = 2,
				},
				{ section = "startup" },
			},
		},
		explorer = { enabled = true },
		indent = { enabled = true },
		input = { enabled = true },
		notifier = { enabled = true },
		picker = { enabled = true },
		quickfile = { enabled = true },
		scope = { enabled = true },
		scroll = { enabled = true },
		statuscolumn = { enabled = true },
		words = { enabled = true },
	},
	keys = {
		-- Top Pickers & Explorer
		{
			"<leader><space>",
			function()
				Snacks.picker.smart()
			end,
			desc = "Smart Find Files",
		},
		{
			"<leader>,",
			function()
				Snacks.picker.buffers()
			end,
			desc = "Buffers",
		},
		{
			"<leader>/",
			function()
				Snacks.picker.grep()
			end,
			desc = "Grep",
		},
		{
			"<leader>:",
			function()
				Snacks.picker.command_history()
			end,
			desc = "Command History",
		},
		{
			"<leader>e",
			function()
				Snacks.explorer()
			end,
			desc = "File Explorer",
		},
		-- find
		{
			"<leader>fb",
			function()
				Snacks.picker.buffers()
			end,
			desc = "Buffers",
		},
		{
			"<leader>fc",
			function()
				Snacks.picker.files({ cwd = vim.fn.stdpath("config") })
			end,
			desc = "Find Config File",
		},
		{
			"<leader>ff",
			function()
				Snacks.picker.files()
			end,
			desc = "Find Files",
		},
		{
			"<leader>fg",
			function()
				Snacks.picker.git_files()
			end,
			desc = "Find Git Files",
		},
		{
			"<leader>fp",
			function()
				Snacks.picker.projects()
			end,
			desc = "Projects",
		},
		{
			"<leader>fr",
			function()
				Snacks.picker.recent()
			end,
			desc = "Recent",
		},
		-- git
		{
			"<leader>gb",
			function()
				Snacks.picker.git_branches()
			end,
			desc = "Git Branches",
		},
		{
			"<leader>gl",
			function()
				Snacks.picker.git_log()
			end,
			desc = "Git Log",
		},
		{
			"<leader>gL",
			function()
				Snacks.picker.git_log_line()
			end,
			desc = "Git Log Line",
		},
		{
			"<leader>gs",
			function()
				Snacks.picker.git_status()
			end,
			desc = "Git Status",
		},
		{
			"<leader>gS",
			function()
				Snacks.picker.git_stash()
			end,
			desc = "Git Stash",
		},
		{
			"<leader>gd",
			function()
				Snacks.picker.git_diff()
			end,
			desc = "Git Diff (Hunks)",
		},
		{
			"<leader>gf",
			function()
				Snacks.picker.git_log_file()
			end,
			desc = "Git Log File",
		},
		-- Grep
		{
			"<leader>sB",
			function()
				Snacks.picker.grep_buffers()
			end,
			desc = "Grep Open Buffers",
		},
		{
			"<leader>sg",
			function()
				Snacks.picker.grep()
			end,
			desc = "Grep",
		},
		{
			"<leader>sw",
			function()
				Snacks.picker.grep_word()
			end,
			desc = "Visual selection or word",
			mode = { "n", "x" },
		},
		-- search
		{
			'<leader>s"',
			function()
				Snacks.picker.registers()
			end,
			desc = "Registers",
		},
		{
			"<leader>s/",
			function()
				Snacks.picker.search_history()
			end,
			desc = "Search History",
		},
		{
			"<leader>sa",
			function()
				Snacks.picker.autocmds()
			end,
			desc = "Autocmds",
		},
		{
			"<leader>sb",
			function()
				Snacks.picker.lines()
			end,
			desc = "Buffer Lines",
		},
		{
			"<leader>sc",
			function()
				Snacks.picker.command_history()
			end,
			desc = "Command History",
		},
		{
			"<leader>sC",
			function()
				Snacks.picker.commands()
			end,
			desc = "Commands",
		},
		{
			"<leader>sd",
			function()
				Snacks.picker.diagnostics()
			end,
			desc = "Diagnostics",
		},
		{
			"<leader>sD",
			function()
				Snacks.picker.diagnostics_buffer()
			end,
			desc = "Buffer Diagnostics",
		},
		{
			"<leader>sh",
			function()
				Snacks.picker.help()
			end,
			desc = "Help Pages",
		},
		{
			"<leader>sH",
			function()
				Snacks.picker.highlights()
			end,
			desc = "Highlights",
		},
		{
			"<leader>si",
			function()
				Snacks.picker.icons()
			end,
			desc = "Icons",
		},
		{
			"<leader>sj",
			function()
				Snacks.picker.jumps()
			end,
			desc = "Jumps",
		},
		{
			"<leader>sk",
			function()
				Snacks.picker.keymaps()
			end,
			desc = "Keymaps",
		},
		{
			"<leader>sl",
			function()
				Snacks.picker.loclist()
			end,
			desc = "Location List",
		},
		{
			"<leader>sm",
			function()
				Snacks.picker.marks()
			end,
			desc = "Marks",
		},
		{
			"<leader>sM",
			function()
				Snacks.picker.man()
			end,
			desc = "Man Pages",
		},
		{
			"<leader>sp",
			function()
				Snacks.picker.lazy()
			end,
			desc = "Search for Plugin Spec",
		},
		{
			"<leader>sq",
			function()
				Snacks.picker.qflist()
			end,
			desc = "Quickfix List",
		},
		{
			"<leader>sR",
			function()
				Snacks.picker.resume()
			end,
			desc = "Resume",
		},
		{
			"<leader>su",
			function()
				Snacks.picker.undo()
			end,
			desc = "Undo History",
		},
		{
			"<leader>uC",
			function()
				Snacks.picker.colorschemes()
			end,
			desc = "Colorschemes",
		},
		-- LSP & Symbol Navigation
		{
			"gd",
			goto_definition,
			desc = "Goto Definition",
		},
		{
			"<C-]>",
			goto_definition,
			desc = "Goto Definition",
		},
		{
			"gD",
			goto_declaration,
			desc = "Goto Declaration",
		},
		{
			"gR",
			goto_references,
			desc = "References",
		},
		{
			"grr",
			goto_references,
			desc = "References",
		},
		{
			"gI",
			function()
				Snacks.picker.lsp_implementations()
			end,
			desc = "Goto Implementation",
		},
		{
			"gri",
			function()
				Snacks.picker.lsp_implementations()
			end,
			desc = "Goto Implementation",
		},
		{
			"gy",
			function()
				Snacks.picker.lsp_type_definitions()
			end,
			desc = "Goto T[y]pe Definition",
		},
		{
			"grt",
			function()
				Snacks.picker.lsp_type_definitions()
			end,
			desc = "Goto T[y]pe Definition",
		},
		{
			"gai",
			function()
				Snacks.picker.lsp_incoming_calls()
			end,
			desc = "C[a]lls Incoming",
		},
		{
			"gao",
			function()
				Snacks.picker.lsp_outgoing_calls()
			end,
			desc = "C[a]lls Outgoing",
		},
		{
			"<leader>ci",
			function()
				Snacks.picker.lsp_incoming_calls()
			end,
			desc = "Incoming Calls",
		},
		{
			"<leader>co",
			function()
				Snacks.picker.lsp_outgoing_calls()
			end,
			desc = "Outgoing Calls",
		},
		{
			"gO",
			document_symbols,
			desc = "Document Symbols",
		},
		{
			"<leader>ss",
			document_symbols,
			desc = "Document Symbols (LSP/Treesitter)",
		},
		{
			"<leader>sS",
			function()
				Snacks.picker.lsp_workspace_symbols()
			end,
			desc = "LSP Workspace Symbols",
		},
		{
			"<leader>sT",
			function()
				Snacks.picker.treesitter()
			end,
			desc = "Treesitter Symbols",
		},
		-- Other
		{
			"<leader>z",
			function()
				Snacks.zen()
			end,
			desc = "Toggle Zen Mode",
		},
		{
			"<leader>Z",
			function()
				Snacks.zen.zoom()
			end,
			desc = "Toggle Zoom",
		},
		{
			"<leader>.",
			function()
				Snacks.scratch()
			end,
			desc = "Toggle Scratch Buffer",
		},
		{
			"<leader>S",
			function()
				Snacks.scratch.select()
			end,
			desc = "Select Scratch Buffer",
		},
		{
			"<leader>sn",
			function()
				Snacks.notifier.show_history()
			end,
			desc = "Notification History",
		},
		{
			"<leader>bd",
			function()
				Snacks.bufdelete()
			end,
			desc = "Delete Buffer",
		},
		{
			"<leader>cR",
			function()
				Snacks.rename.rename_file()
			end,
			desc = "Rename File",
		},
		{
			"<leader>gB",
			function()
				Snacks.gitbrowse()
			end,
			desc = "Git Browse",
			mode = { "n", "v" },
		},
		{
			"<leader>gg",
			function()
				Snacks.lazygit()
			end,
			desc = "Lazygit",
		},
		{
			"<leader>un",
			function()
				Snacks.notifier.hide()
			end,
			desc = "Dismiss All Notifications",
		},
		{
			"<c-/>",
			function()
				Snacks.terminal()
			end,
			desc = "Toggle Terminal",
		},
		{
			"<c-_>",
			function()
				Snacks.terminal()
			end,
			desc = "which_key_ignore",
		},
		{
			"]]",
			function()
				Snacks.words.jump(vim.v.count1)
			end,
			desc = "Next Reference",
			mode = { "n", "t" },
		},
		{
			"[[",
			function()
				Snacks.words.jump(-vim.v.count1)
			end,
			desc = "Prev Reference",
			mode = { "n", "t" },
		},
		{
			"<leader>N",
			desc = "Neovim News",
			function()
				Snacks.win({
					file = vim.api.nvim_get_runtime_file("doc/news.txt", false)[1],
					width = 0.6,
					height = 0.6,
					wo = {
						spell = false,
						wrap = false,
						signcolumn = "yes",
						statuscolumn = " ",
						conceallevel = 3,
					},
				})
			end,
		},
	},
	init = function()
		vim.api.nvim_create_autocmd("User", {
			pattern = "VeryLazy",
			callback = function()
				-- Setup some globals for debugging (lazy-loaded)
				_G.dd = function(...)
					Snacks.debug.inspect(...)
				end
				_G.bt = function()
					Snacks.debug.backtrace()
				end
				vim.print = _G.dd -- Override print to use snacks for `:=` command

				-- Create some toggle mappings
				Snacks.toggle.option("spell", { name = "Spelling" }):map("<leader>us")
				Snacks.toggle.option("wrap", { name = "Wrap" }):map("<leader>uw")
				Snacks.toggle.option("relativenumber", { name = "Relative Number" }):map("<leader>uL")
				Snacks.toggle.diagnostics():map("<leader>ud")
				Snacks.toggle.line_number():map("<leader>ul")
				Snacks.toggle
					.option(
						"conceallevel",
						{ off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2 }
					)
					:map("<leader>uc")
				Snacks.toggle.treesitter():map("<leader>uT")
				Snacks.toggle
					.option("background", { off = "light", on = "dark", name = "Dark Background" })
					:map("<leader>ub")
				Snacks.toggle.inlay_hints():map("<leader>uh")
				Snacks.toggle({
					name = "Auto Format on Save",
					get = function()
						return vim.g.autoformat ~= false
					end,
					set = function(state)
						vim.g.autoformat = state
					end,
				}):map("<leader>uf")
				Snacks.toggle({
					name = "Diagnostic Virtual Lines",
					get = function()
						return vim.diagnostic.config().virtual_lines ~= false
					end,
					set = function(state)
						vim.diagnostic.config({
							virtual_lines = state and { current_line = true } or false,
							virtual_text = {
								spacing = 4,
								source = "if_many",
								prefix = "●",
								current_line = state and false or nil,
							},
						})
					end,
				}):map("<leader>uv")
				Snacks.toggle.indent():map("<leader>ug")
				Snacks.toggle.dim():map("<leader>uD")
			end,
		})
	end,
}

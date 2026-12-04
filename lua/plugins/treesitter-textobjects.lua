return {
	"nvim-treesitter/nvim-treesitter-textobjects",
	branch = "main",
	event = { "BufReadPre", "BufNewFile" },
	dependencies = { "nvim-treesitter/nvim-treesitter" },
	init = function()
		-- Disable built-in ftplugin mappings to avoid shadowing textobject motions (e.g. ]m/[m in python/ruby/rust)
		vim.g.no_plugin_maps = true
	end,
	config = function()
		require("nvim-treesitter-textobjects").setup({
			select = { lookahead = true },
			move = { set_jumps = true },
		})

		local select = require("nvim-treesitter-textobjects.select")
		local selections = {
			["a="] = { "@assignment.outer", "Select outer part of an assignment" },
			["i="] = { "@assignment.inner", "Select inner part of an assignment" },
			["l="] = { "@assignment.lhs", "Select left hand side of an assignment" },
			["r="] = { "@assignment.rhs", "Select right hand side of an assignment" },
			["a:"] = { "@property.outer", "Select outer part of an object property" },
			["i:"] = { "@property.inner", "Select inner part of an object property" },
			["l:"] = { "@property.lhs", "Select left part of an object property" },
			["r:"] = { "@property.rhs", "Select right part of an object property" },
			["aa"] = { "@parameter.outer", "Select outer part of a parameter/argument" },
			["ia"] = { "@parameter.inner", "Select inner part of a parameter/argument" },
			["ai"] = { "@conditional.outer", "Select outer part of a conditional" },
			["ii"] = { "@conditional.inner", "Select inner part of a conditional" },
			["al"] = { "@loop.outer", "Select outer part of a loop" },
			["il"] = { "@loop.inner", "Select inner part of a loop" },
			["af"] = { "@call.outer", "Select outer part of a function call" },
			["if"] = { "@call.inner", "Select inner part of a function call" },
			["am"] = { "@function.outer", "Select outer part of a method/function definition" },
			["im"] = { "@function.inner", "Select inner part of a method/function definition" },
			["ac"] = { "@class.outer", "Select outer part of a class" },
			["ic"] = { "@class.inner", "Select inner part of a class" },
		}

		for lhs, spec in pairs(selections) do
			local query, desc = spec[1], spec[2]
			vim.keymap.set({ "x", "o" }, lhs, function()
				select.select_textobject(query, "textobjects")
			end, { desc = desc })
		end

		local swap = require("nvim-treesitter-textobjects.swap")
		local swaps = {
			["<leader>na"] = { true, "@parameter.inner", "Swap next parameter" },
			["<leader>n:"] = { true, "@property.outer", "Swap next property" },
			["<leader>nm"] = { true, "@function.outer", "Swap next function" },
			["<leader>pa"] = { false, "@parameter.inner", "Swap previous parameter" },
			["<leader>p:"] = { false, "@property.outer", "Swap previous property" },
			["<leader>pm"] = { false, "@function.outer", "Swap previous function" },
		}

		for lhs, spec in pairs(swaps) do
			local query, desc = spec[2], spec[3]
			local action = spec[1] and swap.swap_next or swap.swap_previous
			vim.keymap.set("n", lhs, function()
				action(query)
			end, { desc = desc })
		end

		local move = require("nvim-treesitter-textobjects.move")
		local moves = {
			["]f"] = { "goto_next_start", "@call.outer", "Next function call start" },
			["]m"] = { "goto_next_start", "@function.outer", "Next method/function def start" },
			["]c"] = { "goto_next_start", "@class.outer", "Next class start" },
			["]i"] = { "goto_next_start", "@conditional.outer", "Next conditional start" },
			["]l"] = { "goto_next_start", "@loop.outer", "Next loop start" },
			["]s"] = { "goto_next_start", "@local.scope", "Next scope", "locals" },
			["]z"] = { "goto_next_start", "@fold", "Next fold", "folds" },
			["]F"] = { "goto_next_end", "@call.outer", "Next function call end" },
			["]M"] = { "goto_next_end", "@function.outer", "Next method/function def end" },
			["]C"] = { "goto_next_end", "@class.outer", "Next class end" },
			["]I"] = { "goto_next_end", "@conditional.outer", "Next conditional end" },
			["]L"] = { "goto_next_end", "@loop.outer", "Next loop end" },
			["[f"] = { "goto_previous_start", "@call.outer", "Prev function call start" },
			["[m"] = { "goto_previous_start", "@function.outer", "Prev method/function def start" },
			["[c"] = { "goto_previous_start", "@class.outer", "Prev class start" },
			["[i"] = { "goto_previous_start", "@conditional.outer", "Prev conditional start" },
			["[l"] = { "goto_previous_start", "@loop.outer", "Prev loop start" },
			["[F"] = { "goto_previous_end", "@call.outer", "Prev function call end" },
			["[M"] = { "goto_previous_end", "@function.outer", "Prev method/function def end" },
			["[C"] = { "goto_previous_end", "@class.outer", "Prev class end" },
			["[I"] = { "goto_previous_end", "@conditional.outer", "Prev conditional end" },
			["[L"] = { "goto_previous_end", "@loop.outer", "Prev loop end" },
		}

		for lhs, spec in pairs(moves) do
			local method, query, desc, group = spec[1], spec[2], spec[3], spec[4]
			vim.keymap.set({ "n", "x", "o" }, lhs, function()
				move[method](query, group)
			end, { desc = desc })
		end

		local repeat_move = require("nvim-treesitter-textobjects.repeatable_move")
		vim.keymap.set(
			{ "n", "x", "o" },
			";",
			repeat_move.repeat_last_move_next,
			{ desc = "Repeat last move next" }
		)
		vim.keymap.set(
			{ "n", "x", "o" },
			",",
			repeat_move.repeat_last_move_previous,
			{ desc = "Repeat last move previous" }
		)
		vim.keymap.set(
			{ "n", "x", "o" },
			"f",
			repeat_move.builtin_f_expr,
			{ expr = true, desc = "Move to next char" }
		)
		vim.keymap.set(
			{ "n", "x", "o" },
			"F",
			repeat_move.builtin_F_expr,
			{ expr = true, desc = "Move to prev char" }
		)
		vim.keymap.set(
			{ "n", "x", "o" },
			"t",
			repeat_move.builtin_t_expr,
			{ expr = true, desc = "Move before next char" }
		)
		vim.keymap.set(
			{ "n", "x", "o" },
			"T",
			repeat_move.builtin_T_expr,
			{ expr = true, desc = "Move after prev char" }
		)
	end,
}

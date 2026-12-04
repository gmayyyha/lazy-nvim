return {
	{
		"folke/which-key.nvim",
		optional = true,
		opts = {
			spec = {
				{
					"<leader>a",
					group = "codecompanion",
					icon = { icon = " ", color = "azure" },
					mode = { "n", "v" },
				},
			},
		},
	},
	{
		"olimorris/codecompanion.nvim",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-treesitter/nvim-treesitter",
			"j-hui/fidget.nvim",
			{
				"MeanderingProgrammer/render-markdown.nvim",
				ft = { "markdown", "codecompanion" },
			},
		},
		cmd = {
			"CodeCompanion",
			"CodeCompanionChat",
			"CodeCompanionActions",
			"CodeCompanionAdd",
			"CodeCompanionLoad",
			"CodeCompanionHistory",
			"CodeCompanionSummaries",
		},
		keys = {
			{
				"<leader>aa",
				"<cmd>CodeCompanionActions<CR>",
				mode = { "n", "v" },
				desc = "Action palette",
			},
			{ "<leader>ac", "<cmd>CodeCompanionChat<CR>", mode = { "n", "v" }, desc = "New chat" },
			{ "<leader>ad", "<cmd>CodeCompanion /doc<CR>", mode = "v", desc = "Add documentation" },
			{ "<leader>ae", "<cmd>CodeCompanionChat Add<CR>", mode = "v", desc = "Add selection to chat" },
			{ "<leader>af", "<cmd>CodeCompanion /fix<CR>", mode = "v", desc = "Fix selection" },
			{
				"<leader>ag",
				"<cmd>CodeCompanion /scommit<CR>",
				mode = { "n", "v" },
				desc = "Commit message",
			},
			{ "<leader>ah", "<cmd>CodeCompanionHistory<CR>", desc = "Chat history" },
			{ "<leader>ai", "<cmd>CodeCompanion /agent<CR>", mode = { "n", "v" }, desc = "Agent prompt" },
			{
				"<leader>al",
				"<cmd>CodeCompanion /lsp<CR>",
				mode = { "n", "v" },
				desc = "Explain LSP diagnostics",
			},
			{ "<leader>ao", "<cmd>CodeCompanion /optimize<CR>", mode = "v", desc = "Optimize selection" },
			{ "<leader>ap", "<cmd>CodeCompanion /pr<CR>", desc = "Pull request" },
			{
				"<leader>as",
				"<cmd>CodeCompanion /spell<CR>",
				mode = { "n", "v" },
				desc = "Correct grammar",
			},
			{ "<leader>at", "<cmd>CodeCompanionChat Toggle<CR>", desc = "Toggle chat" },
		},
		init = function()
			vim.cmd([[cab cc CodeCompanion]])
			require("plugins.codecompanion.utils.spinner"):init()
		end,
		config = true,
	},
}

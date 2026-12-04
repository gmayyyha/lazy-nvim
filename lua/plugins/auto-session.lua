return {
	"rmagatti/auto-session",

	config = function()
		local auto_session = require("auto-session")

		auto_session.setup({
			auto_restore = false,
			suppressed_dirs = {
				"~/",
				"~/Dev/",
				"~/Downloads",
				"~/Documents",
				"~/Desktop/",
			},
		})

		local keymap = vim.keymap

		keymap.set("n", "<leader>qr", "<cmd>SessionRestore<CR>", { desc = "Restore session for cwd" })
		keymap.set(
			"n",
			"<leader>qs",
			"<cmd>SessionSave<CR>",
			{ desc = "Save session for auto session to root dir" }
		)
	end,
}

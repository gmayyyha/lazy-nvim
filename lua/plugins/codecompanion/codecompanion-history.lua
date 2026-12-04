return {
	"olimorris/codecompanion.nvim",
	dependencies = { "ravitemer/codecompanion-history.nvim" },
	opts = {
		extensions = {
			history = {
				enabled = true,
				opts = {
					auto_generate_title = false,
					picker = "snacks",
				},
			},
		},
	},
}

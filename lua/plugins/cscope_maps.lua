return {
	"dhananjaylatkar/cscope_maps.nvim",
	dependencies = {
		"folke/which-key.nvim", -- optional [for whichkey hints]
		"ibhagwan/fzf-lua", -- optional [for picker="fzf-lua"]
		"nvim-tree/nvim-web-devicons", -- optional [for devicons in telescope or fzf]
	},
	opts = {
		prefix = "<leader>C",
		cscope = {
			picker = "snacks",
			skip_picker_for_single_result = true,
		},
	},
}

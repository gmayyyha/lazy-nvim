return {
	"dhananjaylatkar/cscope_maps.nvim",
	dependencies = {
		"folke/which-key.nvim", -- optional [for whichkey hints]
		"ibhagwan/fzf-lua", -- optional [for picker="fzf-lua"]
		"nvim-tree/nvim-web-devicons", -- optional [for devicons in telescope or fzf]
	},
	opts = {
		disable_maps = true,
		cscope = {
			picker = "snacks",
			skip_picker_for_single_result = true,
			tag = { keymap = false },
		},
	},
	config = function(_, opts)
		require("cscope_maps").setup(opts)

		local descriptions = require("cscope_maps.utils.helper").sym_map
		local operations = {
			s = "s",
			g = "g",
			c = "c",
			t = "t",
			e = "e",
			F = "f",
			I = "i",
			d = "d",
			["="] = "a",
		}
		for key, operation in pairs(operations) do
			vim.keymap.set(
				{ "n", "v" },
				"<leader>c" .. key,
				"<cmd>CsPrompt " .. operation .. "<cr>",
				{ desc = "Cscope: " .. descriptions[operation] }
			)
		end
		vim.keymap.set({ "n", "v" }, "<leader>cb", "<cmd>Cs db build<cr>", { desc = "Cscope: Build database" })
	end,
}

return {
	{
		"folke/tokyonight.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			style = "night",
		},
		config = function(_, opts)
			require("tokyonight").setup(opts)
			vim.cmd("colorscheme tokyonight")
		end,
	},

	{
		"f-person/auto-dark-mode.nvim",
		lazy = false,
		priority = 1001,
		config = function()
			local function refresh_theme(mode)
				vim.api.nvim_set_option_value("background", mode, {})
				vim.cmd("colorscheme tokyonight")
			end

			require("auto-dark-mode").setup({
				update_interval = 1000,
				set_dark_mode = function()
					refresh_theme("dark")
				end,
				set_light_mode = function()
					refresh_theme("light")
				end,
			})
		end,
	},
}

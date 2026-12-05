return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			local treesitter = require("nvim-treesitter")

			treesitter.install({
				"bash",
				"c",
				"c_sharp",
				"cmake",
				"cpp",
				"css",
				"dockerfile",
				"go",
				"gotmpl",
				"html",
				"java",
				"javascript",
				"json",
				"kotlin",
				"lua",
				"luadoc",
				"make",
				"markdown",
				"markdown_inline",
				"php",
				"python",
				"query",
				"regex",
				"ruby",
				"rust",
				"sql",
				"toml",
				"tsx",
				"typescript",
				"vim",
				"vimdoc",
				"xml",
				"yaml",
				"zig",
			})

			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("Treesitter", { clear = true }),
				callback = function(event)
					local lang = vim.treesitter.language.get_lang(event.match)
					if not lang then
						return
					end

					-- A parser may not be installed yet during the first startup.
					local ok, loaded = pcall(vim.treesitter.language.add, lang)
					if not ok or not loaded then
						return
					end

					pcall(vim.treesitter.start, event.buf, lang)

					if vim.treesitter.query.get(lang, "indents") then
						vim.bo[event.buf].indentexpr =
							"v:lua.require'nvim-treesitter'.indentexpr()"
					end
				end,
			})
		end,
	},
	{
		"windwp/nvim-ts-autotag",
		event = { "BufReadPre", "BufNewFile" },
		opts = {},
	},
}

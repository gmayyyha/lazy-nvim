vim.g.netrw_liststyle = 3

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

local opt = vim.opt

opt.mouse = "a"

opt.relativenumber = true
opt.number = true

opt.title = true
opt.updatetime = 500 -- Update current-line diagnostics promptly via CursorHold

-- tabs & indentation
opt.smartindent = true
opt.breakindent = true -- indent wrapped lines
opt.list = true -- list mode

opt.undofile = true

-- Preserve buffer-local filetype and highlighting options across sessions.
opt.sessionoptions:append("localoptions")

-- Register compound filetypes used by gopls, marksman, and yamlls.
vim.filetype.add({
	extension = {
		gohtmltmpl = "gotmpl",
		gotexttmpl = "gotmpl",
		gotmpl = "gotmpl",
		mdx = "markdown.mdx",
	},
	filename = {
		[".gitlab-ci.yaml"] = "yaml.gitlab",
		[".gitlab-ci.yml"] = "yaml.gitlab",
		["compose.yaml"] = "yaml.docker-compose",
		["compose.yml"] = "yaml.docker-compose",
		["docker-compose.yaml"] = "yaml.docker-compose",
		["docker-compose.yml"] = "yaml.docker-compose",
	},
	pattern = {
		[".*/charts?/.*/values%.ya?ml"] = "yaml.helm-values",
	},
})

opt.wrap = false

-- search settings
opt.ignorecase = true -- ignore case when searching
opt.smartcase = true -- if you include mixed case in your search, assumes you want case-sensitive

opt.cursorline = true
opt.guicursor = "n-v-c:block-Cursor"

-- turn on termguicolors for tokyonight colorscheme to work
-- (have to use iterm2 or any other true color terminal)
opt.termguicolors = true
opt.signcolumn = "yes" -- show sign column so that text doesn't shift

-- clipboard
opt.clipboard = vim.env.SSH_TTY and "" or "unnamedplus" -- Sync with system clipboard

-- split windows
opt.splitright = true -- split vertical window to the right
opt.splitbelow = true -- split horizontal window to the bottom

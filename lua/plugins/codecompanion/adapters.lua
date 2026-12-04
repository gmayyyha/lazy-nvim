--- Local OpenAI-compatible server.
local function local_openai_api_key()
	if vim.env.LOCAL_OPENAI_API_KEY then
		return vim.env.LOCAL_OPENAI_API_KEY
	end

	local env_file = vim.fn.stdpath("config") .. "/.env"
	if vim.fn.filereadable(env_file) == 0 then
		return nil
	end

	for _, line in ipairs(vim.fn.readfile(env_file)) do
		local key = line:match("^LOCAL_OPENAI_API_KEY%s*=%s*(.+)$")
		if key then
			return key
		end
	end
end

local function local_openai_fn()
	return require("codecompanion.adapters").extend("openai_compatible", {
		name = "local_openai",
		formatted_name = "Local OpenAI",
		env = {
			url = "http://127.0.0.1:18789/v1",
			chat_url = "/chat/completions",
			models_endpoint = "/models",
			api_key = local_openai_api_key,
		},
		schema = {
			model = {
				default = "jev/auto",
				choices = { "jev/auto" },
			},
		},
	})
end

--- Anthropic config for CodeCompanion.
local anthropic_fn = function()
	local anthropic_config = {
		env = {
			api_key = function()
				return os.getenv("ANTHROPIC_KEY")
			end,
		},
	}
	return require("codecompanion.adapters").extend("anthropic", anthropic_config)
end

--- OpenAI config for CodeCompanion.
local openai_fn = function()
	local openai_config = {
		env = { api_key = "cmd:op read op://Personal/OpenAI/tokens/neovim --no-newline" },
	}
	return require("codecompanion.adapters").extend("openai", openai_config)
end

--- Gemini config for CodeCompanion.
local gemini_fn = function()
	local gemini_config = {
		env = {
			api_key = function()
				return os.getenv("GEMINI_API_KEY")
			end,
		},
		schema = {
			model = {
				default = "gemini-3.1-flash-lite",
			},
		},
	}
	return require("codecompanion.adapters").extend("gemini", gemini_config)
end

--- Deepseek config for CodeCompanion
local deepseek_fn = function()
	return require("codecompanion.adapters").extend("openai_compatible", {
		name = "deepseek",
		env = {
			url = "https://api.deepseek.com",
			api_key = function()
				return os.getenv("DEEPSEEK_KEY")
			end,
		},
	})
end

--- Ollama config for CodeCompanion.
local ollama_fn = function()
	return require("codecompanion.adapters").extend("ollama", {
		schema = {
			model = {
				default = "llama3.1:8b",
				-- default = "codellama:7b",
			},
			num_ctx = {
				default = 16384,
			},
			num_predict = {
				default = -1,
			},
		},
	})
end

local supported_adapters = {
	http = {
		local_openai = local_openai_fn,
		anthropic = anthropic_fn,
		openai = openai_fn,
		gemini = gemini_fn,
		deepseek = deepseek_fn,
		ollama = ollama_fn,
	},
	acp = {
		gemini_cli = function()
			return require("codecompanion.adapters").extend("gemini_cli", {
				defaults = {
					-- auth_method = "gemini-api-key", -- "oauth-personal" | "gemini-api-key" | "vertex-ai"
					auth_method = "oauth-personal",
					-- auth_method = "vertex-ai",
				},
			})
		end,
	},
}

return {
	"olimorris/codecompanion.nvim",
	opts = {
		adapters = supported_adapters,
		interactions = {
			chat = {
				adapter = "local_openai",

				slash_commands = {
					["buffer"] = {
						opts = {
							provider = "snacks", -- default|telescope|mini_pick|fzf_lua
						},
					},

					["file"] = {
						opts = {
							provider = "snacks", -- default|telescope|mini_pick|fzf_lua
						},
					},

					["help"] = {
						opts = {
							provider = "snacks", -- telescope|mini_pick|fzf_lua
						},
					},

					["symbols"] = {
						opts = {
							provider = "snacks", -- default|telescope|mini_pick|fzf_lua
						},
					},
				},
			},
			inline = { adapter = "local_openai" },
			cmd = { adapter = "local_openai" },
		},
	},
}

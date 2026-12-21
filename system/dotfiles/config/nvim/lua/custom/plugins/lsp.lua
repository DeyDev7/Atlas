-- LSP configuration, Mason-managed.
--
-- Neovim >= 0.11 / nvim-lspconfig v3: the old `require("lspconfig")[server].setup()`
-- framework is gone. Configure servers with `vim.lsp.config` and start them with
-- `vim.lsp.enable` (see :help lspconfig-nvim-0.11).
--
-- clangd needs a `compile_commands.json` (or `.clangd`) for full C/C++ support;
-- `gopls` needs `go.mod`/`go.work`, `rust_analyzer` needs `Cargo.toml`.

return {
	{
		"williamboman/mason.nvim",
		build = ":MasonUpdate",
		opts = {},
	},
	{
		"williamboman/mason-lspconfig.nvim",
		dependencies = { "williamboman/mason.nvim" },
		opts = {
			ensure_installed = {
				"lua_ls",
				"pyright",
				"bashls",
				"jsonls",
				"yamlls",
				"gopls",
				"clangd",
				"rust_analyzer",
			},
		},
	},
	{
		-- Formatters/linters that are not LSP servers (ruff, clang-format, goimports, ...).
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		dependencies = { "williamboman/mason.nvim" },
		opts = {
			ensure_installed = {
				"stylua",
				"ruff",
				"clang-format",
				"markdownlint",
			},
			run_on_start = true,
		},
	},
	{
		"neovim/nvim-lspconfig",
		dependencies = { "williamboman/mason-lspconfig.nvim", "hrsh7th/cmp-nvim-lsp" },
		config = function()
			local capabilities = require("cmp_nvim_lsp").default_capabilities()

			-- Pick the interpreter for a Python project: an activated/selected venv wins,
			-- otherwise a local .venv/venv/env. This makes pyright correct even when it
			-- starts after venv-selector auto-activated a cached environment.
			local function detect_python(root)
				local venv = vim.env.VIRTUAL_ENV
				if venv and venv ~= "" and vim.uv.fs_stat(venv .. "/bin/python") then
					return venv .. "/bin/python"
				end
				for _, name in ipairs({ ".venv", "venv", "env" }) do
					local python = vim.fs.joinpath(root, name, "bin", "python")
					if vim.uv.fs_stat(python) then
						return python
					end
				end
			end

			-- Applied to every server, then merged with each server's own settings.
			vim.lsp.config("*", { capabilities = capabilities })

			local servers = {
				lua_ls = {
					settings = {
						Lua = {
							diagnostics = { globals = { "vim" } },
							workspace = { checkThirdParty = false },
						},
					},
				},
				pyright = {
					before_init = function(_, config)
						-- An explicitly configured interpreter (venv-selector, project settings,
						-- vim.lsp.config) always wins; only fill in a sensible default.
						local configured = config.settings and config.settings.python
						if configured and configured.pythonPath then
							return
						end
						local root = (type(config.root_dir) == "string" and config.root_dir) or vim.fn.getcwd()
						local python = detect_python(root)
						if not python then
							return
						end
						local venv_dir = vim.fs.dirname(vim.fs.dirname(python))
						config.settings = vim.tbl_deep_extend("force", config.settings or {}, {
							python = {
								pythonPath = python,
								venvPath = vim.fs.dirname(venv_dir),
								venv = vim.fs.basename(venv_dir),
							},
						})
					end,
				},
				bashls = {},
				jsonls = {},
				yamlls = {},
				gopls = {
					settings = {
						gopls = { usePlaceholders = true },
					},
				},
				clangd = {},
				rust_analyzer = {},
				-- Ruff is also installed as a formatter tool; mason-lspconfig auto-enables the
				-- LSP too. Listing it keeps its config explicit (pyright + ruff for Python).
				ruff = {},
			}

			for server_name, server_opts in pairs(servers) do
				vim.lsp.config(server_name, server_opts)
				vim.lsp.enable(server_name)
			end

			vim.diagnostic.config({
				virtual_text = true,
				signs = true,
				underline = true,
				update_in_insert = false,
				severity_sort = true,
			})

			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
				callback = function(args)
					local bufnr = args.buf
					local opts = { buffer = bufnr, silent = true }

					vim.keymap.set("n", "gd", vim.lsp.buf.definition, vim.tbl_extend("force", opts, { desc = "Go to definition" }))
					vim.keymap.set("n", "gD", vim.lsp.buf.declaration, vim.tbl_extend("force", opts, { desc = "Go to declaration" }))
					vim.keymap.set("n", "K", vim.lsp.buf.hover, vim.tbl_extend("force", opts, { desc = "Hover documentation" }))
					vim.keymap.set("n", "gi", vim.lsp.buf.implementation, vim.tbl_extend("force", opts, { desc = "Go to implementation" }))
					vim.keymap.set("n", "gr", vim.lsp.buf.references, vim.tbl_extend("force", opts, { desc = "List references" }))
					vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, vim.tbl_extend("force", opts, { desc = "Code actions" }))
					vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, vim.tbl_extend("force", opts, { desc = "Rename symbol" }))
				end,
			})
		end,
	},
	{
		"hrsh7th/nvim-cmp",
		event = "InsertEnter",
		dependencies = {
			"hrsh7th/cmp-nvim-lsp",
			"hrsh7th/cmp-buffer",
			"hrsh7th/cmp-path",
			"L3MON4D3/LuaSnip",
			"saadparwaiz1/cmp_luasnip",
		},
		config = function()
			local cmp = require("cmp")
			local luasnip = require("luasnip")

			cmp.setup({
				snippet = {
					expand = function(args)
						luasnip.lsp_expand(args.body)
					end,
				},
				mapping = cmp.mapping.preset.insert({
					["<C-Space>"] = cmp.mapping.complete(),
					["<CR>"] = cmp.mapping.confirm({ select = true }),
					["<Tab>"] = cmp.mapping(function(fallback)
						if cmp.visible() then
							cmp.select_next_item()
						elseif luasnip.expand_or_jumpable() then
							luasnip.expand_or_jump()
						else
							fallback()
						end
					end, { "i", "s" }),
					["<S-Tab>"] = cmp.mapping(function(fallback)
						if cmp.visible() then
							cmp.select_prev_item()
						elseif luasnip.jumpable(-1) then
							luasnip.jump(-1)
						else
							fallback()
						end
					end, { "i", "s" }),
				}),
				sources = cmp.config.sources({
					{ name = "nvim_lsp" },
					{ name = "luasnip" },
					{
						name = "buffer",
						-- Avoid scanning very large buffers on every keystroke.
						option = {
							get_bufnrs = function()
								return vim.tbl_filter(function(buf)
									return vim.api.nvim_buf_is_loaded(buf) and vim.api.nvim_buf_line_count(buf) < 5000
								end, vim.api.nvim_list_bufs())
							end,
						},
					},
					{ name = "path" },
				}),
				performance = { max_view_entries = 50 },
			})
		end,
	},
	{
		-- Replacement for neodev.nvim (EOL, and it depends on the removed
		-- `require("lspconfig")` framework). lazydev is folke's official successor.
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
			},
		},
		dependencies = {
			{ "Bilal2453/luvit-meta", lazy = true },
		},
	},
}

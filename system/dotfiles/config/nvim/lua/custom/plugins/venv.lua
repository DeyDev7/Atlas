-- Per-project Python virtual environments. The picker lists venvs under the project
-- (including `.venv`), and the plugin extends pyright/ruff LSP config + VIRTUAL_ENV.
-- The selection is cached per workspace and re-applied when Python files are opened.
return {
	"linux-cultist/venv-selector.nvim",
	dependencies = { "ibhagwan/fzf-lua" },
	ft = "python",
	cmd = { "VenvSelect", "VenvSelectCache", "VenvSelectLog" },
	keys = {
		{ "<leader>cv", "<cmd>VenvSelect<cr>", desc = "[C]ode select [V]env" },
	},
	opts = {
		options = {
			picker = "fzf-lua",
			enable_cached_venvs = true,
			cached_venv_automatic_activation = true,
			notify_user_on_venv_activation = true,
		},
	},
}

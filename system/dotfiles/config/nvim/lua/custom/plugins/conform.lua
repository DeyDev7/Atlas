-- Formatting via external tools managed by Mason (see lsp.lua), with LSP formatting
-- as a fallback. Runs on save, and on demand with <leader>cf.
return {
	"stevearc/conform.nvim",
	event = { "BufWritePre" },
	cmd = { "ConformInfo" },
	keys = {
		{
			"<leader>cf",
			function()
				require("conform").format({ async = true, lsp_format = "fallback" })
			end,
			desc = "[C]ode [F]ormat",
		},
	},
	opts = {
		formatters_by_ft = {
			lua = { "stylua" },
			python = { "ruff_organize_imports", "ruff_format" },
			go = { "gofmt" },
			rust = { "rustfmt" },
			c = { "clang-format" },
			cpp = { "clang-format" },
		},
		-- Skip very large generated files; formatting them is slow and rarely useful.
		format_on_save = function(bufnr)
			if vim.api.nvim_buf_line_count(bufnr) > 10000 then
				return nil
			end
			return { timeout_ms = 1500, lsp_format = "fallback" }
		end,
	},
}

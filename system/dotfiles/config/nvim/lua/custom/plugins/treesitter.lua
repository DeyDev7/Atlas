-- Treesitter: syntax highlighting for the languages in use (no folding, see below).
-- The `main` branch needs Neovim >= 0.12 and the `tree-sitter` CLI, both present here.
-- Parsers are installed to `stdpath("data")/site` and reused by every Neovim instance.
return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false,
	build = ":TSUpdate",
	config = function()
		require("nvim-treesitter").setup({})

		-- Async; no-op once installed. Run `:TSUpdate` to refresh parsers/queries.
		require("nvim-treesitter").install({
			"bash",
			"c",
			"cpp",
			"diff",
			"dockerfile",
			"gitcommit",
			"go",
			"json",
			"lua",
			"make",
			"markdown",
			"markdown_inline",
			"python",
			"query",
			"regex",
			"rust",
			"toml",
			"vim",
			"vimdoc",
			"yaml",
		})

		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
			callback = function(args)
				-- Missing parser for this filetype: fall back to legacy syntax silently.
				-- Highlighting only: folding is deliberately not enabled (see CHANGELOG
				-- Phase 8). Fold manually with `zf`, or `zR`/`zM` for all/none.
				pcall(vim.treesitter.start, args.buf)
			end,
		})
	end,
}

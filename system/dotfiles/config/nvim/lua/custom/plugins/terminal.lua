-- Terminal management. Replaces betterTerm.nvim, whose options were silently ignored.
return {
	"akinsho/toggleterm.nvim",
	version = "*",
	cmd = { "ToggleTerm" },
	keys = {
		{ "<C-\\>", "<cmd>ToggleTerm<CR>", desc = "Toggle terminal", mode = { "n", "t" } },
		{ "<leader>tt", "<cmd>ToggleTerm direction=float<CR>", desc = "Toggle floating terminal" },
		{ "<leader>th", "<cmd>ToggleTerm direction=horizontal<CR>", desc = "Toggle horizontal terminal" },
	},
	opts = {
		size = 12,
		direction = "horizontal",
		start_in_insert = true,
		persist_size = true,
		close_on_exit = true,
		shade_terminals = true,
		open_mapping = nil, -- mapped above so which-key can describe it
	},
}

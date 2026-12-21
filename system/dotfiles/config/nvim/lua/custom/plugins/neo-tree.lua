-- Neo-tree is a Neovim plugin to browse the file system
-- https://github.com/nvim-neo-tree/neo-tree.nvim

return {
	"nvim-neo-tree/neo-tree.nvim",
	version = "*",
	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-tree/nvim-web-devicons", -- not strictly required, but recommended
		"MunifTanjim/nui.nvim",
	},
	lazy = true,
	cmd = { "Neotree" },
	keys = {
		{ "\\", ":Neotree reveal<CR>", desc = "Reveal current file in Neo-tree", silent = true },
		{ "<leader>e", "<cmd>Neotree toggle<CR>", desc = "Toggle file explorer", silent = true },
		{ "<leader>o", "<cmd>Neotree focus<CR>", desc = "Focus file explorer", silent = true },
	},
	opts = {
		filesystem = {
			window = {
				mappings = {
					["\\"] = "close_window",
				},
			},
		},
	},
}

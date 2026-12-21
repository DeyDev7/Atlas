-- Fuzzy finding over files, grep, buffers and diagnostics (needs `fzf` + `rg` in PATH).
return {
	"ibhagwan/fzf-lua",
	cmd = "FzfLua",
	keys = {
		{ "<leader><leader>", function() require("fzf-lua").files() end, desc = "Find files" },
		{ "<leader>sf", function() require("fzf-lua").files() end, desc = "[S]earch [F]iles" },
		{ "<leader>sg", function() require("fzf-lua").live_grep() end, desc = "[S]earch by [G]rep" },
		{ "<leader>sw", function() require("fzf-lua").grep_cword() end, desc = "[S]earch current [W]ord" },
		{ "<leader>sb", function() require("fzf-lua").buffers() end, desc = "[S]earch [B]uffers" },
		{
			"<leader>sd",
			function() require("fzf-lua").diagnostics_workspace() end,
			desc = "[S]earch [D]iagnostics",
		},
		{ "<leader>sh", function() require("fzf-lua").help_tags() end, desc = "[S]earch [H]elp" },
		{ "<leader>sk", function() require("fzf-lua").keymaps() end, desc = "[S]earch [K]eymaps" },
		{ "<leader>sr", function() require("fzf-lua").resume() end, desc = "[S]earch [R]esume" },
	},
	opts = {
		winopts = { height = 0.85, width = 0.85 },
	},
}

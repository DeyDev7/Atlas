return {
	{
		"EdenEast/nightfox.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("nightfox").setup({
				options = {
					transparent = true,
				},
			})
			-- Nord palette shipped by nightfox (other options: nightfox, dayfox,
			-- dawnfox, duskfox, carbonfox, terafox). See :help nightfox.
			vim.cmd("colorscheme nordfox")
		end,
	},
}

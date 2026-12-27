return {
  "nvim-telescope/telescope.nvim",
  version = "*",
  cmd = "Telescope",
  keys = {
    { "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "Find files" },
    { "<leader>fw", "<cmd>Telescope live_grep<CR>", desc = "Find string in cwd" },
    { "<leader>fc", "<cmd>Telescope grep_string<CR>", desc = "Find string under cursor in cwd" },
  },
  dependencies = {
    "nvim-lua/plenary.nvim",
    { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
    "nvim-tree/nvim-web-devicons",
  },
  config = function()
    local telescope = require("telescope")
    local actions = require("telescope.actions")
    local defaults = {
      file_ignore_patterns = {
        "node_modules/",
        "vendor/",
        "^build/",
        "/build/",
        "^%.git/",
      },
      path_display = { "smart" },
      mappings = {
        i = {
          ["<C-k>"] = actions.move_selection_previous,
          ["<C-j>"] = actions.move_selection_next,
          ["<C-q>"] = actions.send_selected_to_qflist + actions.open_qflist,
          ["<C-t>"] = require("trouble.sources.telescope").open,
        },
      },
    }

    telescope.setup({
      defaults = defaults,
    })

    pcall(telescope.load_extension, "fzf")
  end,
}

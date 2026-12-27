return {
  "theHamsta/nvim-dap-virtual-text",
  lazy = true,

  config = function()
    require("nvim-dap-virtual-text").setup({
      enabled = true,
      highlight_changed_variables = true,
      show_stop_reason = true,
    })
  end,
}

return {
  "rcarriga/nvim-dap-ui",
  dependencies = { "nvim-neotest/nvim-nio" },
  keys = {
    {
      "<leader>du",
      function()
        require("dapui").toggle()
      end,
      desc = "Toggle DAP UI",
    },
    {
      "<leader>dw",
      function()
        local expr = vim.fn.input("Watch expression: ")
        if expr ~= "" then
          require("dapui").elements.watches.add(expr)
        end
      end,
      desc = "Add watch",
    },
    {
      "<leader>dW",
      function()
        local watches = require("dapui").elements.watches
        if #watches.get() > 0 then
          watches.remove(#watches.get())
        end
      end,
      desc = "Remove last watch",
    },
    {
      "<leader>dC",
      function()
        local watches = require("dapui").elements.watches
        for index = #watches.get(), 1, -1 do
          watches.remove(index)
        end
      end,
      desc = "Clear watches",
    },
  },

  config = function()
    local dap = require("dap")
    local dapui = require("dapui")

    dapui.setup({
      layouts = {
        {
          elements = {
            "scopes",
            "breakpoints",
            "stacks",
            "watches",
          },
          size = 40,
          position = "left",
        },
      },
      controls = { enabled = false },
    })

    dap.listeners.after.event_initialized["dapui_config"] = function()
      dapui.open()
    end

    dap.listeners.before.event_terminated["dapui_config"] = function()
      dapui.close()
    end

    dap.listeners.before.event_exited["dapui_config"] = function()
      dapui.close()
    end
  end,
}

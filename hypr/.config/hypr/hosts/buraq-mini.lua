hl.monitor({ output = "eDP-1", mode = "1366x768@60", position = "0x0", scale = 1 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- Integrated graphics on a small panel
hl.config({
  general = { gaps_in = 4, gaps_out = 8 },
  decoration = {
    blur = { passes = 2 },
    shadow = { enabled = false },
  },
})

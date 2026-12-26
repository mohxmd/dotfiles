hl.config({
  input = {
    kb_layout = "us",
    numlock_by_default = true,
    follow_mouse = 1,
    mouse_refocus = false,
    sensitivity = 0,

    touchpad = {
      natural_scroll = false,
      disable_while_typing = false,
    },
  },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

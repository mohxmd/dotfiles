-- colors.lua is written by matugen and missing on a fresh install
local ok, colors = pcall(require, "colors")
if not ok then
  colors = { primary = "rgba(c6c6c7ff)", on_primary = "rgba(303031ff)" }
end

hl.config({
  general = {
    gaps_in = 10,
    gaps_out = 20,
    border_size = 2,
    col = {
      active_border = { colors = { colors.primary, colors.on_primary }, angle = 90 },
      inactive_border = colors.on_primary,
    },
    layout = "dwindle",
    resize_on_border = true,
  },

  decoration = {
    rounding = 10,
    inactive_opacity = 0.9,

    blur = {
      enabled = true,
      size = 4,
      passes = 4,
      xray = true,
    },

    shadow = {
      enabled = true,
      range = 32,
      render_power = 2,
      color = "rgba(00000050)",
    },
  },

  dwindle = {
    preserve_split = true,
  },

  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    on_focus_under_fullscreen = 1,
    allow_session_lock_restore = true,
  },

  binds = {
    allow_workspace_cycles = true,
  },
})

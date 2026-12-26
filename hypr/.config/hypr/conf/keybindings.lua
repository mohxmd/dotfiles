local mod = "SUPER"
local terminal = "kitty"
local browser = "firefox"
local file_manager = "dolphin"
local launcher = "rofi -show drun"
local power_menu = "wlogout"
local lock = "pidof hyprlock || hyprlock"
local scripts = "~/.config/hypr/scripts/"
local waybar = "~/.config/waybar/"

-- String actions run as shell commands. Descriptions show up in scripts/keybindings.sh.
local function bind(keys, action, description, flags)
  local opts = { description = description }
  for flag, value in pairs(flags or {}) do
    opts[flag] = value
  end
  if type(action) == "string" then
    action = hl.dsp.exec_cmd(action)
  end
  hl.bind(keys, action, opts)
end

-- Applications
bind(mod .. " + Return", terminal, "Terminal")
bind(mod .. " + B", browser, "Browser")
bind(mod .. " + E", file_manager, "File manager")
bind(mod .. " + D", launcher, "App launcher")
bind(mod .. " + CTRL + Return", launcher, "App launcher")

-- Windows
bind(mod .. " + Q", hl.dsp.window.close(), "Close window")
bind(mod .. " + SHIFT + Q", hl.dsp.window.kill(), "Kill window")
bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), "Fullscreen")
bind(mod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized" }), "Maximize")
bind(mod .. " + T", hl.dsp.window.float({ action = "toggle" }), "Toggle floating")
bind(mod .. " + J", hl.dsp.layout("togglesplit"), "Toggle split")
bind(mod .. " + K", hl.dsp.layout("swapsplit"), "Swap split")
bind(mod .. " + G", hl.dsp.group.toggle(), "Toggle group")
bind("ALT + Tab", hl.dsp.window.cycle_next(), "Next window")
bind("ALT + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }), "Previous window")

bind(mod .. " + SHIFT + T", function()
  local workspace = hl.get_active_workspace()
  if not workspace then
    return
  end
  for _, window in ipairs(hl.get_workspace_windows(workspace)) do
    hl.dispatch(hl.dsp.window.float({ action = "toggle", window = window }))
  end
end, "Toggle floating for all windows")

bind(mod .. " + ALT + T", function()
  local window = hl.get_active_window()
  if not window then
    return
  end
  local pin = not window.floating
  hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
  if pin then
    hl.dispatch(hl.dsp.window.pin())
  end
end, "Toggle floating and pin")

for _, direction in ipairs({ "left", "right", "up", "down" }) do
  bind(mod .. " + " .. direction, hl.dsp.focus({ direction = direction }), "Focus " .. direction)
  bind(mod .. " + ALT + " .. direction, hl.dsp.window.swap({ direction = direction }), "Swap " .. direction)
end

for _, item in ipairs({ { "H", "left" }, { "J", "down" }, { "K", "up" }, { "L", "right" } }) do
  local key, direction = item[1], item[2]
  bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = direction }), "Move window " .. direction)
end

for _, item in ipairs({ { "left", -100, 0 }, { "right", 100, 0 }, { "up", 0, -100 }, { "down", 0, 100 } }) do
  local key, x, y = item[1], item[2], item[3]
  local resize = hl.dsp.window.resize({ x = x, y = y, relative = true })
  bind(mod .. " + SHIFT + " .. key, resize, "Resize " .. key, { repeating = true })
end

bind(mod .. " + mouse:272", hl.dsp.window.drag(), "Drag window", { mouse = true })
bind(mod .. " + mouse:273", hl.dsp.window.resize(), "Resize window", { mouse = true })

-- Workspaces
for i = 1, 10 do
  local key = i % 10
  bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }), "Workspace " .. i)
  bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), "Move window to workspace " .. i)
end

bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), "Next workspace")
bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), "Previous workspace")
bind(mod .. " + CTRL + down", hl.dsp.focus({ workspace = "empty" }), "Empty workspace")

-- Zoom
local function zoom(step)
  return function()
    local factor = hl.get_config("cursor.zoom_factor") + step
    hl.config({ cursor = { zoom_factor = math.max(1, factor) } })
  end
end

bind(mod .. " + SHIFT + mouse_down", zoom(0.5), "Zoom in")
bind(mod .. " + SHIFT + mouse_up", zoom(-0.5), "Zoom out")
bind(mod .. " + SHIFT + Z", function()
  hl.config({ cursor = { zoom_factor = 1 } })
end, "Reset zoom")

-- Session
bind(mod .. " + Escape", power_menu, "Power menu")
bind(mod .. " + CTRL + P", power_menu, "Power menu")
bind(mod .. " + CTRL + L", lock, "Lock screen")
bind(mod .. " + CTRL + R", hl.dsp.reload_config(), "Reload Hyprland")

-- Tools
bind(mod .. " + V", scripts .. "cliphist.sh", "Clipboard history")
bind(mod .. " + Print", scripts .. "screenshot.sh", "Screenshot menu")
bind(mod .. " + ALT + F", scripts .. "screenshot.sh --instant", "Screenshot screen")
bind(mod .. " + ALT + S", scripts .. "screenshot.sh --instant-area", "Screenshot area")
bind(mod .. " + CTRL + W", scripts .. "wallpaper-picker.sh", "Choose wallpaper")
bind(mod .. " + SHIFT + W", scripts .. "wallpaper.sh --random", "Random wallpaper")
bind(mod .. " + CTRL + K", scripts .. "keybindings.sh", "Show keybindings")
bind(mod .. " + SHIFT + B", waybar .. "launch.sh", "Restart Waybar")
bind(mod .. " + CTRL + B", waybar .. "toggle.sh", "Toggle Waybar")
bind(mod .. " + CTRL + T", waybar .. "themeswitcher.sh", "Waybar theme")

bind(mod .. " + SHIFT + A", function()
  hl.config({ animations = { enabled = not hl.get_config("animations.enabled") } })
end, "Toggle animations")

local gamemode = false
bind(mod .. " + ALT + G", function()
  gamemode = not gamemode
  if not gamemode then
    hl.dispatch(hl.dsp.reload_config())
    return
  end
  hl.config({
    general = { gaps_in = 0, gaps_out = 0, border_size = 1 },
    decoration = { rounding = 0, blur = { enabled = false }, shadow = { enabled = false } },
    animations = { enabled = false },
  })
end, "Toggle game mode")

-- Media keys
local locked = { locked = true }
local held = { locked = true, repeating = true }

bind("XF86AudioRaiseVolume", "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+", "Volume up", held)
bind("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", "Volume down", held)
bind("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", "Mute", locked)
bind("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", "Mute microphone", locked)
bind("XF86AudioPlay", "playerctl play-pause", "Play or pause", locked)
bind("XF86AudioPause", "playerctl pause", "Pause", locked)
bind("XF86AudioNext", "playerctl next", "Next track", locked)
bind("XF86AudioPrev", "playerctl previous", "Previous track", locked)
bind("XF86MonBrightnessUp", "brightnessctl -q s +5%", "Brightness up", held)
bind("XF86MonBrightnessDown", "brightnessctl -q s 5%-", "Brightness down", held)
bind("XF86ScreenSaver", lock, "Lock screen", locked)

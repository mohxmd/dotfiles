hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

hl.window_rule({
  match = { class = "^(pavucontrol|org\\.pulseaudio\\.pavucontrol)$" },
  float = true,
  center = true,
  size = { 700, 550 },
})
hl.window_rule({ match = { class = "^(blueman-manager|nm-connection-editor|nwg-look|qt6ct)$" }, float = true })
hl.window_rule({ match = { title = "^(Open File|Open Folder|Save As|File Upload)$" }, float = true })

hl.window_rule({ match = { class = "^(kitty)$" }, opacity = "0.95 0.98" })

hl.layer_rule({ match = { namespace = "^(waybar|rofi)$" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({
  match = { namespace = "^(swaync-control-center|swaync-notification-window)$" },
  blur = true,
  ignore_alpha = 0.5,
})

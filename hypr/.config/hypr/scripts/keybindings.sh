#!/usr/bin/env bash
set -euo pipefail

hyprctl binds -j | jq -r '
  def mods: . as $m
    | [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]]
    | map(select(($m / .[0] | floor) % 2 == 1) | .[1]);
  .[] | select(.has_description)
  | ((.modmask | mods) + [.key] | join(" + ")) + "\t" + .description' |
  column -t -s $'\t' |
  rofi -dmenu -i -p "Keybinds" -config ~/.config/rofi/config-compact.rasi || true

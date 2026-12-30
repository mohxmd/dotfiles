# KDE Plasma Guide

`Super` is the Windows key. These shortcuts come from `kde/.config/kglobalshortcutsrc`; the ones marked with * are Plasma defaults.

## Apps

| Shortcut | Action |
| :--- | :--- |
| `Super + Enter` | Kitty |
| `Super + Shift + Enter` | Konsole |
| `Super + B` | Firefox |
| `Super + E` | Dolphin |
| `Super + Space` | Search and run (KRunner) |
| `Super + V` | Clipboard history |
| `Super + Print` or `Super + Alt + S` | Screenshot of an area |
| `Super + Alt + F` | Screenshot of the full screen |
| `Super + Esc` | Lock the screen |

## Windows

| Shortcut | Action |
| :--- | :--- |
| `Super + Q` | Close |
| `Super + Shift + Q` | Force quit |
| `Super + M` / `Super + N` | Maximize / minimize |
| `Super + F` | Fullscreen |
| `Super + Arrows` | Focus the window in that direction |
| `Super + Shift + Arrows` | Snap to that half of the screen |
| `Super + T` | Edit the tile layout |
| `Alt + Tab` | Switch windows, across all desktops |

## Desktops

| Shortcut | Action |
| :--- | :--- |
| `Super + 1` to `6` | Go to that desktop |
| `Super + Shift + 1` to `6` | Move the window to that desktop |
| `Super + Ctrl + Left` / `Right` * | Go to the previous / next desktop |
| `Super + W` | Overview |
| `Super + G` * | Grid of all desktops |
| `Super + D` | Show the desktop |

## Zoom

| Shortcut | Action |
| :--- | :--- |
| `Super + =` / `Super + -` * | Zoom in / out |
| `Super + 0` * | Normal size |
| `Super + Ctrl` + scroll * | Zoom with the mouse wheel or touchpad |

## Colors

Three color schemes are included: `BuraqDark` (default), `BuraqMidnight` and `BuraqDawn` (light). Switch in System Settings > Colors, or run:

```bash
plasma-apply-colorscheme BuraqMidnight
```

## Changing Settings

Plasma rewrites its own config files, so `setup.sh` copies them instead of linking them. A change made in System Settings stays on that machine until it is added to the repo:

```bash
diff ~/.config/kwinrc kde/.config/kwinrc
```

Copy over only the lines you want. The live files also hold machine-specific data such as window sizes and screen IDs.

To go back to the repo version of a file, delete the copy, run setup again, then log out and back in:

```bash
rm ~/.config/kwinrc
./setup.sh --profile kde
```

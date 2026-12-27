#!/usr/bin/env bash

# Safely link modular configuration packages into $HOME.
# Usage: ./setup.sh --profile <profile> [options].
# Profiles: auto, hyprland (or hypr), kde, gnome, mac, minimal, wsl, server.
# Packages: shared, hypr, kde, code.
# Safety: existing real files are moved to a timestamped backup first.

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="${HOME}"
DRY_RUN=false
PROFILE="auto"
WITH_PACKAGES=()
WITHOUT_PACKAGES=()

usage() {
  cat <<'USAGE'
Usage: ./setup.sh [options]

Options:
  --profile <hyprland|kde|gnome|mac|minimal|wsl|server|auto>  Choose link profile (default: auto)
  --with <pkg1,pkg2>                      Force include packages
  --without <pkg1,pkg2>                   Exclude packages
  --dry-run                               Print actions only
  -h, --help                              Show help

Packages:
  shared, hypr, kde, code
USAGE
}

split_csv() {
  local csv="$1"
  local -n out_ref=$2
  IFS=',' read -r -a out_ref <<< "$csv"
}

has_item() {
  local needle="$1"
  shift
  local item
  for item in "$@"; do
    [[ "$item" == "$needle" ]] && return 0
  done
  return 1
}

same_target() {
  local dst="$1"
  local src="$2"

  if [[ -e "$dst" && -e "$src" ]]; then
    local r_dst r_src
    r_dst="$(readlink -f "$dst" 2>/dev/null || true)"
    r_src="$(readlink -f "$src" 2>/dev/null || true)"
    if [[ -n "$r_dst" && "$r_dst" == "$r_src" ]]; then
      return 0
    fi
  fi
  [[ -L "$dst" ]] || return 1
  [[ "$(readlink -f "$dst" 2>/dev/null || true)" == "$(readlink -f "$src" 2>/dev/null || true)" ]]
}

back_up() {
  local dst="$1"
  local backup="$dst.pre-dotfiles-$(date +%Y%m%d%H%M%S)"
  local suffix=0
  while [[ -e "$backup" || -L "$backup" ]]; do
    suffix=$((suffix + 1))
    backup="$dst.pre-dotfiles-$(date +%Y%m%d%H%M%S)-$suffix"
  done
  mv "$dst" "$backup"
  echo "backed up: $dst -> $backup"
}

link_file_to() {
  local src="$1"
  local dst="$2"
  local label="${3:-$dst}"

  if [[ ! -e "$src" ]]; then
    echo "skip (missing source): $label"
    return
  fi

  if [[ "$DRY_RUN" == true ]]; then
    if same_target "$dst" "$src"; then
      echo "already linked: $dst -> $src"
      return
    fi
    if [[ -e "$dst" || -L "$dst" ]]; then
      if [[ -L "$dst" ]]; then
        echo "rm $dst"
      else
        echo "mv $dst $dst.pre-dotfiles-<timestamp>"
      fi
    fi
    echo "ln -s $src $dst"
    return
  fi

  mkdir -p "$(dirname "$dst")"

  if [[ -L "$dst" ]]; then
    if same_target "$dst" "$src"; then
      echo "already linked: $dst -> $src"
      return
    fi
    rm "$dst"
  elif [[ -e "$dst" ]]; then
    back_up "$dst"
  fi

  ln -s "$src" "$dst"
  echo "linked: $dst -> $src"
}

# For files that apps rewrite: copy once, then leave them to the app.
# Delete the copy and re-run setup to start again from the repo version.
copy_file_to() {
  local src="$1"
  local dst="$2"
  local label="${3:-$dst}"
  local stamp="$HOME_DIR/.local/state/dotfiles/copied/$label"

  if [[ ! -e "$src" ]]; then
    echo "skip (missing source): $label"
    return
  fi

  if [[ -e "$dst" && ! -L "$dst" && -e "$stamp" ]]; then
    echo "already copied: $dst"
    return
  fi

  if [[ "$DRY_RUN" == true ]]; then
    echo "cp -R $src $dst"
    return
  fi

  mkdir -p "$(dirname "$dst")" "$(dirname "$stamp")"

  if [[ -L "$dst" ]]; then
    rm "$dst"
  elif [[ -e "$dst" ]]; then
    back_up "$dst"
  fi

  cp -R "$src" "$dst"
  touch "$stamp"
  echo "copied: $src -> $dst"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile)
      PROFILE="${2:-}"
      shift 2
      ;;
    --with)
      split_csv "${2:-}" WITH_PACKAGES
      shift 2
      ;;
    --without)
      split_csv "${2:-}" WITHOUT_PACKAGES
      shift 2
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

# Normalize profile aliases
[[ "$PROFILE" == "hypr" ]] && PROFILE="hyprland"

# Auto-detect profile based on host OS and running desktop session
if [[ "$PROFILE" == "auto" ]]; then
  case "$(uname -s)" in
    Darwin) PROFILE="mac" ;;
    Linux)
      if [[ "$(uname -r)" == *microsoft-standard* || "$(uname -r)" == *WSL2* ]]; then
        PROFILE="wsl"
      elif [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" && -z "${XDG_CURRENT_DESKTOP:-}" ]]; then
        PROFILE="server"
      elif [[ "${XDG_CURRENT_DESKTOP:-}" == *Hyprland* || "${DESKTOP_SESSION:-}" == *hyprland* ]]; then
        PROFILE="hyprland"
      elif [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]]; then
        PROFILE="kde"
      else
        PROFILE="gnome"
      fi
      ;;
    *) PROFILE="minimal" ;;
  esac
fi

case "$PROFILE" in
  hyprland)
    ACTIVE_PACKAGES=(shared hypr code)
    ;;
  kde)
    ACTIVE_PACKAGES=(shared kde code)
    ;;
  gnome)
    ACTIVE_PACKAGES=(shared code)
    ;;
  mac)
    ACTIVE_PACKAGES=(shared code)
    ;;
  minimal)
    ACTIVE_PACKAGES=(shared)
    ;;
  wsl)
    ACTIVE_PACKAGES=(shared)
    ;;
  server)
    ACTIVE_PACKAGES=(shared)
    ;;
  *)
    echo "Invalid profile: $PROFILE" >&2
    usage
    exit 1
    ;;
esac

VALID_PACKAGES=(shared hypr kde code)

# Apply --with overrides
for p in "${WITH_PACKAGES[@]:-}"; do
  [[ -z "$p" ]] && continue
  if ! has_item "$p" "${VALID_PACKAGES[@]}"; then
    echo "Unknown package for --with: $p" >&2
    usage
    exit 1
  fi
  if ! has_item "$p" "${ACTIVE_PACKAGES[@]}"; then
    ACTIVE_PACKAGES+=("$p")
  fi
done

# Apply --without overrides
if [[ ${#WITHOUT_PACKAGES[@]} -gt 0 ]]; then
  FILTERED=()
  for p in "${ACTIVE_PACKAGES[@]}"; do
    if ! has_item "$p" "${WITHOUT_PACKAGES[@]}"; then
      FILTERED+=("$p")
    fi
  done
  ACTIVE_PACKAGES=("${FILTERED[@]}")
  for p in "${WITHOUT_PACKAGES[@]}"; do
    [[ -z "$p" ]] && continue
    if ! has_item "$p" "${VALID_PACKAGES[@]}"; then
      echo "Unknown package for --without: $p" >&2
      usage
      exit 1
    fi
  done
fi

should_link() {
  local pkg="$1"
  has_item "$pkg" "${ACTIVE_PACKAGES[@]}"
}

echo "Profile: $PROFILE"
echo "Active packages: ${ACTIVE_PACKAGES[*]}"

# ─────────────────────────────────────────────────────────────
# 1. SHARED PACKAGE (Core shell, git, neovim, CLI tools)
# ─────────────────────────────────────────────────────────────
if should_link shared; then
  echo "Linking package: shared"
  link_file_to "$DOTFILES_DIR/shared/.zshrc" "$HOME_DIR/.zshrc" ".zshrc"
  link_file_to "$DOTFILES_DIR/shared/.gitconfig" "$HOME_DIR/.gitconfig" ".gitconfig"
  link_file_to "$DOTFILES_DIR/shared/.config/nvim" "$HOME_DIR/.config/nvim" ".config/nvim"
  link_file_to "$DOTFILES_DIR/shared/.config/starship.toml" "$HOME_DIR/.config/starship.toml" ".config/starship.toml"

  if [[ "$PROFILE" != "server" && "$PROFILE" != "minimal" ]]; then
    link_file_to "$DOTFILES_DIR/shared/.config/zsh" "$HOME_DIR/.config/zsh" ".config/zsh"
    link_file_to "$DOTFILES_DIR/shared/.local/bin/search" "$HOME_DIR/.local/bin/search" ".local/bin/search"
    link_file_to "$DOTFILES_DIR/shared/.local/bin/cfd-init" "$HOME_DIR/.local/bin/cfd-init" ".local/bin/cfd-init"
    link_file_to "$DOTFILES_DIR/shared/.local/bin/image-request" "$HOME_DIR/.local/bin/image-request" ".local/bin/image-request"
    link_file_to "$DOTFILES_DIR/shared/.local/bin/video-to-ascii" "$HOME_DIR/.local/bin/video-to-ascii" ".local/bin/video-to-ascii"
    link_file_to "$DOTFILES_DIR/shared/.local/bin/sync-browser-profiles" "$HOME_DIR/.local/bin/sync-browser-profiles" ".local/bin/sync-browser-profiles"
    if [[ "$DRY_RUN" != "true" ]]; then
      chmod +x "$DOTFILES_DIR"/shared/.local/bin/* 2>/dev/null || true
    fi
    if [[ "$DRY_RUN" != "true" && -x "$DOTFILES_DIR/shared/.local/bin/sync-browser-profiles" ]]; then
      echo "Discovering installed browsers & syncing profiles..."
      "$DOTFILES_DIR/shared/.local/bin/sync-browser-profiles" 2>/dev/null || true
    fi
  fi

  link_file_to "$DOTFILES_DIR/shared/.config/pgcli" "$HOME_DIR/.config/pgcli" ".config/pgcli"
  if [[ "$PROFILE" != "server" ]]; then
    link_file_to "$DOTFILES_DIR/shared/.config/paru" "$HOME_DIR/.config/paru" ".config/paru"
  fi
  link_file_to "$DOTFILES_DIR/shared/.config/htop" "$HOME_DIR/.config/htop" ".config/htop"
  copy_file_to "$DOTFILES_DIR/shared/.config/btop" "$HOME_DIR/.config/btop" ".config/btop"
  link_file_to "$DOTFILES_DIR/shared/.config/fastfetch" "$HOME_DIR/.config/fastfetch" ".config/fastfetch"
  link_file_to "$DOTFILES_DIR/shared/.config/fish/functions/fastfetch.fish" \
               "$HOME_DIR/.config/fish/functions/fastfetch.fish" \
               ".config/fish/functions/fastfetch.fish"
  link_file_to "$DOTFILES_DIR/shared/.config/fontconfig" "$HOME_DIR/.config/fontconfig" ".config/fontconfig"
  link_file_to "$DOTFILES_DIR/shared/.config/lazygit" "$HOME_DIR/.config/lazygit" ".config/lazygit"
  link_file_to "$DOTFILES_DIR/shared/.config/tmux" "$HOME_DIR/.config/tmux" ".config/tmux"
  if [[ -d "$DOTFILES_DIR/assets/fonts" ]]; then
    link_file_to "$DOTFILES_DIR/assets/fonts" "$HOME_DIR/.local/share/fonts/dotfiles-fonts" ".local/share/fonts/dotfiles-fonts"
  fi
  if [[ "$PROFILE" != "server" && "$PROFILE" != "minimal" ]]; then
    link_file_to "$DOTFILES_DIR/shared/.config/cava" "$HOME_DIR/.config/cava" ".config/cava"
    link_file_to "$DOTFILES_DIR/shared/.config/obs-studio" "$HOME_DIR/.config/obs-studio" ".config/obs-studio"
    link_file_to "$DOTFILES_DIR/shared/.config/vesktop" "$HOME_DIR/.config/vesktop" ".config/vesktop"
    link_file_to "$DOTFILES_DIR/shared/.config/MangoHud" "$HOME_DIR/.config/MangoHud" ".config/MangoHud"
  fi

  # Obsidian: link vault configuration to ~/Notes or ~/vault if present
  if [[ -d "$HOME_DIR/Notes" ]]; then
    link_file_to "$DOTFILES_DIR/shared/.obsidian" "$HOME_DIR/Notes/.obsidian" "Notes/.obsidian"
  elif [[ -d "$HOME_DIR/vault" ]]; then
    link_file_to "$DOTFILES_DIR/shared/.obsidian" "$HOME_DIR/vault/.obsidian" "vault/.obsidian"
  fi
fi

# ─────────────────────────────────────────────────────────────
# 2. HYPRLAND PACKAGE (Wayland environment)
# ─────────────────────────────────────────────────────────────
if should_link hypr; then
  echo "Linking package: hypr"
  link_file_to "$DOTFILES_DIR/hypr/.config/hypr" "$HOME_DIR/.config/hypr" ".config/hypr"
  link_file_to "$DOTFILES_DIR/hypr/.config/waybar" "$HOME_DIR/.config/waybar" ".config/waybar"
  link_file_to "$DOTFILES_DIR/hypr/.config/kitty" "$HOME_DIR/.config/kitty" ".config/kitty"
  link_file_to "$DOTFILES_DIR/hypr/.config/swaync" "$HOME_DIR/.config/swaync" ".config/swaync"
  link_file_to "$DOTFILES_DIR/hypr/.config/rofi" "$HOME_DIR/.config/rofi" ".config/rofi"
  link_file_to "$DOTFILES_DIR/hypr/.config/matugen" "$HOME_DIR/.config/matugen" ".config/matugen"
  link_file_to "$DOTFILES_DIR/hypr/.config/wlogout" "$HOME_DIR/.config/wlogout" ".config/wlogout"
  link_file_to "$DOTFILES_DIR/hypr/.config/qt6ct" "$HOME_DIR/.config/qt6ct" ".config/qt6ct"
  link_file_to "$DOTFILES_DIR/hypr/.config/xsettingsd" "$HOME_DIR/.config/xsettingsd" ".config/xsettingsd"
  link_file_to "$DOTFILES_DIR/hypr/.config/gtk-3.0" "$HOME_DIR/.config/gtk-3.0" ".config/gtk-3.0"
  link_file_to "$DOTFILES_DIR/hypr/.config/gtk-4.0" "$HOME_DIR/.config/gtk-4.0" ".config/gtk-4.0"
  link_file_to "$DOTFILES_DIR/hypr/.config/dolphinrc" "$HOME_DIR/.config/dolphinrc" ".config/dolphinrc"
  link_file_to "$DOTFILES_DIR/hypr/.config/xdg-desktop-portal/portals.conf" \
               "$HOME_DIR/.config/xdg-desktop-portal/portals.conf" \
               ".config/xdg-desktop-portal/portals.conf"
  link_file_to "$DOTFILES_DIR/hypr/.config/kolourpaintrc" "$HOME_DIR/.config/kolourpaintrc" ".config/kolourpaintrc"
  link_file_to "$DOTFILES_DIR/hypr/.config/user-dirs.locale" "$HOME_DIR/.config/user-dirs.locale" ".config/user-dirs.locale"

  # Matugen verification (fail loudly if not installed)
  if [[ "$DRY_RUN" != "true" ]]; then
    if ! command -v matugen >/dev/null 2>&1; then
      echo "ERROR: 'matugen' is not installed! It is required to generate dynamic color themes." >&2
      echo "Please install matugen (e.g., 'paru -S matugen' or run ./hypr/install-packages.sh) and re-run setup.sh." >&2
      exit 1
    fi
  fi

  # Link per-machine host configuration with default fallback
  host_name="$(uname -n 2>/dev/null || hostname 2>/dev/null || echo "default")"
  host_file="$DOTFILES_DIR/hypr/.config/hypr/hosts/${host_name}.lua"
  if [[ ! -f "$host_file" ]]; then
    host_file="$DOTFILES_DIR/hypr/.config/hypr/hosts/default.lua"
  fi
  link_file_to "$host_file" "$HOME_DIR/.config/hypr/host.lua" ".config/hypr/host.lua"

  # Initialize wallpaper cache & generate matugen colors once on fresh install
  wp_default="$DOTFILES_DIR/assets/wallpapers/autumn_camping_lakeside_car.png"
  wp_cache_dir="$HOME_DIR/.cache/dotfiles/wallpaper"
  if [[ "$DRY_RUN" != "true" ]]; then
    mkdir -p "$wp_cache_dir"
    mkdir -p "$HOME_DIR/.config/qt6ct/colors"
    mkdir -p "$HOME_DIR/.config/btop/themes"

    if [[ ! -f "$wp_cache_dir/current_wallpaper" && -f "$wp_default" ]]; then
      echo "$wp_default" > "$wp_cache_dir/current_wallpaper"
      if command -v magick >/dev/null 2>&1; then
        magick "$wp_default" -resize 75% -blur 0x12 "$wp_cache_dir/blurred_wallpaper.png" 2>/dev/null || true
        magick "$wp_default" -gravity Center -extent 1:1 "$wp_cache_dir/square_wallpaper.png" 2>/dev/null || true
      elif command -v convert >/dev/null 2>&1; then
        convert "$wp_default" -resize 75% -blur 0x12 "$wp_cache_dir/blurred_wallpaper.png" 2>/dev/null || true
        convert "$wp_default" -gravity Center -extent 1:1 "$wp_cache_dir/square_wallpaper.png" 2>/dev/null || true
      else
        cp "$wp_default" "$wp_cache_dir/blurred_wallpaper.png" 2>/dev/null || true
        cp "$wp_default" "$wp_cache_dir/square_wallpaper.png" 2>/dev/null || true
      fi
      echo "* { current-image: url(\"$wp_cache_dir/blurred_wallpaper.png\", height); }" > "$wp_cache_dir/current_wallpaper.rasi"
    fi

    # Generate initial matugen colors once if missing
    if [[ ! -f "$HOME_DIR/.config/hypr/colors.lua" || ! -f "$HOME_DIR/.config/waybar/colors.css" ]]; then
      echo "Generating initial color theme from default wallpaper via matugen..."
      if [[ -f "$wp_default" ]]; then
        matugen image "$wp_default" --source-color-index 0 -m dark --config "$DOTFILES_DIR/hypr/.config/matugen/config.toml" || {
          echo "WARNING: Initial matugen color generation encountered an issue." >&2
        }
      else
        echo "WARNING: Default wallpaper not found at $wp_default" >&2
      fi
    fi
  fi

  # Set executable permissions on scripts
  if [[ "$DRY_RUN" != "true" ]]; then
    chmod +x "$DOTFILES_DIR"/hypr/.config/hypr/scripts/*.sh 2>/dev/null || true
    chmod +x "$DOTFILES_DIR"/hypr/.config/matugen/scripts/*.sh 2>/dev/null || true
    chmod +x "$DOTFILES_DIR"/hypr/.config/waybar/*.sh 2>/dev/null || true
  fi
fi

# ─────────────────────────────────────────────────────────────
# 3. KDE PLASMA PACKAGE
# ─────────────────────────────────────────────────────────────
if should_link kde; then
  echo "Linking package: kde"
  copy_file_to "$DOTFILES_DIR/kde/.config/kwinrc" "$HOME_DIR/.config/kwinrc" ".config/kwinrc"
  copy_file_to "$DOTFILES_DIR/kde/.config/kwinrulesrc" "$HOME_DIR/.config/kwinrulesrc" ".config/kwinrulesrc"
  copy_file_to "$DOTFILES_DIR/kde/.config/kglobalshortcutsrc" "$HOME_DIR/.config/kglobalshortcutsrc" ".config/kglobalshortcutsrc"
  link_file_to "$DOTFILES_DIR/kde/.config/baloofilerc" "$HOME_DIR/.config/baloofilerc" ".config/baloofilerc"
  link_file_to "$DOTFILES_DIR/kde/.config/krunnerrc" "$HOME_DIR/.config/krunnerrc" ".config/krunnerrc"
  link_file_to "$DOTFILES_DIR/kde/.config/dolphinrc" "$HOME_DIR/.config/dolphinrc" ".config/dolphinrc"
  copy_file_to "$DOTFILES_DIR/kde/.local/state/dolphinstaterc" "$HOME_DIR/.local/state/dolphinstaterc" ".local/state/dolphinstaterc"
  copy_file_to "$DOTFILES_DIR/kde/.config/kdeglobals" "$HOME_DIR/.config/kdeglobals" ".config/kdeglobals"
  link_file_to "$DOTFILES_DIR/kde/.config/breezerc" "$HOME_DIR/.config/breezerc" ".config/breezerc"
  link_file_to "$DOTFILES_DIR/kde/.config/baloofileinformationrc" \
               "$HOME_DIR/.config/baloofileinformationrc" \
               ".config/baloofileinformationrc"

  copy_file_to "$DOTFILES_DIR/kde/.config/plasma-org.kde.plasma.desktop-appletsrc" \
               "$HOME_DIR/.config/plasma-org.kde.plasma.desktop-appletsrc" \
               ".config/plasma-org.kde.plasma.desktop-appletsrc"
  link_file_to "$DOTFILES_DIR/kde/.local/bin/fix-hdmi-audio" "$HOME_DIR/.local/bin/fix-hdmi-audio" ".local/bin/fix-hdmi-audio"
  link_file_to "$DOTFILES_DIR/kde/.local/share/plasma" "$HOME_DIR/.local/share/plasma" ".local/share/plasma"
  link_file_to "$DOTFILES_DIR/kde/.local/share/color-schemes" "$HOME_DIR/.local/share/color-schemes" ".local/share/color-schemes"
  link_file_to "$DOTFILES_DIR/kde/.local/share/konsole" "$HOME_DIR/.local/share/konsole" ".local/share/konsole"
  if [[ "$DRY_RUN" != "true" ]] && command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile Buraq.profile
  fi
  # The packaged VS Code launcher does not list itself for folders
  if [[ "$DRY_RUN" != "true" ]] && command -v code >/dev/null 2>&1 && command -v kwriteconfig6 >/dev/null 2>&1; then
    folder_apps="$(kreadconfig6 --file mimeapps.list --group "Added Associations" --key inode/directory --default "org.kde.dolphin.desktop;")"
    if [[ "$folder_apps" != *com.microsoft.VSCode.desktop* ]]; then
      kwriteconfig6 --file mimeapps.list --group "Added Associations" --key inode/directory "${folder_apps%;};com.microsoft.VSCode.desktop;"
    fi
  fi
  link_file_to "$DOTFILES_DIR/kde/.local/share/org.kde.syntax-highlighting" \
               "$HOME_DIR/.local/share/org.kde.syntax-highlighting" \
               ".local/share/org.kde.syntax-highlighting"

  for theme in "$DOTFILES_DIR"/kde/.local/share/aurorae/themes/*/ "$DOTFILES_DIR"/kde/.local/share/icons/*/; do
    [[ -d "$theme" ]] || continue
    theme="${theme%/}"
    theme_rel="${theme#"$DOTFILES_DIR/kde/"}"
    link_file_to "$theme" "$HOME_DIR/$theme_rel" "$theme_rel"
  done

  # Firefox: link user.js for KDE Global Menu support
  # Newer releases use ~/.config/mozilla
  for firefox_dir in "$HOME_DIR/.mozilla/firefox" "$HOME_DIR/.config/mozilla/firefox"; do
    [[ -d "$firefox_dir" ]] || continue
    for profile in "$firefox_dir"/*.default-release* "$firefox_dir"/*.Profile*; do
      if [[ -d "$profile" ]]; then
        link_file_to "$DOTFILES_DIR/kde/.config/firefox/user.js" "$profile/user.js"
      fi
    done
  done
fi

# ─────────────────────────────────────────────────────────────
# 4. CODE / DEV PACKAGE (VS Code & VSCodium configuration)
# ─────────────────────────────────────────────────────────────
if should_link code; then
  echo "Linking package: code"
  if [[ "$PROFILE" == "mac" ]]; then
    editor_rel="Library/Application Support"
  else
    editor_rel=".config"
  fi

  for editor_file in \
    Code/User/settings.json \
    Code/User/keybindings.json \
    Code/User/snippets/typescript.json \
    VSCodium/User/settings.json \
    VSCodium/User/keybindings.json; do
    link_file_to "$DOTFILES_DIR/code/.config/$editor_file" \
                 "$HOME_DIR/$editor_rel/$editor_file" \
                 "$editor_rel/$editor_file"
  done

  if [[ "$PROFILE" != "mac" ]]; then
    for editor in code antigravity-ide; do
      command -v "$editor" >/dev/null 2>&1 || continue
      for editor_file in ".config/$editor-flags.conf" ".local/share/applications/$editor.desktop"; do
        [[ -e "$DOTFILES_DIR/code/$editor_file" ]] || continue
        link_file_to "$DOTFILES_DIR/code/$editor_file" "$HOME_DIR/$editor_file" "$editor_file"
      done
    done
  fi
fi

# ─────────────────────────────────────────────────────────────
# 5. BROKEN SYMLINK AUDIT
# ─────────────────────────────────────────────────────────────
check_broken_symlinks() {
  local dirs=("$HOME_DIR/.config" "$HOME_DIR/.local/bin" "$HOME_DIR/.local/share/applications")
  local broken=()
  for d in "${dirs[@]}"; do
    [[ -d "$d" ]] || continue
    while IFS= read -r link; do
      if [[ -L "$link" && ! -e "$link" ]]; then
        local target
        target="$(readlink "$link" 2>/dev/null || true)"
        if [[ "$target" == "$DOTFILES_DIR"* ]]; then
          broken+=("$link")
        fi
      fi
    done < <(find "$d" -maxdepth 3 -type l 2>/dev/null || true)
  done

  if [[ ${#broken[@]} -gt 0 ]]; then
    echo ""
    echo "Found ${#broken[@]} broken symlink(s) pointing into this repository:"
    for bl in "${broken[@]}"; do
      local target
      target="$(readlink "$bl" 2>/dev/null || true)"
      echo "  • $bl -> $target"
    done
    if [[ "$DRY_RUN" == true ]]; then
      echo "(Dry-run: skipping prompt to delete broken symlinks)"
    elif [[ -t 0 ]]; then
      read -rp "Would you like to remove these broken symlinks? [y/N]: " confirm_bl
      if [[ "$confirm_bl" =~ ^[Yy]$ ]]; then
        for bl in "${broken[@]}"; do
          rm -f "$bl"
          echo "Deleted: $bl"
        done
      fi
    else
      echo "Run setup.sh again in an interactive terminal to remove them."
    fi
  fi
}

check_broken_symlinks

echo "Setup completed successfully."


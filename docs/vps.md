# VPS

Setup for a headless Arch Linux server.

```bash
git clone --depth 1 https://github.com/mohxmd/dotfiles.git ~/dotfiles
cd ~/dotfiles
./vps-bootstrap
```

Log out and back in afterwards for the new shell and the `docker` group.

## What it does

- Installs Docker (with Compose and Buildx), Caddy, nftables, Neovim, tmux, htop, Zsh and Starship from the official repositories. No AUR.
- Enables Docker and adds your user to the `docker` group. This gives that user root-level access.
- Makes Zsh the login shell and installs Oh My Zsh.
- Applies the `server` profile, which leaves out all KDE, Hyprland and VS Code files.

Caddy and nftables are installed but not enabled. Configure the firewall before exposing anything.

## Update

```bash
cd ~/dotfiles
git pull
./setup.sh --profile server
```

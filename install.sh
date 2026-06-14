#!/usr/bin/env bash
# Arch Linux dotfiles installer
# Usage: bash install.sh [--dotfiles-repo <url>]

set -euo pipefail

DOTFILES_DIR="$HOME/dotfiles"
DOTFILES_REPO="${DOTFILES_REPO:-}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

log()  { echo -e "${GREEN}==>${NC} ${BOLD}$*${NC}"; }
warn() { echo -e "${YELLOW}[warn]${NC} $*"; }
die()  { echo -e "${RED}[error]${NC} $*"; exit 1; }

# ── parse args ────────────────────────────────────────────────────────────────

while [[ $# -gt 0 ]]; do
  case $1 in
    --dotfiles-repo) DOTFILES_REPO="$2"; shift 2 ;;
    *) die "Unknown argument: $1" ;;
  esac
done

# ── sanity checks ─────────────────────────────────────────────────────────────

[[ -f /etc/arch-release ]] || die "This script targets Arch Linux only."
[[ $EUID -ne 0 ]]          || die "Run as a normal user, not root."

# ── system update ─────────────────────────────────────────────────────────────

log "Updating system packages..."
sudo pacman -Syu --noconfirm

# ── base build tools + git + stow ─────────────────────────────────────────────

log "Installing base-devel, git, stow..."
sudo pacman -S --needed --noconfirm base-devel git stow

# ── yay (AUR helper) ──────────────────────────────────────────────────────────

if ! command -v yay &>/dev/null; then
  log "Installing yay..."
  tmp=$(mktemp -d)
  git clone https://aur.archlinux.org/yay.git "$tmp/yay"
  (cd "$tmp/yay" && makepkg -si --noconfirm)
  rm -rf "$tmp"
fi

# ── official packages ─────────────────────────────────────────────────────────

PACMAN_PACKAGES=(
  # Wayland / Hyprland ecosystem
  hyprland
  hyprlock
  hypridle
  hyprpaper

  # Status bar + notifications
  waybar
  swaync

  # Core apps
  kitty           # terminal
  rofi            # launcher (rofi -show drun)
  thunar          # file manager
  firefox         # browser

  # Network
  network-manager-applet   # nm-applet --indicator (system tray)

  # Audio (Pipewire stack)
  pipewire
  pipewire-pulse
  wireplumber
  pavucontrol     # GUI mixer
  playerctl       # media key control

  # Input / display
  brightnessctl   # backlight keys

  # Secrets + portals
  gnome-keyring
  xdg-desktop-portal
  xdg-desktop-portal-hyprland
  xdg-desktop-portal-gtk

  # Bluetooth
  bluez
  blueman

  # Theming tools
  qt6ct
  nwg-look
  xsettingsd
  papirus-icon-theme

  # Fonts
  ttf-jetbrains-mono-nerd

  # Scripting (waybar mediaplayer.py)
  python
)

log "Installing official packages..."
sudo pacman -S --needed --noconfirm "${PACMAN_PACKAGES[@]}"

# ── AUR packages ──────────────────────────────────────────────────────────────

AUR_PACKAGES=(
  nordic-theme          # GTK/shell theme: Nordic-darker-v40
  bibata-cursor-theme   # cursor: Bibata-Modern-Ice (size 24)
  wlogout               # power menu (waybar custom/power module)
  spotify               # music player (Super+M binding)
  visual-studio-code-bin  # VS Code
)

log "Installing AUR packages..."
yay -S --needed --noconfirm "${AUR_PACKAGES[@]}"

# ── clone dotfiles ────────────────────────────────────────────────────────────

if [[ -n "$DOTFILES_REPO" ]]; then
  if [[ -d "$DOTFILES_DIR" ]]; then
    warn "~/dotfiles already exists — skipping clone."
  else
    log "Cloning dotfiles from $DOTFILES_REPO..."
    git clone "$DOTFILES_REPO" "$DOTFILES_DIR"
  fi
elif [[ ! -d "$DOTFILES_DIR" ]]; then
  die "~/dotfiles not found. Pass --dotfiles-repo <url> or clone it manually first."
fi

# ── stow packages ─────────────────────────────────────────────────────────────

STOW_PACKAGES=(
  hyprland
  waybar
  kitty
  rofi
  thunar
  nwg-look
  gtk-3.0
  gtk-4.0
  xsettingsd
  xdg-desktop-portal
  xfce4
  go
  yay
  kde
  misc
  vscode
  unity3d
)

log "Stowing dotfiles..."
cd "$DOTFILES_DIR"
for pkg in "${STOW_PACKAGES[@]}"; do
  if [[ ! -d "$pkg" ]]; then
    warn "Package '$pkg' not found in ~/dotfiles — skipping."
    continue
  fi
  # Bail out with a clear message if stow detects a conflict so the user
  # can remove or back up the existing file before re-running.
  if stow --target="$HOME" --restow "$pkg" 2>/tmp/stow_err; then
    echo "  stowed: $pkg"
  else
    warn "Conflict in '$pkg' — manual action needed:"
    cat /tmp/stow_err
  fi
done

# ── system services ───────────────────────────────────────────────────────────

log "Enabling system services..."
sudo systemctl enable --now bluetooth.service

log "Enabling user services..."
systemctl --user enable --now pipewire.service pipewire-pulse.service wireplumber.service

# ── done ──────────────────────────────────────────────────────────────────────

echo ""
echo -e "${GREEN}${BOLD}Done!${NC}"
echo "Log out and select Hyprland from your display manager (or run: Hyprland)."

#!/bin/bash

# Options to display
options="Shutdown\nReboot\nSuspend\nLogout"

# Show Wofi (or use rofi -dmenu)
choice=$(echo -e "$options" | wofi --dmenu --prompt="Power Menu")

# Execute action based on choice
case "$choice" in
    Shutdown) systemctl poweroff ;;
    Reboot) systemctl reboot ;;
    Suspend) systemctl suspend ;;
    Logout) swaymsg exit ;; # Change to 'hyprctl dispatch exit' if using Hyprland
esac


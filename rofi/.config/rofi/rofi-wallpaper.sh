#!/usr/bin/env bash

WALLPAPER_DIR="$HOME/Pictures/wallpapers"
TRANSITION="--transition-type wipe --transition-duration 2"

if ! pgrep -x "swww-daemon" > /dev/null; then
    swww-daemon &
    sleep 0.5
fi

cd "$WALLPAPER_DIR" || exit
SELECTED_WALLPAPER=$(ls | rofi -dmenu -i -p "Select Wallpaper:")

if [ -n "$SELECTED_WALLPAPER" ]; then
    swww img "$WALLPAPER_DIR/$SELECTED_WALLPAPER" $TRANSITION
fi


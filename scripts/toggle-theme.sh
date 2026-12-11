#!/usr/bin/env sh
set -e

# Toggle the desktop between light and dark mode.
# Supports COSMIC and GNOME; bind it to a keyboard shortcut in either desktop.

notify() {
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "Theme Changed" "Switched to $1 Mode" -i preferences-desktop-theme
    fi
    echo "Switched to $1 mode"
}

toggle_cosmic() {
    # COSMIC watches this file and applies the change as soon as it is written
    MODE_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/cosmic/com.system76.CosmicTheme.Mode/v1/is_dark"
    mkdir -p "$(dirname "$MODE_FILE")"

    if [ "$(cat "$MODE_FILE" 2>/dev/null)" = "true" ]; then
        printf false > "$MODE_FILE"
        notify Light
    else
        printf true > "$MODE_FILE"
        notify Dark
    fi
}

toggle_gnome() {
    # Get current scheme without relying on exact quote format
    CURRENT=$(gsettings get org.gnome.desktop.interface color-scheme)

    if echo "$CURRENT" | grep -q "prefer-dark"; then
        gsettings set org.gnome.desktop.interface color-scheme prefer-light
        gsettings set org.gnome.desktop.interface gtk-theme Adwaita
        MODE=Light
    else
        gsettings set org.gnome.desktop.interface color-scheme prefer-dark
        gsettings set org.gnome.desktop.interface gtk-theme Adwaita-dark
        MODE=Dark
    fi

    # Signal apps to reload theme (optional but helps)
    dbus-send --session --dest=org.gtk.Settings --type=signal /org/gtk/Settings org.gtk.Settings.PropertiesChanged string:org.gnome.desktop.interface string:gtk-theme

    notify "$MODE"
}

case "$XDG_CURRENT_DESKTOP" in
    *COSMIC*) toggle_cosmic ;;
    *) toggle_gnome ;;
esac

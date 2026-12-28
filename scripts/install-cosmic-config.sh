#!/bin/bash

# Copy the tracked COSMIC config into $HOME. Not part of ./install; run it by hand.

DOTFILES=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

# Keyboard shortcuts
# Copied rather than linked because COSMIC Settings rewrites this file
shortcuts=$HOME/.config/cosmic/com.system76.CosmicSettings.Shortcuts/v1/custom
if [ -e "$shortcuts" ]; then
    echo "Skipping COSMIC shortcuts: $shortcuts already exists"
else
    echo "Copied COSMIC shortcuts"
    mkdir -p "$(dirname "$shortcuts")"
    cp $DOTFILES/cosmic/shortcuts-custom "$shortcuts"
fi

# Desktop settings and theme
# cosmic/home mirrors $HOME. These are copied, replacing what is there, and any
# file that differs is backed up first
cosmic_backup=$HOME/.local/state/dotfiles-backup/cosmic-$(date +%Y%m%d-%H%M%S)
while IFS= read -r -d '' source; do
    relative=${source#"$DOTFILES/cosmic/home/"}
    target=$HOME/$relative
    staged=$(mktemp)
    sed "s|__HOME__|$HOME|g" "$source" > "$staged"
    if ! cmp -s "$staged" "$target"; then
        if [ -e "$target" ]; then
            mkdir -p "$(dirname "$cosmic_backup/$relative")"
            cp "$target" "$cosmic_backup/$relative"
        fi
        mkdir -p "$(dirname "$target")"
        cp "$staged" "$target"
    fi
    rm "$staged"
done < <(find "$DOTFILES/cosmic/home" -type f -print0)
echo "Copied COSMIC desktop settings"
if [ -d "$cosmic_backup" ]; then
    echo "Previous COSMIC settings saved to $cosmic_backup"
fi

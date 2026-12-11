#!/bin/bash

# Install the Claude Code CLI and the Claude desktop app
# https://code.claude.com/docs/en/setup
# https://code.claude.com/docs/en/desktop-linux

set -euo pipefail

# Claude Code CLI
# Native installer: puts the binary in ~/.local/bin and auto-updates in the background
curl -fsSL https://claude.ai/install.sh | bash

# Claude desktop app
# Installed from Anthropic's apt repo; it does not self-update, so upgrades come with apt upgrade
KEYRING=/usr/share/keyrings/claude-desktop-archive-keyring.asc
KEY_FINGERPRINT=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE

sudo apt-get update
sudo apt-get install -y curl gnupg

sudo curl -fsSLo "$KEYRING" https://downloads.claude.ai/claude-desktop/key.asc

# Refuse to trust the repo unless the key is exactly the documented one
FINGERPRINTS=$(gpg --show-keys --with-colons "$KEYRING" | awk -F: '$1 == "fpr" { print $10 }')
if [ "$FINGERPRINTS" != "$KEY_FINGERPRINT" ]; then
    echo "Error: unexpected signing key fingerprint(s) in $KEYRING:" >&2
    echo "$FINGERPRINTS" >&2
    sudo rm -f "$KEYRING"
    exit 1
fi

echo "deb [arch=amd64,arm64 signed-by=$KEYRING] https://downloads.claude.ai/claude-desktop/apt/stable stable main" |
    sudo tee /etc/apt/sources.list.d/claude-desktop.list > /dev/null

sudo apt-get update
sudo apt-get install -y claude-desktop

"$HOME/.local/bin/claude" --version

#!/bin/bash

# Install the Ghostty terminal from the latest .deb release of
# https://github.com/mkasberg/ghostty-ubuntu

set -euo pipefail

source /etc/os-release

# Release assets are named ghostty_<version>_<arch>_<release>.deb, where
# <release> is the version number on Ubuntu (and derivatives like Pop!_OS)
# and the codename on Debian.
if [ "$ID" = "debian" ]; then
    RELEASE="$VERSION_CODENAME"
else
    RELEASE="$VERSION_ID"
fi
ARCH=$(dpkg --print-architecture)

GHOSTTY_DEB_URL=$(
    curl -fsSL https://api.github.com/repos/mkasberg/ghostty-ubuntu/releases/latest |
        grep -oP "https://github.com/mkasberg/ghostty-ubuntu/releases/download/[^\s/\"]+/ghostty_[^\s/_\"]+_${ARCH}_${RELEASE}\.deb" |
        head -1
) || true

if [ -z "$GHOSTTY_DEB_URL" ]; then
    echo "Error: no Ghostty .deb found for ${ARCH} / ${RELEASE}" >&2
    echo "See https://github.com/mkasberg/ghostty-ubuntu/releases/latest" >&2
    exit 1
fi

TMP_DIR=$(mktemp -d)
chmod 755 "$TMP_DIR"  # lets apt's sandbox user read the .deb
trap 'rm -rf "$TMP_DIR"' EXIT

GHOSTTY_DEB_FILE="$TMP_DIR/$(basename "$GHOSTTY_DEB_URL")"
echo "Downloading $GHOSTTY_DEB_URL"
curl -fL "$GHOSTTY_DEB_URL" -o "$GHOSTTY_DEB_FILE"

# apt (unlike dpkg -i) resolves the package's dependencies
sudo apt-get install -y "$GHOSTTY_DEB_FILE"

ghostty --version | head -1

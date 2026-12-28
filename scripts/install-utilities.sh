#!/usr/bin/env bash
set -euo pipefail

# Basic command line utilities. Safe to re-run.
packages=(
    curl
    fzf
    git
    jq
    restic
    ripgrep
    wget
    wl-clipboard
)

sudo apt update
sudo apt install -y "${packages[@]}"

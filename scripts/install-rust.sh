#!/bin/bash

# Install (or update) Rust via rustup
# https://rustup.rs
#
# PATH is configured in profile.d/202.path-cargo.sh

set -eo pipefail

# Compiling Rust programs needs a C linker
sudo apt-get install -y build-essential

# --no-modify-path stops the installer from appending to ~/.bash_profile and
# ~/.bashrc, which are symlinks into this repo
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path

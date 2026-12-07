#!/bin/bash

# Install (or update) the standalone pnpm
# https://pnpm.io/installation
#
# PNPM_HOME and PATH are configured in profile.d/207-path-node.sh

set -eo pipefail

export PNPM_HOME="$HOME/.local/share/pnpm"

# PNPM_NO_MODIFY_PATH stops the installer from appending to ~/.bashrc,
# which is a symlink into this repo
curl -fsSL https://get.pnpm.io/install.sh | PNPM_NO_MODIFY_PATH=1 sh -

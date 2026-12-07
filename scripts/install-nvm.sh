#!/bin/bash

# Install (or update) nvm, the Node version manager
# https://github.com/nvm-sh/nvm
#
# NVM_DIR and shell loading are configured in profile.d/207-path-node.sh

set -eo pipefail

# Determine the latest version of nvm
NVM_VERSION=$(curl -fsS "https://api.github.com/repos/nvm-sh/nvm/releases/latest" | \grep -Po '"tag_name": *"\K[^"]*')

export NVM_DIR="$HOME/.nvm"
mkdir -p "$NVM_DIR"

# PROFILE=/dev/null stops the installer from appending to ~/.bashrc,
# which is a symlink into this repo
curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh" | PROFILE=/dev/null bash

# Install the most recent Node LTS and make it the default.
# nvm.sh is not safe to run under `set -e`
set +e
\. "$NVM_DIR/nvm.sh" --no-use
nvm install --lts || exit 1

# Alias the exact version: 'lts/*' can move to a release that isn't installed yet
nvm alias default "$(nvm current)"

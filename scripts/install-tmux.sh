#!/bin/bash

# Build tmux from the release tarball and install it to /usr/local
set -euo pipefail

VERSION=3.8
SHA256=e79c699c7e949dccd0a4a125e17b8d1261e311b16979dbc8eb34542f3966d82e

# byacc provides the `yacc` command; apt can't install the virtual `yacc` package
sudo apt install -y build-essential byacc pkg-config libevent-dev libncurses-dev

# Build in a temporary directory that is removed on exit, even after a failure
BUILD_DIR=$(mktemp -d)
trap 'rm -rf "$BUILD_DIR"' EXIT
cd "$BUILD_DIR"

curl -fsSLO "https://github.com/tmux/tmux/releases/download/$VERSION/tmux-$VERSION.tar.gz"
echo "$SHA256  tmux-$VERSION.tar.gz" | sha256sum -c -

tar -xzf "tmux-$VERSION.tar.gz"
cd "tmux-$VERSION"
./configure
make -j"$(nproc)"
sudo make install

#!/bin/bash

# Add the release PGP keys:
sudo wget -O /usr/share/keyrings/syncthing-archive-keyring.gpg https://syncthing.net/release-key.gpg

# Add the "stable" channel to your APT sources:
echo "deb [signed-by=/usr/share/keyrings/syncthing-archive-keyring.gpg] https://apt.syncthing.net/ syncthing stable" | sudo tee /etc/apt/sources.list.d/syncthing.list

# Update and install syncthing:
sudo apt-get update
sudo apt-get install syncthing

# Enable the systemd user service shipped with the package
# (/usr/lib/systemd/user/syncthing.service) so it starts at login
systemctl --user enable --now syncthing.service

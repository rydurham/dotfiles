#!/bin/bash

# https://launchpad.net/~djpig/+archive/ubuntu/openvpn
sudo add-apt-repository ppa:djpig/openvpn
sudo apt update
sudo apt install openvpn3

# Without this, DNS servers pushed by the VPN are not applied
# See notes/openvpn-dns.md
sudo openvpn3-admin netcfg-service --config-set systemd-resolved yes

# openvpn3 config-import --config ~/path/to/config.ovpn --name gatsby --persistent
# openvpn3 session-start --config gatsby
# openvpn3 session-manage --config gatsby --disconnect

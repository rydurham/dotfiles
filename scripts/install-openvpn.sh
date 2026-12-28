#!/bin/bash

# Ubuntu's universe repo packages OpenVPN 3 Linux as openvpn3-client
sudo apt update
sudo apt install openvpn3-client

# Without this, DNS servers pushed by the VPN are not applied
# See notes/openvpn-dns.md
sudo openvpn3-admin netcfg-service --config-set systemd-resolved yes

# openvpn3 config-import --config ~/path/to/config.ovpn --name gatsby --persistent
# openvpn3 session-start --config gatsby
# openvpn3 session-manage --config gatsby --disconnect

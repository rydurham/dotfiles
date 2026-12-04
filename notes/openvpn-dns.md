# OpenVPN DNS

## Symptom

The VPN connects, but internal hostnames don't resolve. The journal shows:

    Failed adding DNS server: No DNS resolver configured

## Fix

Tell the OpenVPN 3 network service to use systemd-resolved. This is a system
setting, so it can't be set in the `.ovpn` profile.
`scripts/install-openvpn.sh` runs it on a new machine.

    sudo openvpn3-admin netcfg-service --config-set systemd-resolved yes

If the VPN is already connected, restart the service to apply the change:

    gatsby stop
    sudo pkill -f openvpn3-service-netcfg
    gatsby start

## VPN profile

The `.ovpn` file is not kept in this repo. Store it securely, copy it to
`~/.config/openvpn/` and run `gatsby config` to import it.

## Verify

    resolvectl status tun0
    resolvectl query <internal-hostname>

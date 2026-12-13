#!/usr/bin/env bash

source "$(dirname "$0")/common.sh"

require_root

if [[ "${1:-}" != "--yes" ]]; then
	read -r -p "Remove wg0, the openvpn_community nftables table, server keys, and local peer state? [y/N] " answer
	[[ "$answer" =~ ^[Yy]$ ]] || { echo "Uninstall cancelled."; exit 0; }
fi

"$WG_BIN"-quick down "$WG_DEVICE" >/dev/null 2>&1 || true
nft delete table inet openvpn_community >/dev/null 2>&1 || true

rm -f /etc/sysctl.d/99-openvpn-community.conf
if [[ -f /var/backups/openvpn-community/wireguard/99-openvpn-community.conf.pre-install ]]; then
	cp -a /var/backups/openvpn-community/wireguard/99-openvpn-community.conf.pre-install \
		/etc/sysctl.d/99-openvpn-community.conf
	sysctl --system >/dev/null
else
	sysctl -w net.ipv4.ip_forward=0 >/dev/null
fi

rm -f "$WG_CONFIG" /etc/wireguard/server-private.key /etc/wireguard/server-public.key
rm -rf "$WG_STATE_DIR"

echo "Removed the local WireGuard gateway configuration."

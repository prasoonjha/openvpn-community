#!/usr/bin/env bash

source "$(dirname "$0")/common.sh"

require_root

if [[ -r /etc/os-release ]]; then
	source /etc/os-release
	[[ "$ID" == "ubuntu" ]] || fail "this installer supports Ubuntu Linux only"
else
	fail "cannot detect the Linux distribution"
fi

read -r -p "This explicitly enables IPv4 forwarding, nftables NAT, and UDP port ${WG_PORT}. Continue? [y/N] " answer
[[ "$answer" =~ ^[Yy]$ ]] || { echo "Installation cancelled."; exit 0; }

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y wireguard wireguard-tools nftables iproute2

command -v nft >/dev/null 2>&1 || fail "nftables is required"
command -v "$WG_BIN" >/dev/null 2>&1 || fail "wireguard-tools (wg) is required"
command -v ip >/dev/null 2>&1 || fail "iproute2 is required"

install -d -m 700 /etc/wireguard
install -d -m 700 "$WG_STATE_DIR"
touch "$WG_PEERS_FILE"
chmod 600 "$WG_PEERS_FILE"

SERVER_PRIVATE="/etc/wireguard/server-private.key"
SERVER_PUBLIC="/etc/wireguard/server-public.key"

if [[ ! -s "$SERVER_PRIVATE" ]]; then
	"$WG_BIN" genkey >"$SERVER_PRIVATE"
	chmod 600 "$SERVER_PRIVATE"
fi
"$WG_BIN" pubkey <"$SERVER_PRIVATE" >"$SERVER_PUBLIC"
chmod 600 "$SERVER_PUBLIC"

WAN_INTERFACE="$(ip -4 route show default 0.0.0.0/0 | awk '{print $5; exit}')"
[[ -n "$WAN_INTERFACE" ]] || fail "could not detect the IPv4 default route interface"
[[ "$WAN_INTERFACE" =~ ^[A-Za-z0-9_.:-]+$ ]] || fail "invalid detected network interface"

install -d -m 755 /var/backups/openvpn-community/wireguard
if [[ -f "$WG_CONFIG" ]]; then
	cp -a "$WG_CONFIG" "/var/backups/openvpn-community/wireguard/wg0.conf.pre-install"
fi
if [[ -f /etc/sysctl.d/99-openvpn-community.conf ]]; then
	cp -a /etc/sysctl.d/99-openvpn-community.conf \
		"/var/backups/openvpn-community/wireguard/99-openvpn-community.conf.pre-install"
fi

cat >"$WG_CONFIG" <<EOF
[Interface]
Address = ${WG_ADDRESS}
ListenPort = ${WG_PORT}
PrivateKey = $(cat "$SERVER_PRIVATE")
SaveConfig = false
EOF
chmod 600 "$WG_CONFIG"

cat >/etc/sysctl.d/99-openvpn-community.conf <<'EOF'
net.ipv4.ip_forward=1
EOF
sysctl -w net.ipv4.ip_forward=1 >/dev/null

nft delete table inet openvpn_community >/dev/null 2>&1 || true
nft -f - <<EOF
table inet openvpn_community {
	chain input {
		type filter hook input priority filter
		udp dport ${WG_PORT} ct state new accept
	}

	chain forward {
		type filter hook forward priority filter
		iifname "wg0" meta nfproto ipv6 drop
		iifname "wg0" ip saddr ${WG_NETWORK} ct state established,related,new accept
		oifname "wg0" ip daddr ${WG_NETWORK} ct state established,related accept
		iifname "wg0" ip saddr ${WG_NETWORK} drop
	}

	chain postrouting {
		type nat hook postrouting priority srcnat
		ip saddr ${WG_NETWORK} oifname "${WAN_INTERFACE}" masquerade
	}
}
EOF

"$WG_BIN"-quick down "$WG_DEVICE" >/dev/null 2>&1 || true
"$WG_BIN"-quick up "$WG_CONFIG" >/dev/null

echo
echo "WireGuard gateway installed."
echo "Server public key: $(cat "$SERVER_PUBLIC")"
echo "Interface: ${WG_ADDRESS} on UDP ${WG_PORT}"
echo "WAN interface: ${WAN_INTERFACE}"
echo "Server private key is stored only at ${SERVER_PRIVATE} with mode 0600."

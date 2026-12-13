#!/usr/bin/env bash

set -Eeuo pipefail
umask 077

WG_DEVICE="${WG_DEVICE:-wg0}"
WG_ADDRESS="10.8.0.1/24"
WG_NETWORK="10.8.0.0/24"
WG_PORT="${WG_PORT:-51820}"
WG_CONFIG="${WG_CONFIG:-/etc/wireguard/${WG_DEVICE}.conf}"
WG_STATE_DIR="${WG_STATE_DIR:-/var/lib/openvpn-community/wireguard}"
WG_PEERS_FILE="${WG_PEERS_FILE:-${WG_STATE_DIR}/peers.tsv}"
WG_BIN="${WG_BIN:-wg}"

fail() {
	echo "Error: $*" >&2
	exit 1
}

require_root() {
	if [[ "$(id -u)" -ne 0 ]]; then
		if [[ "${WG_TEST_MODE:-}" == "1" && -n "${WG_CONFIG:-}" && -n "${WG_STATE_DIR:-}" ]]; then
			return
		fi
		fail "run as root (use sudo)"
	fi
}

validate_name() {
	[[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$ ]] ||
		fail "peer name must be 1-64 characters: letters, numbers, dot, underscore, or hyphen"
}

validate_address() {
	local address="$1"
	IFS=. read -r octet1 octet2 octet3 octet4 <<<"$address"
	[[ "$octet1" == "10" && "$octet2" == "8" && "$octet3" == "0" ]] ||
		fail "client address must be inside 10.8.0.0/24"
	[[ "$octet4" =~ ^[0-9]+$ ]] && (( octet4 >= 2 && octet4 <= 254 )) ||
		fail "client address must be between 10.8.0.2 and 10.8.0.254"
}

validate_public_key() {
	local key="$1"
	[[ "$key" =~ ^[A-Za-z0-9+/]{43}=$ ]] ||
		fail "invalid WireGuard public key"
}

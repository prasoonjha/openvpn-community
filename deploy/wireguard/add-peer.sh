#!/usr/bin/env bash

source "$(dirname "$0")/common.sh"

require_root

usage() {
	echo "Usage: $0 --name NAME --public-key PUBLIC_KEY"
}

NAME=""
PUBLIC_KEY=""
while [[ $# -gt 0 ]]; do
	case "$1" in
		--name) NAME="${2:-}"; shift 2 ;;
		--public-key) PUBLIC_KEY="${2:-}"; shift 2 ;;
		-h|--help) usage; exit 0 ;;
		*) fail "unknown argument: $1" ;;
	esac
done

validate_name "$NAME"
validate_public_key "$PUBLIC_KEY"

install -d -m 700 "$WG_STATE_DIR"
touch "$WG_PEERS_FILE"

existing="$(awk -F '\t' -v name="$NAME" '$1 == name {print}' "$WG_PEERS_FILE")"
if [[ -n "$existing" ]]; then
	IFS=$'\t' read -r existing_name existing_address existing_key <<<"$existing"
	[[ "$existing_key" == "$PUBLIC_KEY" ]] || fail "peer name already exists with a different public key"
	"$WG_BIN" set "$WG_DEVICE" peer "$PUBLIC_KEY" allowed-ips "${existing_address}/32"
	echo "$existing_address"
	exit 0
fi

for octet in $(seq 2 254); do
	address="10.8.0.${octet}"
	if ! awk -F '\t' -v address="$address" '$2 == address {found=1} END {exit !found}' "$WG_PEERS_FILE"; then
		CLIENT_ADDRESS="$address"
		break
	fi
done
[[ -n "${CLIENT_ADDRESS:-}" ]] || fail "no client addresses remain"

printf '%s\t%s\t%s\n' "$NAME" "$CLIENT_ADDRESS" "$PUBLIC_KEY" >>"$WG_PEERS_FILE"
"$WG_BIN" set "$WG_DEVICE" peer "$PUBLIC_KEY" allowed-ips "${CLIENT_ADDRESS}/32"

{
	cat "$WG_CONFIG"
} >"${WG_CONFIG}.tmp"

while IFS=$'\t' read -r peer_name peer_address peer_key; do
	[[ -n "$peer_name" ]] || continue
	cat >>"${WG_CONFIG}.tmp" <<EOF

[Peer]
# $peer_name
PublicKey = $peer_key
AllowedIPs = ${peer_address}/32
EOF
done <"$WG_PEERS_FILE"
chmod 600 "${WG_CONFIG}.tmp"
mv "${WG_CONFIG}.tmp" "$WG_CONFIG"

echo "$CLIENT_ADDRESS"

#!/usr/bin/env bash

source "$(dirname "$0")/common.sh"

require_root

usage() {
	echo "Usage: $0 --name NAME"
}

NAME=""
while [[ $# -gt 0 ]]; do
	case "$1" in
		--name) NAME="${2:-}"; shift 2 ;;
		-h|--help) usage; exit 0 ;;
		*) fail "unknown argument: $1" ;;
	esac
done

validate_name "$NAME"

[[ -f "$WG_PEERS_FILE" ]] || fail "peer state file does not exist"
PUBLIC_KEY="$(awk -F '\t' -v name="$NAME" '$1 == name {print $3}' "$WG_PEERS_FILE")"
[[ -n "$PUBLIC_KEY" ]] || fail "peer not found: $NAME"

tmp="${WG_PEERS_FILE}.tmp"
awk -F '\t' -v name="$NAME" '$1 != name' "$WG_PEERS_FILE" >"$tmp"
chmod 600 "$tmp"
mv "$tmp" "$WG_PEERS_FILE"

"$WG_BIN" set "$WG_DEVICE" peer "$PUBLIC_KEY" remove >/dev/null

{
	awk '/^\[Peer\]/{exit}{print}' "$WG_CONFIG"

	while IFS=$'\t' read -r peer_name peer_address peer_key; do
		[[ -n "$peer_name" ]] || continue
		cat <<EOF

[Peer]
# $peer_name
PublicKey = $peer_key
AllowedIPs = ${peer_address}/32
EOF
	done <"$WG_PEERS_FILE"
} >"${WG_CONFIG}.tmp"
chmod 600 "${WG_CONFIG}.tmp"
mv "${WG_CONFIG}.tmp" "$WG_CONFIG"

echo "Revoked peer: $NAME"

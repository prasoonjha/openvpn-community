#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cat >"$TMP/wg" <<'EOF'
#!/usr/bin/env bash
set -e
case "$1" in
	genkey)
		echo "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
		;;
	pubkey)
		cat >/dev/null
		echo "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB="
		;;
	set)
		exit 0
		;;
esac
EOF
chmod 700 "$TMP/wg"

export WG_BIN="$TMP/wg"
export CLIENT_OUTPUT_DIR="$TMP/clients/alice"
"$ROOT/generate-client-conf.sh" \
	--name alice \
	--address 10.8.0.2 \
	--server-public-key "CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC=" \
	--server-endpoint "203.0.113.10:51820" \
	--dns "1.1.1.1"

CONF="$TMP/clients/alice/alice.conf"
PRIVATE="$TMP/clients/alice/alice-private.key"
PUBLIC="$TMP/clients/alice/alice-public.key"

grep -Fx "Address = 10.8.0.2/32" "$CONF" >/dev/null
grep -Fx "PrivateKey = AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=" "$CONF" >/dev/null
grep -Fx "PublicKey = CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC=" "$CONF" >/dev/null
grep -Fx "AllowedIPs = 0.0.0.0/0" "$CONF" >/dev/null
grep -Fx "Endpoint = 203.0.113.10:51820" "$CONF" >/dev/null
[[ "$(stat -c '%a' "$PRIVATE" 2>/dev/null || stat -f '%Lp' "$PRIVATE")" == "600" ]]
[[ "$(cat "$PUBLIC")" == "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB=" ]]

mkdir -p "$TMP/etc/wireguard" "$TMP/state"
WG_CONFIG="$TMP/etc/wireguard/wg0.conf"
WG_PEERS_FILE="$TMP/state/peers.tsv"
WG_STATE_DIR="$TMP/state"
export WG_CONFIG WG_PEERS_FILE WG_STATE_DIR

cat >"$WG_CONFIG" <<'EOF'
[Interface]
Address = 10.8.0.1/24
ListenPort = 51820
PrivateKey = SERVER_PRIVATE_KEY_PLACEHOLDER
SaveConfig = false
EOF

export WG_TEST_MODE=1

address="$(
	"$ROOT/add-peer.sh" \
		--name alice \
		--public-key "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB="
)"
[[ "$address" == "10.8.0.2" ]]
grep -Fx "10.8.0.2/32" <(awk '/AllowedIPs/{print $3}' "$WG_CONFIG") >/dev/null

second="$(
	"$ROOT/add-peer.sh" \
		--name bob \
		--public-key "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD="
)"
[[ "$second" == "10.8.0.3" ]]
"$ROOT/revoke-peer.sh" --name alice >/dev/null
[[ "$(awk -F '\t' '$1=="alice"{n++} END{print n+0}' "$WG_PEERS_FILE")" == "0" ]]
grep -F "bob" "$WG_PEERS_FILE" >/dev/null

bash -n "$ROOT"/*.sh "$ROOT"/tests/*.sh

echo "WireGuard script tests passed"

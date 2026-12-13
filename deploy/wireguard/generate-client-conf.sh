#!/usr/bin/env bash

source "$(dirname "$0")/common.sh"

usage() {
	cat <<EOF
Usage:
  $0 --name NAME --address 10.8.0.N --server-public-key KEY --server-endpoint HOST[:PORT] [--dns DNS]

Run this script on the administrator's macOS or local Linux machine.
It creates client private/public keys locally and never sends private keys to the server.
EOF
}

NAME=""
ADDRESS=""
SERVER_PUBLIC_KEY=""
SERVER_ENDPOINT=""
DNS="1.1.1.1"
while [[ $# -gt 0 ]]; do
	case "$1" in
		--name) NAME="${2:-}"; shift 2 ;;
		--address) ADDRESS="${2:-}"; shift 2 ;;
		--server-public-key) SERVER_PUBLIC_KEY="${2:-}"; shift 2 ;;
		--server-endpoint) SERVER_ENDPOINT="${2:-}"; shift 2 ;;
		--dns) DNS="${2:-}"; shift 2 ;;
		-h|--help) usage; exit 0 ;;
		*) fail "unknown argument: $1" ;;
	esac
done

validate_name "$NAME"
validate_address "$ADDRESS"
validate_public_key "$SERVER_PUBLIC_KEY"
[[ "$SERVER_ENDPOINT" =~ ^[A-Za-z0-9._:-]+$ ]] ||
	fail "invalid server endpoint"
[[ "$SERVER_ENDPOINT" != *:*:* || "$SERVER_ENDPOINT" =~ ^\[.*\]:[0-9]+$ ]] ||
	fail "IPv6 endpoints must use [address]:port form"
[[ "$DNS" =~ ^[A-Za-z0-9._:-]+$ ]] ||
	fail "invalid DNS setting"

command -v "$WG_BIN" >/dev/null 2>&1 ||
	fail "wireguard-tools (wg) is required on the administrator machine"

OUT_DIR="${CLIENT_OUTPUT_DIR:-$(dirname "$0")/clients/$NAME}"
mkdir -p "$OUT_DIR"
chmod 700 "$OUT_DIR"

PRIVATE_KEY="${OUT_DIR}/${NAME}-private.key"
PUBLIC_KEY="${OUT_DIR}/${NAME}-public.key"
CONF="${OUT_DIR}/${NAME}.conf"

"$WG_BIN" genkey >"$PRIVATE_KEY"
chmod 600 "$PRIVATE_KEY"
"$WG_BIN" pubkey <"$PRIVATE_KEY" >"$PUBLIC_KEY"
chmod 600 "$PUBLIC_KEY"

cat >"$CONF" <<EOF
[Interface]
Address = ${ADDRESS}/32
PrivateKey = $(cat "$PRIVATE_KEY")
DNS = ${DNS}

[Peer]
PublicKey = ${SERVER_PUBLIC_KEY}
Endpoint = ${SERVER_ENDPOINT}
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
EOF
chmod 600 "$CONF"

echo "Generated locally:"
echo "  Private key: ${PRIVATE_KEY}"
echo "  Public key:  ${PUBLIC_KEY}"
echo "  Config:      ${CONF}"
echo
echo "Client public key (provide this to the Ubuntu gateway administrator):"
cat "$PUBLIC_KEY"

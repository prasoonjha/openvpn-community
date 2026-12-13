#!/usr/bin/env bash

source "$(dirname "$0")/common.sh"

require_root

printf 'NAME\tADDRESS\tPUBLIC_KEY\n'
if [[ -f "$WG_PEERS_FILE" ]]; then
	cat "$WG_PEERS_FILE"
fi

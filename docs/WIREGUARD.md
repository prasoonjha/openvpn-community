# WireGuard Ubuntu gateway operations

> The scripts below are for a dedicated Ubuntu gateway. They are not deployed or run
> by Docker Compose, and they must not be copied onto the public control plane.
> The development environment is macOS; do not execute Ubuntu gateway scripts on macOS.

## Control plane versus data plane

- The public control plane stores account, authorization, and configuration intent.
- The VPN data plane is a separately secured Ubuntu Linux gateway using WireGuard.
- Peer administration is local to the gateway administrator. It has no HTTP API and
  uses no shell command exposed by the Go API.
- The gateway must continue forwarding existing traffic if the control plane is offline.
- Client private keys are generated and retained on the administrator or client device.
  The gateway stores only client public keys and tunnel addresses.

## Ubuntu prerequisites

Use Ubuntu 22.04 or 24.04 on a dedicated or isolated host. The host needs:

- SSH key-only administration from an approved management network.
- A public or provider-static IPv4 address.
- UDP port `51820` allowed from the internet.
- Outbound IPv4 DNS and internet forwarding allowed.
- nftables available.

Do not expose PostgreSQL, Docker, SSH management ports, or control-plane administration
to the public VPN interface.

## Installation

Copy `deploy/wireguard/` to the Ubuntu gateway and run:

```bash
cd deploy/wireguard
sudo ./install-ubuntu.sh
sudo ./list-peers.sh
```

The installer:

1. Installs `wireguard`, `wireguard-tools`, `nftables`, and `iproute2`.
2. Generates `/etc/wireguard/server-private.key` once with `wg genkey`.
3. Derives the server public key locally.
4. Creates `/etc/wireguard/wg0.conf` with address `10.8.0.1/24`.
5. Enables IPv4 forwarding.
6. Adds nftables NAT and UDP `51820` rules.
7. Starts `wg0`.

The installer is idempotent: it reuses the server private key, replaces the
`openvpn_community` named nftables table, and keeps the existing peer state.

No generated key is printed except the server public key. Server private keys have mode
`0600`; `/etc/wireguard/wg0.conf` and peer state also have restrictive permissions.

## Cloud and network firewall

Before testing, allow:

- Inbound UDP `51820` to the gateway.
- Outbound UDP/TCP DNS and TCP/UDP internet traffic from the gateway, if the host policy
  requires explicit egress rules.
- Return traffic established by nftables connection tracking.

Do not open TCP `51820`. Do not expose `wg0` management services. If a cloud provider
has an external firewall, add UDP `51820` there as well as on nftables.

## Adding a client

Generate and download the client configuration locally on the administrator's macOS
machine:

```bash
brew install wireguard-tools
cd deploy/wireguard
./generate-client-conf.sh \
  --name alice-laptop \
  --address 10.8.0.2 \
  --server-public-key "<SERVER_PUBLIC_KEY>" \
  --server-endpoint "<PUBLIC_IPV4>:51820" \
  --dns 1.1.1.1
```

This creates:

```text
deploy/wireguard/clients/alice-laptop/alice-laptop.conf
deploy/wireguard/clients/alice-laptop/alice-laptop-private.key
deploy/wireguard/clients/alice-laptop/alice-laptop-public.key
```

The private key remains in the output directory on the administrator machine. Send only
the public key to the gateway over an approved local or authenticated channel.

Install the public key on the Ubuntu gateway:

```bash
sudo ./add-peer.sh \
  --name alice-laptop \
  --public-key "<ALICE_PUBLIC_KEY>"
```

The script assigns the next available address starting at `10.8.0.2`, stores only the
public key and address in `/var/lib/openvpn-community/wireguard/peers.tsv`, and adds the
peer to `wg0`. Verify the returned address matches the address used in the local client
configuration.

Re-run `add-peer.sh` for an existing name and public key to return its address
idempotently. A changed public key for the same name is rejected.

## Listing and revoking

```bash
sudo ./list-peers.sh
sudo ./revoke-peer.sh --name alice-laptop
```

Revocation removes the public key from `wg0` and peer state immediately. Confirm
revocation with `sudo wg show wg0 peers`.

## macOS and mobile import

Keep the `.conf` file private. Do not send it by insecure email or place its private key
in a public repository.

### macOS WireGuard app

1. Open the official WireGuard app.
2. Choose **Add Tunnel** or **Import Tunnel(s) from File**.
3. Select `alice-laptop.conf`.
4. Review the endpoint and activate the tunnel.

### iPhone or iPad

1. Open the official WireGuard app.
2. Choose **Add a Tunnel** and **Create from file or archive**.
3. Transfer the `.conf` file securely, then select it.
4. Activate the tunnel.

### Android

1. Open the official WireGuard app.
2. Tap **+**, then **Import from file or archive**.
3. Transfer the `.conf` file securely, then select it.
4. Activate the tunnel.

## IPv6 leak prevention

This implementation provides no IPv6 VPN tunnel and must not be described as IPv6-safe.
The gateway currently:

- Assigns only `10.8.0.x/32` IPv4 client addresses.
- Generates client configurations with only `AllowedIPs = 0.0.0.0/0`.
- Drops IPv6 traffic arriving from `wg0` in nftables.
- Does not configure an IPv6 WG peer range or IPv6 NAT.

Before relying on this setup, explicitly disable or block IPv6 on each client platform
and test that IPv6 connectivity becomes unavailable while the tunnel is active. If IPv6
must remain available, implement and test a complete IPv6 tunnel and leak policy in a
future milestone; do not claim protection until those tests pass.

## Rollback and uninstall

The installer backs up an existing `wg0.conf` and sysctl file under
`/var/backups/openvpn-community/wireguard/`.

Remove the gateway explicitly:

```bash
sudo ./uninstall-ubuntu.sh
# or, for automation after a prior explicit review:
sudo ./uninstall-ubuntu.sh --yes
```

Uninstall disables `wg0`, removes the named nftables table, restores or resets the
IPv4-forwarding sysctl, and removes local server keys and peer state. It does not remove
Ubuntu packages or cloud-provider firewall rules. Remove those separately.

## Tests

The script tests run on macOS or Linux and do not require or modify a real gateway:

```bash
bash deploy/wireguard/tests/run-tests.sh
```

The tests validate key generation commands through a mock `wg`, local key file modes,
client configuration fields, address allocation, peer listing state, and revocation.
They also run `bash -n` over all gateway scripts.

WireGuard client syntax can be checked on a host with `wg-quick`:

```bash
sudo wg-quick strip deploy/wireguard/clients/alice-laptop/alice-laptop.conf
```

## Two-device end-to-end test

Use two devices on separate networks: the gateway and a client phone or laptop. Do not
use the first device to hide gateway/routing mistakes.

1. Install and confirm the gateway.
2. Record the gateway public IPv4 address and DNS provider.
3. Create one peer with `generate-client-conf.sh` and `add-peer.sh`.
4. Import the `.conf` using the official client and activate it.
5. Run `ping -c 4 10.8.0.1` from the client.
6. Run `curl https://api.ipify.org` or a trusted equivalent before and after; confirm
   the public IP changes to the gateway's public IP.
7. Query DNS with `dig +short example.com` or a platform equivalent, and verify DNS
   resolution before and after. To test DNS privacy, compare the expected resolver or
   provider with a known public DNS configuration.
8. Run `ip route` or `route -n` and confirm IPv4 traffic has an allowed route through
   WireGuard. Compare `AllowedIPs` behavior.
9. Visit an IPv6 test site. It must not be assumed protected; with IPv6 disabled or
   blocked on the client, confirm no IPv6 egress is present.
10. Revoke the peer on the gateway and wait for the existing handshake timeout.
11. Confirm the client can no longer reach `10.8.0.1` or the internet and that
    `sudo wg show wg0 peers` no longer contains the public key.
12. Disconnect the control plane process or database and confirm the existing tunnel
    continues forwarding, because this milestone has no control-plane dependency.

Record test date, gateway and client OS versions, public IP, DNS resolver, routing
output, IPv6 test result, revocation result, and the exact nftables/wg configuration
before declaring the environment usable for further testing.

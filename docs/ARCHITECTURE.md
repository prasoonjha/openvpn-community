# Architecture notes

## Separation of concerns

- **Control plane:** identity, device inventory, gateway selection and configuration delivery.
- **Data plane:** WireGuard tunnels, IP forwarding, NAT, DNS and firewall enforcement.

Existing tunnels should keep forwarding if the control plane is temporarily unavailable.
The gateway agent must not be a general-purpose remote shell.

## Key handling

WireGuard private keys are created on the client. The client sends its public key to the
control plane. The control plane authorizes the device and asks a mutually authenticated
gateway agent to add the public key as a peer. Configuration responses contain the
gateway public key, endpoint, assigned tunnel address and DNS settings—not client secrets.

## Local scaffold

The current Compose setup is for application development only. The listed gateway is
synthetic. PostgreSQL stores gateway metadata, while the API migration runner owns the
schema and seed data. The API remains on the control-plane side and does not configure
tunnels or privileged host networking.

## Production prerequisites

- Dedicated Linux gateway host, preferably separate from the control plane.
- Restricted management plane and authenticated gateway-agent channel.
- Explicit IPv4 and IPv6 policy; no accidental tunnel bypass.
- DNS leak tests and kill-switch behaviour tests.
- Per-device address allocation and revocation.
- Quota enforcement that cannot be bypassed by reconnecting.
- Abuse handling, incident response, privacy notice and GDPR assessment.
- Backups, patching, monitoring and capacity planning.

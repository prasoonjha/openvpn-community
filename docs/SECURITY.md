# Security checklist before any public beta

- [ ] Threat model and data-flow diagram reviewed.
- [ ] Authentication and authorization implemented and tested.
- [ ] Client private keys never leave client devices.
- [ ] Gateway agent uses mutual authentication and a narrow command allowlist.
- [ ] Public API cannot execute shell commands or modify arbitrary host networking.
- [ ] Database and admin interfaces are not internet-accessible.
- [ ] SSH access is key-only and restricted.
- [ ] IPv4 routing and NAT tested.
- [ ] IPv6 tunnel or client-side block implemented and tested; the current milestone
  does not claim tested IPv6 protection.
- [ ] DNS leak tests pass on supported clients.
- [ ] Peer revocation is tested and takes effect promptly.
- [ ] Rate limits, device limits and abuse response are in place.
- [ ] Minimal telemetry and retention periods are documented.
- [ ] Privacy notice, terms and GDPR obligations reviewed.
- [ ] Backups and recovery procedure tested.
- [ ] External security review completed.

Never deploy this scaffold as a public VPN gateway in its current state.

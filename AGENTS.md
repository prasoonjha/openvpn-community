# Instructions for Codex

You are working in an early-stage open-source VPN control-plane project.

## Product principles

- Use WireGuard; do not invent a VPN protocol or cryptography.
- Keep the control plane separate from the VPN data plane.
- Client private keys must be generated and retained on the client device.
- The server should receive public keys only.
- Never store browsing history, DNS query history, packet contents, or traffic destinations.
- Do not claim anonymity or promise unlimited/free service.
- Do not expose Docker, PostgreSQL, gateway administration, or privileged host APIs publicly.

## Engineering rules

- Keep the project small and understandable. Avoid Kubernetes and unnecessary microservices.
- Go standard library is preferred for the initial API.
- Validate all input and return consistent JSON errors.
- Add tests for every new API behaviour.
- Use parameterized SQL; never concatenate user input into SQL.
- Keep secrets in environment variables; never commit `.env`.
- Do not add a feature that runs privileged host commands from the public API.
- Any future gateway agent must authenticate to the control plane and expose a narrow allowlisted interface.
- Do not implement firewall or routing changes without documenting threat model, rollback and tests.
- Keep README setup instructions accurate.

## Before changing code

1. Inspect the existing implementation.
2. Explain the smallest safe change.
3. Implement it with tests.
4. Run relevant tests and report what passed and what did not.

## Current scope

This repository is a local development scaffold only. It has no real VPN tunnel and must not be presented as production-ready.

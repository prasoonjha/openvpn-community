# OpenVPN Community — local development starter

A Codex-ready starter repository for an open-source, community-funded WireGuard VPN service.

> **Important:** This repository is a local development scaffold, not a production VPN.
> It runs a small Go API, PostgreSQL, and a React/Vite dashboard. It does **not** create
> a VPN tunnel, forward internet traffic, or expose a public VPN gateway. Those features
> require a separately secured Linux gateway and careful network/security testing.

## Requirements

- Docker Desktop (or Docker Engine + Compose)
- Git
- Codex (optional, for continuing development)
- Node.js 20+ and Go 1.22+ only if you want to run the frontend/API outside Docker

## Start locally

```bash
cp .env.example .env
docker compose up --build
```

Open:

- Dashboard: http://localhost:5173
- API health: http://localhost:8080/health
- API gateways: http://localhost:8080/api/v1/gateways

Stop:

```bash
docker compose down
```

Remove the local database volume too:

```bash
docker compose down -v
```

## Repository layout

```text
apps/web/                 React + Vite dashboard
services/api/              Go HTTP API
deploy/                    Docker Compose and database initialization
deploy/wireguard/          Ubuntu gateway scripts and tests
docs/                      Architecture and security notes
AGENTS.md                  Instructions for Codex
```

## What works today

- Local Docker Compose development environment
- Go API health endpoint
- PostgreSQL-backed gateway listing endpoint with a clearly labelled demo gateway
- Embedded, idempotent SQL migrations run by the API at startup
- React dashboard that calls the API
- PostgreSQL service ready for the next implementation milestone
- Ubuntu WireGuard gateway scripts for installation and local peer management

## What is deliberately not implemented

- User registration/login and account/device provisioning through the public API
- Public HTTP peer management
- Public API control of routing, NAT, DNS or firewall rules
- Bandwidth accounting or quota enforcement
- Public deployment

Do not expose this starter to the public internet. Before adding real VPN functionality,
implement authentication, authorization, gateway-agent authentication, audit-safe
operational telemetry, abuse controls, IPv4/IPv6 leak protection, and security tests.

## Milestone 1 implementation

- The Go API uses `pgx` and `DATABASE_URL` to connect to PostgreSQL.
- Embedded SQL migrations run transactionally and idempotently at API startup.
- Gateway data is accessed through a repository interface and service layer.
- `GET /api/v1/gateways` reads database-backed gateway records.
- Unit tests cover health, gateway HTTP responses, service behavior and error propagation.
- The optional PostgreSQL integration test is enabled with `TEST_DATABASE_URL`.

## Useful development commands

```bash
# API tests
cd services/api && go test ./...

# PostgreSQL integration test (start Compose first)
docker compose up -d db
TEST_DATABASE_URL='postgres://vpn:local-only-change-me@localhost:5432/vpn_dev?sslmode=disable' \
  bash -c 'cd services/api && go test ./...'

# Frontend development outside Docker
cd apps/web && npm install && npm run dev

# Inspect running services
docker compose ps
docker compose logs -f api

# WireGuard gateway scripts (Ubuntu only)
bash deploy/wireguard/tests/run-tests.sh
```

## Milestone 2: Basic WireGuard gateway

Ubuntu gateway installation and peer-management scripts are under
[`deploy/wireguard/`](/Users/prasoonjha/Downloads/openvpn-community/deploy/wireguard).
These scripts implement an IPv4-only, local-administrator gateway scaffold. They do not
use the public HTTP API and do not add real VPN support to the dashboard.

See [WireGuard gateway operations](/Users/prasoonjha/Downloads/openvpn-community/docs/WIREGUARD.md)
for installation, client configuration, macOS/mobile import, firewall, rollback, and
end-to-end testing instructions.

## Next milestones

1. Add account authentication and device ownership checks.
2. Build a gateway agent with a narrow, authenticated command interface.
3. Implement WireGuard peer lifecycle on a dedicated Linux gateway.
4. Add integration tests for routing, DNS leaks, IPv6 behaviour and revocation.
5. Only then run a small, invitation-only beta.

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
docs/                      Architecture and security notes
AGENTS.md                  Instructions for Codex
```

## What works today

- Local Docker Compose development environment
- Go API health endpoint
- Gateway listing endpoint with a clearly labelled demo gateway
- React dashboard that calls the API
- PostgreSQL service ready for the next implementation milestone

## What is deliberately not implemented

- User registration/login
- Device/key provisioning
- WireGuard peer creation
- VPN routing, NAT, DNS or firewall rules
- Bandwidth accounting or quota enforcement
- Public deployment

Do not expose this starter to the public internet. Before adding real VPN functionality,
implement authentication, authorization, gateway-agent authentication, audit-safe
operational telemetry, abuse controls, IPv4/IPv6 leak protection, and security tests.

## Useful development commands

```bash
# API tests
cd services/api && go test ./...

# Frontend development outside Docker
cd apps/web && npm install && npm run dev

# Inspect running services
docker compose ps
docker compose logs -f api
```

## Next milestones

1. Add database migrations and repository layer.
2. Add account authentication and device ownership checks.
3. Build a gateway agent with a narrow, authenticated command interface.
4. Implement WireGuard peer lifecycle on a dedicated Linux gateway.
5. Add integration tests for routing, DNS leaks, IPv6 behaviour and revocation.
6. Only then run a small, invitation-only beta.

# n8n Setup Guide — TOOLVERSE Autonomous AI Application Factory

`n8n` and `docker` were not detected in the local Windows environment during inspection. All 6 workflows under `automation/n8n/workflows/` are import-ready JSON definitions kept **inactive by default** until you install n8n and configure credentials.

## Option 1 — Run n8n Locally (Free, Zero Budget)

Using `npx` (requires Node.js 20+; this machine has `v26.15.0`):

```powershell
npx n8n
```

Open `http://localhost:5678`, finish local owner setup, and import the 6 files from `automation/n8n/workflows/`:

1. `workflow-a-opportunity-discovery.json`
2. `workflow-b-product-planning.json`
3. `workflow-c-application-development.json`
4. `workflow-d-quality-assurance.json`
5. `workflow-e-deployment.json`
6. `workflow-f-performance-monitoring.json`

## Option 2 — Docker Compose (Recommended for Always-On)

Install Docker Desktop or deploy n8n on a free-tier self-hosted VPS, exposing environment variables:
- `TOOLVERSE_API_URL=http://127.0.0.1:4310`
- `TOOLVERSE_CONTROL_TOKEN=<random-long-secret>`

## Running With the Local Control Center

Start the TOOLVERSE API & Control Center first:

```powershell
cd agent-platform
node api/server.mjs
```

All workflows communicate with the local REST API over `X-Toolverse-Token` and never bypass human approval gates.

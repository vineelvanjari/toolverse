# TOOLVERSE Autonomous AI Application Factory — Architecture

This extension adds an AI-assisted, zero-budget-first application factory directly inside the existing TOOLVERSE monorepo without altering or breaking any of the 5 existing websites under `sites/`.

## Pipeline

```text
Internet Research (public APIs/RSS + offline input)
  → TOOLVERSE DISCOVERER (agent-platform/discoverer/)
  → Duplicate detection vs sites/ & history + transparent 0–100 scoring
  → Opportunity report (reports/opportunities/YYYY-MM-DD/)
  → TOOLVERSE PRODUCT PLANNER (agent-platform/product-planner/)
  → PRD & placement decision A–E (reports/specifications/)
  → Human Approval (TOOLVERSE Control Center or CLI)
  → TOOLVERSE BUILDER (agent-platform/builder/ — manual/CLI/stub adapters)
  → TOOLVERSE QUALITY GUARDIAN (agent-platform/quality-guardian/ — blocks on failure)
  → Human Deployment Approval
  → TOOLVERSE LAUNCHER (agent-platform/launcher/ — Cloudflare Pages config & records)
  → TOOLVERSE OPTIMIZER (agent-platform/optimizer/ — feeds real metrics back)
```

## Development Agent Integration Status (Verified Locally)

| Adapter | Status | Notes |
|---|---|---|
| `manual` (`ManualHandoffAdapter`) | **Active** | Writes ready-to-run `agent-platform/builder/tasks/<slug>/TASK_PROMPT.md` & `manifest.json` |
| `antigravity` (`AntigravityAdapter`) | Unavailable | No public unattended CLI/API detected on `PATH`; falls back to `manual` |
| `codex` (`CodexAdapter`) | Unavailable | `codex` CLI not detected on `PATH`; falls back to `manual` |
| `cli` (`GenericCliAdapter`) | Disabled (opt-in) | Requires explicit `BUILDER_CLI_COMMAND` and isolated sandbox setup |

## Security Controls

- All external research text is treated as **untrusted data**: HTML stripped, length bounded, and prompt-injection patterns flagged.
- `scanDirectoryForSecrets()` runs before deployment readiness.
- Budget hard-stop (`monthlyLimitUsd: 0`) prevents automatic spending.
- Human approval required for planning, development task creation, and deployment.
- Optional `TOOLVERSE_CONTROL_TOKEN` protects mutating REST API endpoints; server binds to `127.0.0.1` by default with rate limiting.

## First Research Cycle Runbook

```powershell
cd agent-platform
npm test                                    # Verify factory unit/integration tests
npm run discover                            # Live public HN + GitHub research (or -- --input sample.json)
npm run qa -- --all                         # Run Quality Guardian across all 5 existing sites
npm run optimize                            # Generate initial honest Optimizer feedback report
npm run dashboard                           # Open http://127.0.0.1:4310 Control Center
```

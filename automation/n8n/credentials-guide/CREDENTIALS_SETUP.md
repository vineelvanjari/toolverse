# Credentials Setup Guide — TOOLVERSE Factory

Store all secrets inside **n8n Credentials** or an untracked `agent-platform/.env` file (copied from `agent-platform/config/.env.example`). Never commit secrets to GitHub.

| Variable / Credential | Required? | Purpose | How to Obtain |
|---|---|---|---|
| `TOOLVERSE_CONTROL_TOKEN` | Recommended | Protects mutating REST API endpoints (`POST /api/*`) | Generate locally with `node -e "console.log(require('crypto').randomBytes(24).toString('hex'))"` |
| `GITHUB_TOKEN` | Optional | Higher GitHub Search rate limit & issue sync | GitHub → Settings → Developer settings → Fine-grained PAT (minimal scope) |
| `CLOUDFLARE_ACCOUNT_ID` | Only for API deploy | Identify Cloudflare account | Cloudflare Dashboard → Workers & Pages → Overview |
| `CLOUDFLARE_API_TOKEN` | Only for API deploy | Cloudflare Pages deploy permission | Cloudflare → My Profile → API Tokens (scoped to Cloudflare Pages Edit only) |
| `GOOGLE_CSE_API_KEY` / `GOOGLE_CSE_CX` | Optional | Legitimate Google Programmable Search API | Google Cloud Console (free tier limits apply) |
| `BING_SEARCH_API_KEY` | Optional | Legitimate Bing Web Search API | Microsoft Azure portal |
| `GA4_PROPERTY_ID` / `GSC_SITE_URL` | Optional | Real analytics for TOOLVERSE Optimizer | Google Analytics / Search Console dashboards |

## Zero-Budget Note

All core agents (`discoverer --input`, `planner`, `builder` manual handoff, `quality-guardian`, `launcher` readiness check, `optimizer`, `dashboard`, `mcp-server`) work locally at **$0** without any paid API keys.

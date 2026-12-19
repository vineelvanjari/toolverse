# TOOLVERSE — Hosting & Deployment Guide (Cloudflare Pages)

TOOLVERSE uses **GitHub** for source control and **Cloudflare Pages** (free tier) for static website hosting. Each website is deployed as its own independent Cloudflare Pages project with its own `*.pages.dev` subdomain.

> **Important**: No URL is live until you create the Cloudflare Pages project in your account and complete the first deployment. Check actual subdomain availability in the Cloudflare dashboard when creating each project.

## Per-Site Cloudflare Pages Configuration

| Project Name (suggested) | Root Directory | Build Command | Build Output Directory | Watch Paths |
|---|---|---|---|---|
| `percentage-calculator` | `sites/percentage-calculator` | `bash scripts/build_web.sh` | `build/site` | `sites/percentage-calculator/**` |
| `age-calculator` | `sites/age-calculator` | `bash scripts/build_web.sh` | `build/site` | `sites/age-calculator/**` |
| `word-counter` | `sites/word-counter` | `bash scripts/build_web.sh` | `build/site` | `sites/word-counter/**` |
| `json-formatter` | `sites/json-formatter` | `bash scripts/build_web.sh` | `build/site` | `sites/json-formatter/**` |
| `qr-generator` | `sites/qr-generator` | `bash scripts/build_web.sh` | `build/site` | `sites/qr-generator/**` |

## Required Environment Variables (Optional / Recommended)

In each Cloudflare Pages project settings → **Environment variables**:

| Variable | Example Value | Purpose |
|---|---|---|
| `FLUTTER_VERSION` | `3.50.3` | Pins the Flutter SDK downloaded by `scripts/build_web.sh` when Flutter is not preinstalled in CI |

## Step-by-Step Setup

1. Push this repository to GitHub (see commands below).
2. Log in to the [Cloudflare Dashboard](https://dash.cloudflare.com/) → **Workers & Pages** → **Create** → **Pages** → **Connect to Git**.
3. Select your GitHub repository.
4. Choose production branch: `main`.
5. Configure **Root directory**, **Build command**, and **Build output directory** using the table above.
6. Set **Build watch paths** (Project → Settings → Builds & deployments → Build watch paths) to `sites/<slug>/**` so editing one site does not rebuild unrelated sites.
7. Optionally set `FLUTTER_VERSION=3.50.3` in Environment Variables.
8. Click **Save and Deploy**.
9. After deployment succeeds, verify:
   - `/` loads the SEO HTML landing page cleanly.
   - `/app/` loads the interactive Flutter Web application cleanly.
   - `/about/`, `/privacy/`, `/terms/`, `/contact/` return HTTP 200.
   - `/nonexistent-page` renders `404.html`.
   - `/robots.txt` and `/sitemap.xml` are accessible and use the real production domain.
10. Update canonical URLs, `sitemap.xml`, `robots.txt`, and `README.md` if Cloudflare assigns a different `*.pages.dev` URL (or when attaching a custom domain later).

## Cloudflare Build Time & Alternative Strategy

Downloading Flutter inside Cloudflare Pages' Linux build container can take 2–4 minutes per cold build. Alternatives if you want faster deploys or hit monorepo project limits:

1. **GitHub Actions + Wrangler Direct Upload**: Build in GitHub Actions (with Flutter SDK caching via `subosito/flutter-action`) and upload `build/site/` via `cloudflare/wrangler-action` using `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID` stored as GitHub Secrets.
2. **Multiple GitHub Accounts / Custom Domain Subdomains**: Cloudflare Pages supports many projects per account (check current free-tier limits in Cloudflare docs); if you ever hit a limit, group sites under separate Cloudflare accounts or use Cloudflare Workers static assets.

## GitHub Push Commands

```bash
git init
git add .
git commit -m "feat: initialize TOOLVERSE monorepo with 5 independent utility websites"
git branch -M main
git remote add origin https://github.com/<your-username>/toolverse.git
git push -u origin main
```

## Security Headers (`_headers`)

Every site's `seo/site/_headers` file configures sensible Cloudflare Pages headers (X-Content-Type-Options, Referrer-Policy, X-Frame-Options: SAMEORIGIN so `/app/` can be embedded by its own origin while blocking third-party clickjacking, and Permissions-Policy).

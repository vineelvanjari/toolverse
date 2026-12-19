# Deployment — Percentage Calculator

- **Cloudflare Project Name (suggested):** `percentage-calculator`
- **GitHub Repository:** `<your-username>/toolverse`
- **Production Branch:** `main`
- **Root Directory:** `sites/percentage-calculator`
- **Build Command:** `bash scripts/build_web.sh`
- **Build Output Directory:** `build/site`
- **Environment Variable:** `FLUTTER_VERSION=3.50.3`
- **Build-Watch Paths:** `sites/percentage-calculator/**`
- **Expected Subdomain (check availability):** `https://toolverse-percentage-calculator.pages.dev`

Verify after deploying:
- `/` loads the semantic SEO landing page
- `/app/` loads the Flutter Web calculator
- `/about/`, `/privacy/`, `/terms/`, `/contact/` return 200
- `/sitemap.xml` and `/robots.txt` load cleanly
- Unknown paths show `404.html`

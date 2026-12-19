# TOOLVERSE — Security & Privacy

## Local-First Security Architecture

- **Zero backend / zero database**: There is no server storing user calculations, birth dates, essays, JSON payloads, or QR code data.
- **No external APIs**: All five tools process input strictly in local memory inside the browser or native app.
- **No user accounts**: No passwords, sessions, or PII stored by the core apps.
- **Input validation & safe error handling**: Division-by-zero checks, future-date validation, safe JSON parsing (never `eval`), Unicode-safe text operations, and QR input/contrast validation.
- **Strict escaping**: Static HTML pages avoid inline `eval` and escape dynamic output.

## HTTP Security Headers

Each site ships `seo/site/_headers` for Cloudflare Pages:

- `X-Content-Type-Options: nosniff`
- `X-Frame-Options: SAMEORIGIN` (allows the site's own `index.html` to embed `/app/` while blocking third-party clickjacking)
- `Referrer-Policy: strict-origin-when-cross-origin`
- `Permissions-Policy: camera=(), microphone=(), geolocation=()`

## Secrets Hygiene

- Never commit `.env` files, API keys, Cloudflare tokens, AdSense publisher secrets, keystores, or signing certificates.
- `.gitignore` excludes common secret and signing artifacts.
- GitHub Actions workflows never print secret values.

## Privacy Policy Honesty

By default, all five websites do not transmit tool inputs to any server and do not enable advertising or analytics trackers. If you later enable Google Analytics 4 or Google AdSense, you **must** update the corresponding site's `seo/site/privacy/index.html` to accurately disclose third-party cookies and data collection, and deploy a regional consent banner where legally required.

## Reporting a Vulnerability

If you discover a security or privacy issue in any TOOLVERSE site, please report it via the repository's GitHub Security Advisories or open a minimal non-sensitive issue asking for a private contact channel.

# TOOLVERSE Project Status

Updated: 2026-12-19

| Website | Folder | Format | Analyze | Unit/Widget Tests | Web Hybrid Build (`build/site/`) | SEO Audit | Native Builds (Android/Windows/iOS/macOS/Linux) | Deployment URL |
|---|---|---|---|---|---|---|---|---|
| Percentage Calculator | `sites/percentage-calculator` | PASS | PASS (0 issues) | PASS (11/11) | PASS (40.28 MB incl. CanvasKit) | PASS (0 errors) | Scaffolded; not built/verified | Pending |
| Age Calculator | `sites/age-calculator` | PASS | PASS (0 issues) | PASS (8/8) | PASS (40.33 MB incl. CanvasKit) | PASS (0 errors) | Scaffolded; not built/verified | Pending |
| Word Counter | `sites/word-counter` | PASS | PASS (0 issues) | PASS (6/6) | PASS (40.14 MB incl. CanvasKit) | PASS (0 errors) | Scaffolded; not built/verified | Pending |
| JSON Formatter | `sites/json-formatter` | PASS | PASS (0 issues) | PASS (7/7) | PASS (40.26 MB incl. CanvasKit) | PASS (0 errors) | Scaffolded; not built/verified | Pending |
| QR Code Generator | `sites/qr-generator` | PASS | PASS (0 issues) | PASS (6/6) | PASS (40.33 MB incl. CanvasKit) | PASS (0 errors) | Scaffolded; not built/verified | Pending |

> Notes:
> - Total automated tests passing: **38/38** across 5 independent Flutter projects.
> - Total HTML pages audited: **30 unique page titles**, 0 broken internal links, 5 valid XML sitemaps, 5 valid JSON-LD schemas.
> - Android/Windows/iOS/macOS/Linux platform folders are scaffolded by Flutter; none of the native binaries have been compiled or tested yet in this release. Test iOS/macOS/Linux on matching CI runners before claiming production support on those platforms.
> - Web release bundles include `canvaskit/` assets inside `build/site/app/`; Cloudflare Pages serves them compressed over CDN. Note that Cloudflare Pages has a **25 MiB per-file limit** (not total site limit) — verify no single file exceeds 25 MiB before uploading.

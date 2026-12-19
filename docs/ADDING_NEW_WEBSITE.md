# Adding a New Website to TOOLVERSE

Follow this guide to add website #6, #7, #8, and beyond without affecting existing websites.

## 1. Pick a Slug and Accent Color

Choose a lowercase kebab-case slug (e.g., `unit-converter`, `password-generator`, `base64-tool`) and a distinct accessible accent color for light and dark themes.

## 2. Create an Independent Flutter Project

```powershell
cd sites
flutter create --org com.toolverse --project-name unit_converter unit-converter
cd unit-converter
```

Every website must stay **self-contained** inside `sites/<slug>/` with its own `pubspec.yaml`, `lib/`, `test/`, `seo/`, `scripts/`, `docs/`, and `README.md`.

## 3. Follow the Standard Folder Layout

```text
sites/<slug>/
├── lib/
│   ├── main.dart
│   ├── core/theme/
│   ├── core/utils/
│   ├── core/widgets/
│   └── features/<tool>/{domain,presentation}/
├── test/
├── seo/
│   ├── SEO_CONFIG.md
│   └── site/
│       ├── index.html
│       ├── about/index.html
│       ├── privacy/index.html
│       ├── terms/index.html
│       ├── contact/index.html
│       ├── 404.html
│       ├── robots.txt
│       ├── sitemap.xml
│       ├── _headers
│       ├── ads.txt.template
│       ├── favicon.svg
│       └── assets/{styles.css,site.js}
├── scripts/
│   ├── build_web.ps1
│   └── build_web.sh
├── docs/DEPLOYMENT.md
└── README.md
```

Copy the static SEO template files from an existing site (e.g., `sites/percentage-calculator/seo/site/`) and update:

- Brand name, tool name, accent CSS variables (`--accent`, `--accent-strong`, `--accent-soft`)
- All `<title>`, `<meta name="description">`, canonical URLs, Open Graph tags, and JSON-LD
- Original content: intro, how-to, formula/rules, examples, common mistakes, FAQs
- `sitemap.xml` and `robots.txt` using the new site's real production URL
- `favicon.svg` icon and color
- `scripts/build_web.ps1` and `scripts/build_web.sh`

## 4. Write Domain Logic & Tests First

Keep all core logic in `lib/features/<tool>/domain/` as pure Dart (no Flutter imports where possible). Add comprehensive unit tests covering normal cases and edge cases.

## 5. Validate Locally

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
.\scripts\build_web.ps1
```

## 6. Register in Monorepo Docs & CI

1. Add a row to the table in the root `README.md`.
2. Update `scripts/project_status.md`.
3. Add the new slug to the matrix in `.github/workflows/validate-projects.yml` (or rely on automatic discovery).
4. Notice `scripts/check_all_projects.ps1` and `scripts/check_all_projects.sh` automatically discover every folder in `sites/` that contains `pubspec.yaml`.

## 7. Create a Separate Cloudflare Pages Project

- Root directory: `sites/<slug>`
- Build command: `bash scripts/build_web.sh`
- Build output directory: `build/site`
- Build watch paths: `sites/<slug>/**`

Existing sites will not rebuild or be impacted.

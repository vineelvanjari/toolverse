# TOOLVERSE

> **Simple, useful, free tools for everyone.**

TOOLVERSE is a monorepo hosting a network of independent, free-to-use, privacy-first utility websites. Every site runs calculations and processing locally in the browser, requires no registration or subscription, and combines a **Flutter Web** interactive workspace with a **crawlable semantic HTML5 SEO shell** so each site is fast, accessible, and search-engine friendly.

## Websites in the Network

| Website | Folder | Purpose | Deployment URL | Status |
|---|---|---|---|---|
| [Percentage Calculator](sites/percentage-calculator/README.md) | `sites/percentage-calculator` | 15 percentage, discount, GST, marks, profit & loss calculators with step-by-step formulas | Pending (`https://percentage-calculator.pages.dev`) | Ready for deployment |
| [Age Calculator](sites/age-calculator/README.md) | `sites/age-calculator` | Exact age, leap-year-safe date difference, birthday countdown, weekday, weeks, hours & zodiac info | Pending (`https://age-calculator.pages.dev`) | Ready for deployment |
| [Word Counter](sites/word-counter/README.md) | `sites/word-counter` | Live word/character/sentence/paragraph stats, reading & speaking time, case tools, TXT export | Pending (`https://word-counter.pages.dev`) | Ready for deployment |
| [JSON Formatter](sites/json-formatter/README.md) | `sites/json-formatter` | Format, minify, validate JSON with error locations, indentation options, stats, tree view & download | Pending (`https://json-formatter.pages.dev`) | Ready for deployment |
| [QR Code Generator](sites/qr-generator/README.md) | `sites/qr-generator` | Text, URL, email, phone, Wi-Fi & vCard QR generator with custom colors, contrast warning & PNG/SVG export | Pending (`https://qr-generator.pages.dev`) | Ready for deployment |

> Deployment URLs above are illustrative `pages.dev` names and remain marked **Pending** until each Cloudflare Pages project is created and deployed.

## Repository Structure

```text
toolverse/
├── README.md
├── CONTRIBUTING.md
├── LICENSE
├── .gitignore
├── .editorconfig
├── docs/
│   ├── PROJECT_OVERVIEW.md
│   ├── ARCHITECTURE.md
│   ├── HOSTING_GUIDE.md
│   ├── SEO_GUIDE.md
│   ├── ADSENSE_GUIDE.md
│   ├── SECURITY.md
│   └── ADDING_NEW_WEBSITE.md
├── scripts/
│   ├── check_all_projects.ps1
│   ├── check_all_projects.sh
│   └── project_status.md
├── sites/
│   ├── percentage-calculator/
│   ├── age-calculator/
│   ├── word-counter/
│   ├── json-formatter/
│   └── qr-generator/
└── .github/
    └── workflows/
        └── validate-projects.yml
```

## Architecture at a Glance

Each directory under `sites/` is a **completely independent Flutter project** with no fragile runtime dependencies on files outside its own folder.

To satisfy both rich interactivity and strong organic search performance, every website uses a **hybrid architecture**:

1. **Static SEO HTML5 shell (`seo/site/`)**: Fast-loading, crawlable landing page, H1/H2 guides, formulas, examples, FAQs, privacy/terms/about/contact pages, `404.html`, `sitemap.xml`, `robots.txt`, and JSON-LD structured data.
2. **Interactive Flutter app (`lib/` → `build/web/` → `build/site/app/`)**: Local-first tool logic, validation, responsive UI, dark/light theme support, copy/download utilities, and unit tests.

Running a site's `scripts/build_web.ps1` (Windows) or `scripts/build_web.sh` (Linux/macOS/CI) outputs the complete deployable site in `sites/<site>/build/site/`.

## Quick Start

Validate every project in the repository:

```powershell
# Windows (PowerShell)
.\scripts\check_all_projects.ps1
```

```bash
# Linux / macOS
chmod +x ./scripts/check_all_projects.sh
./scripts/check_all_projects.sh
```

Run or build a single website (example: Percentage Calculator):

```powershell
cd sites/percentage-calculator
flutter pub get
flutter test
.\scripts\build_web.ps1
```

## Documentation

- [Project Overview](docs/PROJECT_OVERVIEW.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Hosting & Cloudflare Pages Guide](docs/HOSTING_GUIDE.md)
- [SEO Guide](docs/SEO_GUIDE.md)
- [AdSense & Future Monetization Guide](docs/ADSENSE_GUIDE.md)
- [Security & Privacy](docs/SECURITY.md)
- [Adding a New Website](docs/ADDING_NEW_WEBSITE.md)
- [Project Status Tracker](scripts/project_status.md)

## License

MIT License — see [LICENSE](LICENSE).

## Autonomous AI Application Factory

TOOLVERSE includes a zero-budget-first application factory integrated into this same monorepo without modifying the 5 websites under `sites/`:

- **Agents & Services**: `agent-platform/` (`discoverer/`, `product-planner/`, `builder/`, `quality-guardian/`, `launcher/`, `optimizer/`, `api/`, `mcp/`, `sdk/`, `dashboard/`)
- **n8n Orchestration**: `automation/n8n/workflows/` (6 import-ready workflows A–F)
- **Reports**: `reports/{opportunities,specifications,quality,deployments,feedback}/`
- **Infrastructure**: `infrastructure/{cloudflare,monitoring}/`
- **Architecture & Runbook**: [docs/FACTORY_ARCHITECTURE.md](docs/FACTORY_ARCHITECTURE.md)

Quick start:

```powershell
cd agent-platform
npm test
npm run discover
npm run dashboard   # http://127.0.0.1:4310
```

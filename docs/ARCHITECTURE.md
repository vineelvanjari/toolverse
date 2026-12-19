# TOOLVERSE — Architecture

## Core Principles

1. **Monorepo, Independent Projects**: All websites live in one GitHub repository under `sites/<slug>/`, yet each site is a standalone Flutter project with its own `pubspec.yaml`, dependencies, tests, assets, SEO configuration, build scripts, and README.
2. **Zero Fragile Cross-Site Imports**: No site imports Dart code or files from another site or from outside its own directory. This guarantees every site builds cleanly when Cloudflare Pages scopes builds to its root directory.
3. **Hybrid SEO + Flutter Web Delivery**:
   - **Static SEO Layer (`seo/site/`)**: Hand-crafted, semantic HTML5 pages (`index.html`, `about/`, `privacy/`, `terms/`, `contact/`, `404.html`), CSS (`styles.css`), minimal JS (`site.js`), `sitemap.xml`, `robots.txt`, custom SVG favicon, and JSON-LD structured data.
   - **Interactive Flutter Layer (`lib/` → `build/web/` → `build/site/app/`)**: Real Dart/Flutter utility app rendered inside the responsive `#tool-frame` workspace of `index.html` and also directly accessible standalone at `/app/` (and compilable to native targets).
4. **Local-First Privacy**: All calculations, text analysis, JSON parsing, and QR generation execute strictly inside the user's browser or device memory.

## Why Hybrid Instead of Flutter-Only Web?

| Concern | Flutter-Only Web | TOOLVERSE Hybrid (`seo/site/` + `/app/`) |
|---|---|---|
| Search engine crawlability | Heavy JS canvas; limited semantic DOM | Full semantic HTML5 immediately in initial response |
| First Contentful Paint / LCP | Blocked on Dart/CanvasKit download | Instant static header, H1, intro & workspace shell |
| Legal / FAQ / Guide pages | Extra bundle download per page | Lightweight static HTML pages with unique metadata |
| Scroll & keyboard isolation | Canvas can hijack page scroll/shortcuts | Native page scroll outside the tool; crisp app controls inside |
| Standalone app reuse | Yes | Yes — same `lib/` builds standalone web & native targets |
| Dark/light mode sync | App only | Outer HTML + `localStorage` syncs with embedded Flutter app via `?theme=` and `postMessage` |

## Build Output Layout

Running `sites/<slug>/scripts/build_web.ps1` (or `build_web.sh`) produces `sites/<slug>/build/site/`:

```text
build/site/
├── index.html          # Main SEO landing page embedding /app/
├── about/index.html    # About page
├── privacy/index.html  # Privacy policy
├── terms/index.html    # Terms of use
├── contact/index.html  # Contact page
├── 404.html            # Custom 404 page
├── robots.txt          # Crawler instructions
├── sitemap.xml         # XML sitemap with canonical URLs
├── ads.txt.template    # Disabled template for future AdSense
├── favicon.svg         # Site-branded SVG favicon
├── assets/
│   ├── styles.css      # Responsive light/dark design system
│   └── site.js         # Minimal progressive enhancement (theme, menu, fullscreen, iframe sync)
└── app/                # Compiled Flutter Web release bundle (--base-href /app/)
    ├── index.html
    ├── flutter_bootstrap.js
    ├── main.dart.js
    ├── canvaskit/
    └── ...
```

## Shared Design System Tokens

Every website shares the same neutral layout grammar, typography scale, spacing, radii, and accessible contrast rules, while using its own distinct accent color:

| Website | Slug | Light Accent | Dark Accent |
|---|---|---|---|
| Percentage Calculator | `percentage-calculator` | `#0F766E` (Teal) | `#2DD4BF` |
| Age Calculator | `age-calculator` | `#4338CA` (Indigo) | `#818CF8` |
| Word Counter | `word-counter` | `#B45309` (Amber) | `#FBBF24` |
| JSON Formatter | `json-formatter` | `#0369A1` (Ocean) | `#38BDF8` |
| QR Code Generator | `qr-generator` | `#6D28D9` (Violet) | `#A78BFA` |

## Multi-Platform Support Matrix

Each site includes Flutter platform scaffolding generated for:

- `web/` (tested & built in release mode on this Windows environment)
- `android/` (Android SDK 36.0.0 available locally; APK build testable)
- `windows/` (Visual Studio Build Tools 2026 available locally)
- `ios/`, `macos/`, `linux/` (scaffolding included; **not compiled/verified** on Windows — must be built and verified on macOS/Linux runners before claiming production support)

## Clean Code Structure Inside Each Site

```text
sites/<slug>/
├── lib/
│   ├── main.dart                   # App entrypoint, theme, shell
│   ├── core/
│   │   ├── theme/                  # Branded light/dark Material 3 theme
│   │   ├── utils/                  # Clipboard, download (conditional web/IO), theme bridge
│   │   └── widgets/                # Shared UI primitives (copy button, result card, section card)
│   └── features/
│       └── <tool>/
│           ├── domain/             # Pure Dart business logic (100% unit testable)
│           └── presentation/       # Responsive tool UI
├── test/                           # Unit tests for domain logic & edge cases
├── seo/
│   ├── SEO_CONFIG.md               # Keywords, intent, titles, descriptions, schema notes
│   ├── schema/                     # JSON-LD reference
│   └── site/                       # Complete static HTML/CSS/JS SEO shell
├── scripts/
│   ├── build_web.ps1               # Windows hybrid build script
│   └── build_web.sh                # Linux/macOS/CI hybrid build script
├── docs/
│   └── DEPLOYMENT.md               # Site-specific Cloudflare Pages setup
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

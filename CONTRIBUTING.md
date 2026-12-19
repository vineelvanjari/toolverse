# Contributing to TOOLVERSE

Thank you for helping build free, fast, privacy-first utility websites for everyone.

## Principles

1. **Free & Local-First**: Every core tool must work without registration, payment, or sending user input to an external API.
2. **Independent Websites**: Each folder inside `sites/` must be a self-contained Flutter project with its own `pubspec.yaml`, tests, SEO files, scripts, and documentation.
3. **Hybrid SEO Architecture**: Keep primary landing-page content, navigation, guides, FAQs, and legal pages in semantic crawlable HTML under `seo/site/`.
4. **No Fake Content**: Do not add placeholder functionality presented as complete, fabricated reviews/ratings, or fake ad/analytics tokens.
5. **Test Everything**: Add unit tests for core logic and edge cases before opening a pull request.

## Local Workflow

```bash
# Format check
dart format --output=none --set-exit-if-changed sites/<site>/lib sites/<site>/test

# Static analysis
cd sites/<site>
flutter analyze

# Unit tests
flutter test

# Full hybrid static build (SEO HTML + Flutter Web app/)
./scripts/build_web.sh   # or .\scripts\build_web.ps1 on Windows
```

To check every site at once:

```powershell
.\scripts\check_all_projects.ps1
```

```bash
./scripts/check_all_projects.sh
```

## Pull Request Checklist

- [ ] Code is formatted with `dart format`
- [ ] `flutter analyze` passes with zero errors or warnings
- [ ] `flutter test` passes with edge-case coverage
- [ ] SEO metadata (`title`, `description`, `canonical`, `sitemap.xml`, `robots.txt`, JSON-LD) is accurate and valid
- [ ] Both light mode and dark mode are readable and accessible
- [ ] No secrets, API keys, or verification tokens are committed
- [ ] Documentation (`README.md` and relevant `docs/`) is updated

See [docs/ADDING_NEW_WEBSITE.md](docs/ADDING_NEW_WEBSITE.md) for adding a new website to the network.

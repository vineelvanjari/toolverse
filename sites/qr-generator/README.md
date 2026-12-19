# QR Code Generator — TOOLVERSE

Free, static, local-first QR code generator built with Flutter/Dart (`qr: ^4.0.1`) and a semantic HTML5 SEO shell.

## Features

- Text, URL, Email (`mailto:`), Phone (`tel:`), Wi-Fi (`WIFI:` escaped), and Contact/vCard 3.0 QR codes
- Custom foreground and background palettes
- Automatic relative-luminance contrast ratio calculation & scannability/inversion warnings
- Error correction level selection (L / M / Q / H)
- Live preview with 4-module quiet zone
- 1024×1024 PNG download & vector SVG download (Web)
- Copy encoded text & Reset settings
- Light/dark mode synced with HTML SEO shell

## Commands

```powershell
flutter pub get
flutter test
flutter analyze
powershell -ExecutionPolicy Bypass -File .\scripts\build_web.ps1
```

See [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) and [seo/SEO_CONFIG.md](seo/SEO_CONFIG.md).

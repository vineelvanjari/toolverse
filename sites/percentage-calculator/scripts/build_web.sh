#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SITE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.3}"

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter not found on PATH. Installing Flutter ${FLUTTER_VERSION}..."
  INSTALL_DIR="$HOME/.local/flutter"
  if [[ ! -d "$INSTALL_DIR" ]]; then
    git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$INSTALL_DIR"
  fi
  export PATH="$INSTALL_DIR/bin:$PATH"
fi

cd "$SITE_ROOT"
flutter --version
flutter pub get
flutter build web --release --base-href /app/

rm -rf build/site
mkdir -p build/site/app
cp -R seo/site/. build/site/
cp -R build/web/. build/site/app/

echo "Hybrid build complete: $SITE_ROOT/build/site"

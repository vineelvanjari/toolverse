#!/usr/bin/env bash
set -euo pipefail

SKIP_BUILD=false
if [[ "${1:-}" == "--skip-build" ]]; then
  SKIP_BUILD=true
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SITES_DIR="$REPO_ROOT/sites"

if [[ ! -d "$SITES_DIR" ]]; then
  echo "Sites directory not found at $SITES_DIR" >&2
  exit 1
fi

FAILED=()
SUMMARY=()

for SITE_PATH in "$SITES_DIR"/*; do
  [[ -d "$SITE_PATH" && -f "$SITE_PATH/pubspec.yaml" ]] || continue
  SITE_NAME="$(basename "$SITE_PATH")"
  echo ""
  echo "========================================"
  echo "Checking: $SITE_NAME"
  echo "========================================"

  FMT="PASS"
  ANA="PASS"
  TST="PASS"
  BLD="SKIP"
  SITE_FAILED=0

  (
    cd "$SITE_PATH"
    dart format --output=none --set-exit-if-changed lib test || exit 11
    flutter pub get || exit 12
    flutter analyze || exit 13
    flutter test || exit 14
    if [[ "$SKIP_BUILD" == "false" ]]; then
      if [[ -f "scripts/build_web.sh" ]]; then
        bash scripts/build_web.sh || exit 15
      else
        flutter build web --release || exit 15
      fi
    fi
  ) || {
    CODE=$?
    SITE_FAILED=1
    case $CODE in
      11) FMT="FAIL"; ANA="SKIP"; TST="SKIP"; BLD="SKIP" ;;
      12) ANA="FAIL"; TST="SKIP"; BLD="SKIP" ;;
      13) ANA="FAIL"; TST="SKIP"; BLD="SKIP" ;;
      14) TST="FAIL"; BLD="SKIP" ;;
      15) BLD="FAIL" ;;
      *)  BLD="FAIL" ;;
    esac
  }

  if [[ "$SITE_FAILED" -eq 0 && "$SKIP_BUILD" == "false" ]]; then
    BLD="PASS"
  fi

  if [[ "$SITE_FAILED" -ne 0 ]]; then
    FAILED+=("$SITE_NAME")
  fi

  SUMMARY+=("$(printf "%-24s Format:%-4s Analyze:%-4s Test:%-4s Build:%-4s" "$SITE_NAME" "$FMT" "$ANA" "$TST" "$BLD")")
done

echo ""
echo "========================================"
echo "TOOLVERSE Validation Summary"
echo "========================================"
for LINE in "${SUMMARY[@]}"; do
  echo "$LINE"
done

if [[ "${#FAILED[@]}" -gt 0 ]]; then
  echo ""
  echo "FAILED PROJECTS: ${FAILED[*]}" >&2
  exit 1
fi

echo ""
echo "All projects passed validation."

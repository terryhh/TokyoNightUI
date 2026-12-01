#!/usr/bin/env bash
# Build a CurseForge-ready zip locally (for manual upload or testing).
# Output: dist/TokyoNightUI-<version>.zip containing a single TokyoNightUI/ folder.
set -euo pipefail

cd "$(dirname "$0")/.."
NAME="TokyoNightUI"
VERSION="${1:-$(git describe --tags --always --dirty 2>/dev/null || echo dev)}"
VERSION="${VERSION#v}"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/$NAME" dist

# Ship only what the client loads, plus license/readme/changelog.
cp ./*.lua LICENSE README.md CHANGELOG.md "$STAGE/$NAME/"
cp -R Media "$STAGE/$NAME/"
sed "s/@project-version@/$VERSION/" "$NAME.toc" > "$STAGE/$NAME/$NAME.toc"

OUT="dist/$NAME-$VERSION.zip"
rm -f "$OUT"
(cd "$STAGE" && zip -qr - "$NAME") > "$OUT"
echo "Built $OUT"
unzip -l "$OUT"

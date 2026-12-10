#!/usr/bin/env bash
# Compile every Typst study guide in guides/src/ into a PDF in guides/.
#
#   ./scripts/build-guides.sh            build all guides
#   ./scripts/build-guides.sh 01-requirements-to-components    build one guide (name without .typ)
#
# Requires Typst 0.13 or newer: https://typst.app/open-source/#download
#   macOS:   brew install typst
#   Windows: winget install --id Typst.Typst
#   Linux:   see the link above (or: cargo install typst-cli)
# The first build downloads the CeTZ drawing package from Typst Universe; later builds use the cache.

set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
src="$root/guides/src"
out="$root/guides"

if ! command -v typst >/dev/null 2>&1; then
  echo "error: typst is not installed. See https://typst.app/open-source/#download" >&2
  exit 1
fi

if [ $# -gt 0 ]; then
  targets=("$src/$1.typ")
else
  # every guide is named NN-topic.typ; template.typ and diagrams.typ are shared, not guides
  targets=("$src"/[0-9][0-9]-*.typ)
fi

for file in "${targets[@]}"; do
  [ -f "$file" ] || { echo "error: no such guide: $file" >&2; exit 1; }
  name="$(basename "$file" .typ)"
  echo "building $name.pdf"
  # hide the harmless "unknown font family" warnings (fallback fonts are used)
  typst compile --root "$src" "$file" "$out/$name.pdf" 2> >(grep -v -E "unknown font family|^\s*(│|┌|=|$)|^\s*[0-9]+ │|^warning: unknown font" >&2 || true)
done

echo "done: PDFs are in guides/"

#!/usr/bin/env bash
# Rebuild cps-to-ejbca-guide.pdf from README.md. Needs pandoc and Node with Playwright (Chromium).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); doc="$here/.."
tmp=$(mktemp -d)
# Drop the title block and repo-only link line; the cover replaces them.
sed '1,6d' "$doc/README.md" > "$tmp/body.md"
pandoc "$tmp/body.md" -f gfm -t html5 -o "$tmp/body.html"
node "$here/render.js" "$here/pdf.css" "$tmp/body.html" "$doc/cps-to-ejbca-guide.pdf" "${GUIDE_DATE:-$(date +%Y-%m-%d)}"
rm -rf "$tmp"

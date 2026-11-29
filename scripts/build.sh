#!/bin/bash
# Build .alfredworkflow files from the unpacked sources in workflows/.
#
# Usage:
#   scripts/build.sh              # build every workflow
#   scripts/build.sh utc-now      # build one workflow (folder name under workflows/)
#
# Output goes to dist/<Workflow Name>.alfredworkflow (committed on purpose, so the
# installable file is always available alongside the source). Set OUT_DIR to build
# somewhere else instead (scripts/check.sh does this to compare against dist/).
#
# Works on macOS and Linux (plist reading falls back to python3 when plutil is missing).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=../lib/plist.sh
. "$root/lib/plist.sh"

out_dir="${OUT_DIR:-$root/dist}"
mkdir -p "$out_dir"
# Absolute, because the zip below runs from inside each workflow folder.
out_dir="$(cd "$out_dir" && pwd)"

if [ "$#" -gt 0 ]; then
  dirs=()
  for name in "$@"; do dirs+=("$root/workflows/$name"); done
else
  dirs=("$root"/workflows/*/)
fi

for dir in "${dirs[@]}"; do
  dir="${dir%/}"
  [ -f "$dir/info.plist" ] || { echo "skip: $dir (no info.plist)" >&2; continue; }

  plist_lint "$dir/info.plist" || { echo "invalid plist: $dir/info.plist" >&2; exit 1; }
  name="$(plist_get "$dir/info.plist" name)"
  out="$out_dir/$name.alfredworkflow"

  rm -f "$out"
  # Zip the folder's contents (not the folder itself); keep dev-only files out of the bundle.
  (cd "$dir" && zip -qr -X "$out" . -x 'README.md' -x '.DS_Store' -x '*/.DS_Store')
  echo "built: ${out#"$root"/}"
done

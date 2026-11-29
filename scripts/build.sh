#!/bin/bash
# Build .alfredworkflow files from the unpacked sources in workflows/.
#
# Usage:
#   scripts/build.sh              # build every workflow
#   scripts/build.sh utc-now      # build one workflow (folder name under workflows/)
#
# Output goes to dist/<Workflow Name>.alfredworkflow (committed on purpose, so the
# installable file is always available alongside the source).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$root/dist"

if [ "$#" -gt 0 ]; then
  dirs=()
  for name in "$@"; do dirs+=("$root/workflows/$name"); done
else
  dirs=("$root"/workflows/*/)
fi

for dir in "${dirs[@]}"; do
  dir="${dir%/}"
  [ -f "$dir/info.plist" ] || { echo "skip: $dir (no info.plist)" >&2; continue; }

  plutil -lint "$dir/info.plist" >/dev/null
  name="$(plutil -extract name raw -o - "$dir/info.plist")"
  out="$root/dist/$name.alfredworkflow"

  rm -f "$out"
  # Zip the folder's contents (not the folder itself); keep dev-only files out of the bundle.
  (cd "$dir" && zip -qr -X "$out" . -x 'README.md' -x '.DS_Store' -x '*/.DS_Store')
  echo "built: ${out#"$root"/}"
done

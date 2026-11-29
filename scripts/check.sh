#!/bin/bash
# Repo consistency checks. Run by CI (.github/workflows/ci.yml) and safe to run locally.
#
# Usage: scripts/check.sh
#
# For every folder under workflows/:
#   - info.plist is a valid plist with name, bundleid and version
#   - version is plain X.Y.Z (the updater compares versions with `sort -V`)
#   - name and bundleid are unique across workflows
#   - scripts/update.sh is the symlink to lib/update.sh
# And for dist/:
#   - every workflow has a committed bundle, and no bundle is left over from a removed workflow
#   - each committed bundle has the same contents as a fresh build from the source
#     (contents, not bytes: zip embeds timestamps, so a rebuild is never byte-identical)
#
# Reports every problem found, then exits 1 if there were any. Works on macOS and Linux.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=../lib/plist.sh
. "$root/lib/plist.sh"

failed=0
fail() {
  echo "FAIL: $*" >&2
  failed=1
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

seen_names=""
seen_bundleids=""
count=0

for dir in "$root"/workflows/*/; do
  [ -d "$dir" ] || continue # an empty workflows/ leaves the glob unexpanded
  dir="${dir%/}"
  folder="$(basename "$dir")"
  plist="$dir/info.plist"
  count=$((count + 1))

  [ -f "$plist" ] || { fail "$folder: no info.plist"; continue; }
  plist_lint "$plist" || { fail "$folder: info.plist is not a valid plist"; continue; }

  name="$(plist_get "$plist" name 2>/dev/null)" || name=""
  bundleid="$(plist_get "$plist" bundleid 2>/dev/null)" || bundleid=""
  version="$(plist_get "$plist" version 2>/dev/null)" || version=""

  [ -n "$name" ] || fail "$folder: info.plist has no name"
  [ -n "$bundleid" ] || fail "$folder: info.plist has no bundleid"
  [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "$folder: version '$version' is not plain X.Y.Z"
  [[ "$folder" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || fail "$folder: folder name must be lowercase with hyphens (it is the release tag prefix)"

  if [ -n "$name" ]; then
    if printf '%s\n' "$seen_names" | grep -Fxq -- "$name"; then
      fail "$folder: name '$name' is used by another workflow"
    fi
    seen_names="$seen_names$name"$'\n'
  fi
  if [ -n "$bundleid" ]; then
    if printf '%s\n' "$seen_bundleids" | grep -Fxq -- "$bundleid"; then
      fail "$folder: bundleid '$bundleid' is used by another workflow"
    fi
    seen_bundleids="$seen_bundleids$bundleid"$'\n'
  fi

  if [ ! -L "$dir/scripts/update.sh" ] || [ "$(readlink "$dir/scripts/update.sh")" != "../../../lib/update.sh" ]; then
    fail "$folder: scripts/update.sh must be a symlink to ../../../lib/update.sh"
  fi
done

[ "$count" -gt 0 ] || fail "no workflows found under workflows/"

# Stop here if the sources are broken: building would only add noise.
if [ "$failed" -ne 0 ]; then
  exit 1
fi

# dist/ must match a fresh build of the sources.
OUT_DIR="$tmp/fresh" "$root/scripts/build.sh" >/dev/null

while IFS= read -r name; do
  [ -n "$name" ] || continue
  bundle="$name.alfredworkflow"
  if [ ! -f "$root/dist/$bundle" ]; then
    fail "dist/$bundle is missing; run scripts/build.sh"
    continue
  fi
  mkdir -p "$tmp/committed/$name" "$tmp/rebuilt/$name"
  unzip -q "$root/dist/$bundle" -d "$tmp/committed/$name" 2>/dev/null || { fail "dist/$bundle is not a valid zip; run scripts/build.sh"; continue; }
  unzip -q "$tmp/fresh/$bundle" -d "$tmp/rebuilt/$name"
  # diff -r ignores file modes, so compare the set of executable files as well.
  (cd "$tmp/committed/$name" && find . -type f -perm -u+x | sort) >"$tmp/modes-committed.txt"
  (cd "$tmp/rebuilt/$name" && find . -type f -perm -u+x | sort) >"$tmp/modes-rebuilt.txt"
  if ! diff -r "$tmp/committed/$name" "$tmp/rebuilt/$name" >"$tmp/diff.txt" 2>&1 ||
    ! diff "$tmp/modes-committed.txt" "$tmp/modes-rebuilt.txt" >>"$tmp/diff.txt" 2>&1; then
    fail "dist/$bundle is out of date with its source; run scripts/build.sh"
    sed 's/^/    /' "$tmp/diff.txt" | head -20 >&2
  fi
done <<<"$seen_names"

for bundle in "$root"/dist/*.alfredworkflow; do
  [ -e "$bundle" ] || continue
  base="$(basename "$bundle" .alfredworkflow)"
  printf '%s\n' "$seen_names" | grep -Fxq -- "$base" ||
    fail "dist/$base.alfredworkflow has no matching workflow (remove it)"
done

if [ "$failed" -ne 0 ]; then
  exit 1
fi
echo "ok: $count workflow(s) checked"

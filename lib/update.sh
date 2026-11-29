#!/bin/bash
# Shared updater for Alfred workflows distributed through GitHub Releases.
#
# Canonical copy lives in lib/. Each workflow has a symlink to it at
# scripts/update.sh; scripts/build.sh dereferences it, so the built
# .alfredworkflow carries a real copy.
#
#   update.sh check            Print "<version>\t<url>" if a newer release is known, else nothing.
#                              Never blocks: a stale cache is refreshed in the background.
#   update.sh install <url>    Download a release asset and open it (Alfred shows its import dialog).
#
# Environment (set by the calling workflow script):
#   UPDATE_REPO         e.g. stevensommer/alfred-workflows
#   UPDATE_TAG_PREFIX   e.g. utc-now-v   (release tags look like utc-now-v1.2.3)
# Provided by Alfred:
#   alfred_workflow_version, alfred_workflow_cache
set -u

CACHE_TTL=86400   # seconds between GitHub API checks

cache_dir="${alfred_workflow_cache:-${TMPDIR:-/tmp}/alfred-workflow-update}"
cache_file="$cache_dir/latest-release"

# Print "<version>\t<url>" for the highest stable release matching the tag prefix that
# has a .alfredworkflow asset. Uses JXA because macOS ships no jq.
pick_latest() {
  osascript -l JavaScript -e '
    function cmp(a, b) {
      var x = a.split("."), y = b.split(".");
      for (var i = 0; i < Math.max(x.length, y.length); i++) {
        var d = (parseInt(x[i] || "0", 10)) - (parseInt(y[i] || "0", 10));
        if (d !== 0) return d;
      }
      return 0;
    }
    function run(argv) {
      var releases = JSON.parse(argv[0]), prefix = argv[1], bestV = null, bestUrl = null;
      releases.forEach(function (r) {
        if (r.draft || r.prerelease || r.tag_name.indexOf(prefix) !== 0) return;
        var v = r.tag_name.slice(prefix.length);
        if (!/^\d+(\.\d+)*$/.test(v)) return;
        var asset = (r.assets || []).filter(function (a) { return /\.alfred\d*workflow$/.test(a.name); })[0];
        if (asset && (bestV === null || cmp(v, bestV) > 0)) { bestV = v; bestUrl = asset.browser_download_url; }
      });
      return bestV === null ? "" : bestV + "\t" + bestUrl;
    }' "$1" "$2"
}

refresh() {
  local json latest
  json="$(curl -fsS --max-time 10 -H 'Accept: application/vnd.github+json' \
    "https://api.github.com/repos/${UPDATE_REPO}/releases?per_page=50")" || return 1
  latest="$(pick_latest "$json" "$UPDATE_TAG_PREFIX")" || return 1
  printf '%s\n' "$latest" > "$cache_file.tmp" && mv "$cache_file.tmp" "$cache_file"
}

is_stale() {
  [ ! -f "$cache_file" ] && return 0
  local age=$(( $(date +%s) - $(stat -f %m "$cache_file") ))
  [ "$age" -ge "$CACHE_TTL" ]
}

cmd_check() {
  [ -n "${alfred_workflow_version:-}" ] && [ -n "${UPDATE_REPO:-}" ] && [ -n "${UPDATE_TAG_PREFIX:-}" ] || return 0
  mkdir -p "$cache_dir"

  if is_stale; then
    # Bump the mtime first so rapid re-runs (Script Filter "rerun") don't stampede the API,
    # then refresh with every fd detached so Alfred never waits on us.
    touch "$cache_file"
    ( refresh ) >/dev/null 2>&1 </dev/null &
  fi

  local line version url newest
  line="$(head -n 1 "$cache_file" 2>/dev/null)"
  [ -n "$line" ] || return 0
  version="${line%%$'\t'*}"
  url="${line#*$'\t'}"
  [ "$version" != "$alfred_workflow_version" ] || return 0

  newest="$(printf '%s\n%s\n' "$alfred_workflow_version" "$version" | sort -V | tail -n 1)"
  [ "$newest" = "$version" ] && printf '%s\t%s\n' "$version" "$url"
  return 0
}

cmd_install() {
  local url="${1:-}"
  case "$url" in
    https://github.com/*) ;;   # only ever fetch from GitHub release URLs
    *) echo "refusing to download from: $url" >&2; exit 1 ;;
  esac
  local dir file
  dir="$(mktemp -d)"
  file="$dir/$(basename "${url%%\?*}")"
  curl -fsSL --max-time 60 -o "$file" "$url"
  open "$file"
}

case "${1:-}" in
  check)   cmd_check ;;
  install) shift; cmd_install "$@" ;;
  *) echo "usage: update.sh check | install <url>" >&2; exit 2 ;;
esac

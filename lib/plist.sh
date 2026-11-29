#!/bin/bash
# Portable plist helpers, sourced by scripts/build.sh, scripts/check.sh and release.yml.
#
# macOS has plutil. Linux (the GitHub Actions runners) does not, so fall back to
# python3's plistlib, which is preinstalled there. Set PLIST_BACKEND=python to force
# the fallback on a Mac (handy for testing what CI will do).
#
#   plist_lint <file>          exit 0 if the file is a valid plist
#   plist_get  <file> <key>    print the top-level string value of <key>

_plist_use_plutil() {
  [ "${PLIST_BACKEND:-}" != "python" ] && command -v plutil >/dev/null 2>&1
}

plist_lint() {
  if _plist_use_plutil; then
    plutil -lint "$1" >/dev/null
  else
    python3 -I -c 'import plistlib, sys
with open(sys.argv[1], "rb") as f:
    plistlib.load(f)' "$1" 2>/dev/null
  fi
}

plist_get() {
  if _plist_use_plutil; then
    plutil -extract "$2" raw -o - "$1"
  else
    python3 -I -c 'import plistlib, sys
with open(sys.argv[1], "rb") as f:
    d = plistlib.load(f)
if sys.argv[2] not in d:
    sys.exit("plist has no key: " + sys.argv[2])
v = d[sys.argv[2]]
# plutil prints booleans as true/false; match it
print(str(v).lower() if isinstance(v, bool) else v)' "$1" "$2"
  fi
}

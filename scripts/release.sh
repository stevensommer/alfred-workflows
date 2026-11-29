#!/bin/bash
# Tag a workflow release and push the tag; GitHub Actions then builds and publishes it.
#
# Usage: scripts/release.sh <workflow-folder>      e.g. scripts/release.sh utc-now
#
# The tag is <folder>-v<version>, where <version> comes from the workflow's info.plist.
# Bump the version in info.plist (and commit + push) before running this.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
name="${1:?usage: scripts/release.sh <workflow-folder>}"
plist="$root/workflows/$name/info.plist"
[ -f "$plist" ] || { echo "no such workflow: $name" >&2; exit 1; }

version="$(plutil -extract version raw -o - "$plist")"
tag="$name-v$version"

[ -z "$(git -C "$root" status --porcelain)" ] || { echo "working tree not clean; commit first" >&2; exit 1; }
git -C "$root" fetch --quiet origin
[ "$(git -C "$root" rev-parse HEAD)" = "$(git -C "$root" rev-parse '@{u}')" ] || { echo "HEAD is not pushed; push first" >&2; exit 1; }
! git -C "$root" rev-parse -q --verify "refs/tags/$tag" >/dev/null || { echo "tag $tag already exists; bump the version in info.plist" >&2; exit 1; }

read -r -p "Create and push tag $tag? [y/N] " answer
[ "$answer" = "y" ] || { echo "aborted"; exit 1; }
git -C "$root" tag "$tag"
git -C "$root" push origin "$tag"
echo "pushed $tag; watch the Release workflow on GitHub"

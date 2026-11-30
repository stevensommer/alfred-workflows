#!/bin/bash
# UUID Generator - Alfred Script Filter
#
#   uuid          one fresh v4 UUID in several formats, plus a v7 (time-ordered) UUID
#   uuid 5        five UUIDs at once (2-50): one per line, v7 per line, or a JSON array
#   uuid <uuid>   check and reformat a UUID you typed (also checks the clipboard)
#
# Uses macOS's built-in uuidgen, od, perl and pbpaste. Every run makes new UUIDs.

# Query typed after the keyword, trimmed
query="${1:-}"
query="${query#"${query%%[![:space:]]*}"}"
query="${query%"${query##*[![:space:]]}"}"

# "Default case" workflow setting ("lower" or "upper"), provided by Alfred at run time
# shellcheck disable=SC2154
default_case="${default_case:-lower}"

lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
upper() { printf '%s' "$1" | tr '[:lower:]' '[:upper:]'; }
in_default_case() { if [[ "${default_case}" == "upper" ]]; then upper "$1"; else lower "$1"; fi; }
other_case() { if [[ "${default_case}" == "upper" ]]; then lower "$1"; else upper "$1"; fi; }

gen_v4() { lower "$(uuidgen)"; }

# UUID v7 (RFC 9562): 48-bit Unix time in milliseconds, then random bits,
# with the version nibble (7) and variant bits (10xx) set.
gen_v7() {
  local ms ts r variant
  ms="$(perl -MTime::HiRes=time -e 'printf "%d", time*1000' 2>/dev/null)" || ms=""
  [[ "${ms}" =~ ^[0-9]+$ ]] || ms=$(($(date +%s) * 1000))
  printf -v ts '%012x' "${ms}"
  r="$(od -An -N10 -tx1 /dev/urandom | tr -d ' \n')" # 20 random hex digits
  printf -v variant '%x' $(( (16#${r:3:1} & 3) | 8 ))
  printf '%s-%s-7%s-%s%s-%s' "${ts:0:8}" "${ts:8:4}" "${r:0:3}" "${variant}" "${r:4:3}" "${r:7:12}"
}

# Normalise a candidate UUID: strips {} and urn:uuid: and hyphens, then prints the
# 32 lowercase hex digits only if it is a valid UUID (version 1-8, RFC variant).
normalise_uuid() {
  local s
  s="$(lower "$1")"
  s="${s#urn:uuid:}"
  s="${s//[\{\}-]/}"
  [[ "${s}" =~ ^[0-9a-f]{32}$ ]] || return 1
  [[ "${s:12:1}" =~ ^[1-8]$ ]] || return 1
  [[ "${s:16:1}" =~ ^[89ab]$ ]] || return 1
  printf '%s' "${s}"
}

hyphenate() { printf '%s-%s-%s-%s-%s' "${1:0:8}" "${1:8:4}" "${1:12:4}" "${1:16:4}" "${1:20:12}"; }

items=()
# add_item <title> <subtitle> <arg>   (all JSON-safe: hex, hyphens, braces, \n, quotes escaped)
add_item() {
  items+=("    { \"title\": \"$1\", \"subtitle\": \"$2\", \"arg\": \"$3\", \"text\": { \"copy\": \"$3\", \"largetype\": \"$3\" }, \"valid\": true }")
}

# Update check (GitHub Releases). Reads a cache and refreshes it in the background,
# so it never slows the list down. Prints "<version>\t<url>" only when a newer release exists.
export UPDATE_REPO="stevensommer/alfred-workflows"
export UPDATE_TAG_PREFIX="uuid-generator-v"
# alfred_workflow_version is set by Alfred at run time
# shellcheck disable=SC2154
if update_line="$("$(dirname "$0")/update.sh" check 2>/dev/null)" && [[ -n "${update_line}" ]]; then
  new_version="${update_line%%$'\t'*}"
  new_url="${update_line#*$'\t'}"
  items+=("    {
      \"title\": \"Update available: UUID Generator ${new_version}\",
      \"subtitle\": \"You have ${alfred_workflow_version}  ·  ↩ download and install\",
      \"arg\": \"${new_url}\",
      \"variables\": { \"kind\": \"update\" },
      \"mods\": { \"cmd\": { \"valid\": false, \"subtitle\": \"Press ↩ to update\" } },
      \"valid\": true
    }")
fi

if [[ "${query}" =~ ^[0-9]+$ ]] && ((10#${query} >= 2 && 10#${query} <= 50)); then
  # Bulk mode: N UUIDs
  count=$((10#${query}))
  v4_lines="" v7_lines="" json=""
  for ((i = 0; i < count; i++)); do
    u4="$(in_default_case "$(gen_v4)")"
    u7="$(in_default_case "$(gen_v7)")"
    v4_lines+="${v4_lines:+\\n}${u4}"
    v7_lines+="${v7_lines:+\\n}${u7}"
    json+="${json:+, }\\\"${u4}\\\""
  done
  add_item "${count} UUIDs (v4)" "One per line  ·  ↩ copy  ·  ⌘↩ paste into frontmost app" "${v4_lines}"
  add_item "${count} UUIDs (v7)" "Time-ordered, one per line" "${v7_lines}"
  add_item "${count} UUIDs (v4) as a JSON array" "Quoted strings in square brackets, ready for code" "[${json}]"
else
  candidate=""
  if [[ -n "${query}" ]]; then
    candidate="$(normalise_uuid "${query}")" || candidate=""
  fi
  from="typed"
  if [[ -z "${candidate}" && -z "${query}" ]]; then
    clip="$(pbpaste 2>/dev/null | head -c 100 | tr -d '\n')"
    candidate="$(normalise_uuid "${clip}")" || candidate=""
    from="clipboard"
  fi

  if [[ -n "${candidate}" ]]; then
    # A valid UUID was typed (or is on the clipboard): show it reformatted first
    ver="${candidate:12:1}"
    sub="Valid UUID v${ver} from your ${from} text"
    [[ "${from}" == "clipboard" ]] && sub="Valid UUID v${ver} on your clipboard"
    hy="$(hyphenate "${candidate}")"
    add_item "$(in_default_case "${hy}")" "${sub}  ·  ↩ copy" "$(in_default_case "${hy}")"
    add_item "$(other_case "${hy}")" "Other case" "$(other_case "${hy}")"
    add_item "$(in_default_case "${candidate}")" "No hyphens" "$(in_default_case "${candidate}")"
    add_item "{$(upper "${hy}")}" "Uppercase in braces (Microsoft GUID style)" "{$(upper "${hy}")}"
  fi

  if [[ -z "${query}" ]]; then
    u4="$(gen_v4)"
    u7="$(gen_v7)"
    add_item "$(in_default_case "${u4}")" "Random UUID v4  ·  ↩ copy  ·  ⌘↩ paste into frontmost app" "$(in_default_case "${u4}")"
    add_item "$(other_case "${u4}")" "Other case" "$(other_case "${u4}")"
    add_item "$(in_default_case "${u4//-/}")" "No hyphens" "$(in_default_case "${u4//-/}")"
    add_item "{$(upper "${u4}")}" "Uppercase in braces (Microsoft GUID style)" "{$(upper "${u4}")}"
    add_item "$(in_default_case "${u7}")" "UUID v7 (time-ordered, good for database keys)" "$(in_default_case "${u7}")"
  elif [[ -z "${candidate}" ]]; then
    add_item "Not a valid UUID" "Type a number (2-50) for several UUIDs, or a UUID to reformat it" ""
    items[${#items[@]} - 1]="${items[${#items[@]} - 1]/\"valid\": true/\"valid\": false}"
  fi
fi

# "variables.kind" routes Return in info.plist: "copy" for normal rows, "update" for the update row
out=""
for item in "${items[@]}"; do out+="${out:+,$'\n'}${item}"; done
printf '{\n  "variables": { "kind": "copy" },\n  "items": [\n%s\n  ]\n}\n' "${out}"

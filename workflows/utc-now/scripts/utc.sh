#!/bin/bash
# UTC Now - Alfred Script Filter
# Prints Alfred JSON listing the current UTC date and time in several
# friendly formats. Works with the BSD date that ships with macOS.

# Force English day and month names regardless of the system locale
export LC_ALL=C

# Take ONE snapshot of the clock so every row shows the same second.
# Fields are separated by "|" and split into variables below.
now="$(date -u '+%A|%-d|%B|%Y|%H:%M:%S|%Y-%m-%dT%H:%M:%SZ|%s')"
IFS='|' read -r weekday day month year time iso epoch <<< "${now}"

# Local time (uses the Mac's own time zone) for easy comparison with UTC
local_now="$(date '+%A %-d %B %Y, %H:%M:%S %Z')"

# Build the friendly strings
full="${weekday} ${day} ${month} ${year}, ${time} UTC"
date_only="${weekday} ${day} ${month} ${year}"

# Update check (GitHub Releases). Reads a cache and refreshes it in the background,
# so it never slows the list down. Prints "<version>\t<url>" only when a newer release exists.
export UPDATE_REPO="stevensommer/alfred-workflows"
export UPDATE_TAG_PREFIX="utc-now-v"
update_item=""
# alfred_workflow_version is set by Alfred at run time
# shellcheck disable=SC2154
if update_line="$("$(dirname "$0")/update.sh" check 2>/dev/null)" && [[ -n "${update_line}" ]]; then
  new_version="${update_line%%$'\t'*}"
  new_url="${update_line#*$'\t'}"
  update_item=$(cat <<ITEM
    {
      "title": "Update available: UTC Now ${new_version}",
      "subtitle": "You have ${alfred_workflow_version}  ·  ↩ download and install",
      "arg": "${new_url}",
      "variables": { "kind": "update" },
      "mods": { "cmd": { "valid": false, "subtitle": "Press ↩ to update" } },
      "valid": true
    },
ITEM
)
fi

# Emit the Script Filter JSON.
#  - "rerun": 1 makes Alfred refresh the list every second so it behaves like a live clock
#  - "arg" is what gets copied when you press Return on a row
#  - "text.copy" is what gets copied with Cmd+C on a row
cat <<EOF
{
  "rerun": 1,
  "variables": { "kind": "copy" },
  "items": [
${update_item}
    {
      "title": "${full}",
      "subtitle": "Current UTC date and time (live)  ·  ↩ copy  ·  ⌘↩ paste into frontmost app",
      "arg": "${full}",
      "text": { "copy": "${full}", "largetype": "${full}" },
      "valid": true
    },
    {
      "title": "${date_only}",
      "subtitle": "UTC date",
      "arg": "${date_only}",
      "text": { "copy": "${date_only}", "largetype": "${date_only}" },
      "valid": true
    },
    {
      "title": "${time} UTC",
      "subtitle": "UTC time (24-hour)",
      "arg": "${time} UTC",
      "text": { "copy": "${time} UTC", "largetype": "${time} UTC" },
      "valid": true
    },
    {
      "title": "${iso}",
      "subtitle": "ISO 8601 timestamp",
      "arg": "${iso}",
      "text": { "copy": "${iso}", "largetype": "${iso}" },
      "valid": true
    },
    {
      "title": "${epoch}",
      "subtitle": "Unix timestamp (seconds since 1 January 1970 UTC)",
      "arg": "${epoch}",
      "text": { "copy": "${epoch}", "largetype": "${epoch}" },
      "valid": true
    },
    {
      "title": "${local_now}",
      "subtitle": "Your local time, for comparison",
      "arg": "${local_now}",
      "text": { "copy": "${local_now}", "largetype": "${local_now}" },
      "valid": true
    }
  ]
}
EOF

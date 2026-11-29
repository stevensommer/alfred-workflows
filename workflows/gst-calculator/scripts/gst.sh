#!/bin/bash
# GST Calculator - Alfred Script Filter
# Splits a price into ex-GST price, GST and total at the configured GST rate
# (workflow setting "gst_rate", a percentage; defaults to 10, Australia's rate).
#
#   gst 100 inc   100 already includes GST
#   gst 100 ex    100 excludes GST (also "exc"; "incl"/"excl" work too)
#   gst 100       no suffix: shows both cases
#
# All maths is done in whole cents (integers), with the GST rounded once to the
# nearest cent and the other figures derived from it, so the three rows always add up.

# Take the query as typed, lower-cased, without "$" or thousands commas
query="$(printf '%s' "${1:-}" | tr '[:upper:]' '[:lower:]')"
query="${query//,/}"
query="${query//\$/}"
query="${query#"${query%%[![:space:]]*}"}" # trim leading whitespace
query="${query%"${query##*[![:space:]]}"}" # trim trailing whitespace

# Update check (GitHub Releases). Reads a cache and refreshes it in the background,
# so it never slows the list down. Prints "<version>\t<url>" only when a newer release exists.
export UPDATE_REPO="stevensommer/alfred-workflows"
export UPDATE_TAG_PREFIX="gst-calculator-v"

# GST rate as basis points (1% = 100), so the maths stays in integers. Accepts "15", "12.5", "10%".
rate_pattern='^([0-9]{1,3})(\.([0-9]{0,2}))?%?$'
rate_ok=1
# gst_rate is set by Alfred at run time from the workflow's configuration
# shellcheck disable=SC2154
rate_input="${gst_rate:-10}"
rate_input="${rate_input//[[:space:]]/}"
if [[ "${rate_input}" =~ ${rate_pattern} ]]; then
  rate_frac="${BASH_REMATCH[3]}00"
  rate_bp=$((10#${BASH_REMATCH[1]} * 100 + 10#${rate_frac:0:2}))
  ((rate_bp <= 10000)) || rate_ok=0
else
  rate_ok=0
fi
if ((rate_ok)); then
  # Label for subtitles: "10", "15", "12.5"
  rate_label="$((rate_bp / 100))"
  if ((rate_bp % 100 != 0)); then
    rate_label="$(printf '%d.%02d' $((rate_bp / 100)) $((rate_bp % 100)))"
    rate_label="${rate_label%0}"
  fi
else
  rate_bp=1000
  rate_label="10"
fi

items=()

# alfred_workflow_version is set by Alfred at run time
# shellcheck disable=SC2154
if update_line="$("$(dirname "$0")/update.sh" check 2>/dev/null)" && [[ -n "${update_line}" ]]; then
  new_version="${update_line%%$'\t'*}"
  new_url="${update_line#*$'\t'}"
  items+=("    {
      \"title\": \"Update available: GST calculator ${new_version}\",
      \"subtitle\": \"You have ${alfred_workflow_version}  ·  ↩ download and install\",
      \"arg\": \"${new_url}\",
      \"variables\": { \"kind\": \"update\" },
      \"mods\": { \"cmd\": { \"valid\": false, \"subtitle\": \"Press ↩ to update\" } },
      \"valid\": true
    }")
fi

# Whole cents -> "123.45"
fmt() { printf '%d.%02d' $(($1 / 100)) $(($1 % 100)); }

# Add one copyable row. Args: title, subtitle, value to copy.
add_row() {
  items+=("    {
      \"title\": \"$1\",
      \"subtitle\": \"$2\",
      \"arg\": \"$3\",
      \"text\": { \"copy\": \"$3\", \"largetype\": \"$1\" },
      \"valid\": true
    }")
}

# Add a row that does nothing when selected. Args: title, subtitle.
add_note() {
  items+=("    {
      \"title\": \"$1\",
      \"subtitle\": \"$2\",
      \"valid\": false
    }")
}

# Add the Ex-GST / GST / Total rows. Args: mode (inc|ex), amount in cents, context text for the subtitles.
add_split() {
  local mode="$1" cents="$2" ctx="$3" ex gst total
  if [[ "${mode}" == "inc" ]]; then
    total="${cents}"
    # total * rate / (100% + rate), rounded to the nearest cent
    gst=$(((total * rate_bp * 2 + (10000 + rate_bp)) / (2 * (10000 + rate_bp))))
    ex=$((total - gst))
  else
    ex="${cents}"
    gst=$(((ex * rate_bp + 5000) / 10000)) # ex * rate, rounded to the nearest cent
    total=$((ex + gst))
  fi
  add_row "Ex-GST: \$$(fmt "${ex}")" "Price excluding GST${ctx}" "$(fmt "${ex}")"
  add_row "GST: \$$(fmt "${gst}")" "GST amount at ${rate_label}%${ctx}" "$(fmt "${gst}")"
  add_row "Total: \$$(fmt "${total}")" "Price including GST${ctx}" "$(fmt "${total}")"
}

# Digits with an optional decimal part, then an optional inc/ex word
pattern='^([0-9]{0,12})(\.([0-9]*))?[[:space:]]*(inc|incl|ex|exc|excl)?$'

if ((!rate_ok)); then
  add_note "Invalid GST rate" "Got \"${rate_input//[^0-9A-Za-z.%-]/}\". Set a rate from 0 to 100, e.g. 10 or 15, in the workflow's configuration"
elif [[ -z "${query}" ]]; then
  add_note "GST calculator (${rate_label}% GST)" "Type an amount, then inc or ex, e.g. 100 inc  ·  100 ex"
elif [[ "${query}" == *[0-9]* && "${query}" =~ ${pattern} ]]; then # a glob for "has a digit", so BASH_REMATCH comes from the pattern
  whole="${BASH_REMATCH[1]}"
  frac="${BASH_REMATCH[3]}000"
  word="${BASH_REMATCH[4]}"
  # Cents from the first two decimals, rounding half up on the third
  cents=$((10#${whole:-0} * 100 + 10#${frac:0:2}))
  if ((10#${frac:2:1} >= 5)); then cents=$((cents + 1)); fi

  case "${word}" in
    inc | incl) add_split inc "${cents}" "" ;;
    ex | exc | excl) add_split ex "${cents}" "" ;;
    *)
      # No suffix: show both readings of the amount
      add_split ex "${cents}" "  ·  if \$$(fmt "${cents}") excludes GST"
      add_split inc "${cents}" "  ·  if \$$(fmt "${cents}") includes GST"
      ;;
  esac
else
  add_note "Not a valid amount" "Try 100, 100 inc or 100 ex"
fi

# Emit the Script Filter JSON.
#  - top-level "kind" routes ordinary rows to the copy action; the update row sets its own
printf '{\n  "variables": { "kind": "copy" },\n  "items": [\n'
sep=""
for item in "${items[@]}"; do
  printf '%s%s' "${sep}" "${item}"
  sep=$',\n'
done
printf '\n  ]\n}\n'

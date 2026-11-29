#!/bin/bash
# Open the folder for your own brand files, creating it (with a template) on first use.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
dir="${alfred_workflow_data:-$HOME/Library/Application Support/Alfred/Workflow Data/brand-colours.sommer.co}/brands"
mkdir -p "$dir"
[ -e "$dir/_template.json" ] || cp "$here/../brands/_template.json" "$dir/_template.json"
open "$dir"

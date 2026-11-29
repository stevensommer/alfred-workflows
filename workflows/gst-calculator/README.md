# GST Calculator

Type `gst` followed by an amount and `inc` or `ex` in Alfred to split a price into its ex-GST price, GST amount and total. The GST rate is 10% (Australia) unless you change it.

**Setting your rate:** open the workflow in Alfred, click **[x]** (Configure Workflow) and set **GST rate (%)**, e.g. `15` for New Zealand. Decimals work (`12.5`); the range is 0 to 100.

```
gst 100 inc    →  Ex-GST $90.91, GST $9.09, Total $100.00
gst 100 ex     →  Ex-GST $100.00, GST $10.00, Total $110.00
gst 100        →  both of the above
```

- `exc`, `incl` and `excl` also work, as do `$` and thousands commas (`gst $1,200 ex`).
- The GST is rounded once to the nearest cent and the other figures are derived from it, so the three rows always add up.

| Key        | Action                                        |
| ---------- | --------------------------------------------- |
| Return     | Copy the selected number (e.g. `90.91`)       |
| Cmd+Return | Paste the selected number into the frontmost app |
| Cmd+L      | Large type                                    |

## Layout

- `info.plist`: workflow definition (edit in Alfred or by hand)
- `scripts/gst.sh`: the Script Filter, run from the plist as `/bin/bash ./scripts/gst.sh "$1"`. Does the maths in whole cents.
- `scripts/update.sh`: symlink to the shared `lib/update.sh` updater (shows an "Update available" row when a newer GitHub release exists)
- `icon.png`

The rate comes from the `gst_rate` workflow variable (the **GST rate (%)** setting in `info.plist`'s `userconfigurationconfig`). `scripts/gst.sh` converts it to basis points so all the maths stays in integers.

Build the installable file with `scripts/build.sh gst-calculator` → `dist/GST calculator.alfredworkflow`.

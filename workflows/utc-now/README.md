# UTC Now

Type `utc` in Alfred to see the current UTC date and time, refreshed every second.

| Key         | Action                                  |
| ----------- | --------------------------------------- |
| Return      | Copy the selected row                   |
| Cmd+Return  | Paste the selected row into the frontmost app |
| Cmd+C       | Copy the row text                       |
| Cmd+L       | Large type                              |

## Layout

- `info.plist`: workflow definition (edit in Alfred or by hand)
- `scripts/utc.sh`: the Script Filter, run from the plist as `/bin/bash ./scripts/utc.sh`
- `scripts/update.sh`: symlink to the shared `lib/update.sh` updater (shows an "Update available" row when a newer GitHub release exists)
- `icon.png`

Build the installable file with `scripts/build.sh utc-now` → `dist/UTC Now.alfredworkflow`.

# UUID Generator

Type `uuid` in Alfred to generate a random v4 UUID. A new UUID is generated on every keypress.

| You type | You get |
| -------- | ------- |
| `uuid` | A v4 UUID, the same one uppercase / without hyphens / as a `{GUID}`, and a v7 (time-ordered) UUID. If your clipboard holds a valid UUID, it is offered first, reformatted. |
| `uuid 5` | Any number from 2 to 50: that many UUIDs, one per line (v4 or v7) or as a JSON array |
| `uuid <uuid>` | Checks the UUID you typed (hyphens, braces and `urn:uuid:` are all fine), shows its version, and reformats it |

**Default case** (workflow configuration, in Alfred's workflow settings): lowercase or uppercase for the first row, the no-hyphen row and the bulk lists.

| Key         | Action                                        |
| ----------- | --------------------------------------------- |
| Return      | Copy the selected row                         |
| Cmd+Return  | Paste the selected row into the frontmost app |
| Cmd+C       | Copy the row text                             |
| Cmd+L       | Large type                                    |

## Layout

- `info.plist`: workflow definition (edit in Alfred or by hand)
- `scripts/uuid.sh`: the Script Filter, run from the plist as `/bin/bash ./scripts/uuid.sh`; uses macOS `uuidgen` (v4), `od` and `perl` (v7: millisecond clock plus random bits) and `pbpaste` (clipboard check)
- `scripts/update.sh`: symlink to the shared `lib/update.sh` updater (shows an "Update available" row when a newer GitHub release exists)
- `icon.png`

Imported from a hand-made workflow whose Return action was a single keyword Run Script (`uuidgen`, lowercased, copied straight to the clipboard). It is now a Script Filter so the UUID is visible before copying and the shared updater can add its row. The bundle ID changed from `co.steven.uuid-generator` to `co.sommer.uuid-generator` to follow the repo convention, so an Alfred copy of the original will not be replaced on import; delete it.

Build the installable file with `scripts/build.sh uuid-generator` → `dist/UUID Generator.alfredworkflow`.

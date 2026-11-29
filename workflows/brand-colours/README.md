# Brand Colours

Type `brand` in Alfred, then start typing a colour name (`ochre`, `navy`, `sandstone`), group, brand or hex. Results filter as you type, each with a colour swatch.

| Key         | Action                           |
| ----------- | -------------------------------- |
| Return      | Copy hex                         |
| Cmd+Return  | Paste hex into the frontmost app |
| Opt+Return  | Copy `rgb(r, g, b)`              |
| Cmd+C       | Copy hex (without leaving Alfred) |
| Cmd+L       | Large type                       |

Workflow settings (Configure Workflow): hex in upper or lower case, with or without `#`.

## Brands

The core University of Sydney palette is built in (`brands/usyd.json`): Ochre, Sandstone, Black, Charcoal, White, Light Grey and the tertiary Heritage Rose, Jacaranda, Navy and Eucalypt. Hex values come from the University of Sydney design system.

To add your own, choose **Add or edit brands…** (last row of `brand`). It opens `~/Library/Application Support/Alfred/Workflow Data/brand-colours.sommer.co/brands/` (created on first use, with a `_template.json`). Add one `.json` file per brand; it shows up straight away. With more than one brand, each row's subtitle names its brand and you can search by brand name. Files in that folder survive workflow updates, and a file with the same `id` as a bundled brand replaces it.

```json
{
  "id": "acme",
  "name": "Acme Corp",
  "colours": [
    { "name": "Acme Red", "hex": "#d62828", "group": "Primary" },
    { "name": "Sand", "hex": "#f7e8d0" }
  ]
}
```

- Required: `colours`, and for each colour `name` and `hex` (`#rgb` or `#rrggbb`). `id` defaults to the file name and `name` to `id`. `group` is optional.
- Files starting with `_` or `.` are ignored. A file with invalid JSON, or a colour with a bad hex, is skipped and listed as a "Skipped brand file" row.

## Layout

- `info.plist`: Script Filter (`brand`) -> Conditional on `{var:kind}`: `copy` to Copy to Clipboard (+ notification), `update` to `scripts/update.sh install`, `manage` to `scripts/manage.sh`. Cmd+Return goes to a Copy to Clipboard with auto-paste; Opt+Return copies the rgb value.
- `scripts/brands.js`: the Script Filter. JXA (`osascript -l JavaScript`), so nothing beyond macOS is needed. Reads the brand files, draws each swatch once into the workflow cache, and adds the update row when a newer release exists. Alfred does the filtering using each item's `match`.
- `scripts/manage.sh`: opens (and creates) the user brands folder.
- `scripts/update.sh`: symlink to the shared `lib/update.sh`.
- `brands/`: bundled brands. `_template.json` is copied to the user folder by `manage.sh`.

Build with `scripts/build.sh brand-colours` -> `dist/Brand Colours.alfredworkflow`. Release with `scripts/release.sh brand-colours`.

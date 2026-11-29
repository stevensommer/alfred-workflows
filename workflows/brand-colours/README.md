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

No brand is built in. The first time you type `brand`, the only row is **Set up your first brand**. Press Return and a window opens: name the brand, then add each colour with a name, a hex value (a swatch previews it as you type) and an optional group such as Primary. Press Return in any of the colour fields to add it, then **Save brand** (Cmd+Return). Already have the colours as JSON? **Paste JSON…** adds them to the list (a brand file, a list of `{name, hex}` colours, or a simple `{"Ochre": "#e64626"}` map; a pasted `name` fills the brand name if it is empty). The colours show up in `brand` straight away.

Later, the last rows of `brand` are **Edit <brand>…** (one per brand) and **Add a brand…**. Editing lets you add, change (double-click a colour, or **Edit selected**) or remove colours, and delete the whole brand (it goes to the Bin). With more than one brand, each row's subtitle names its brand and you can search by brand name.

Brands are saved as one JSON file each in `~/Library/Application Support/Alfred/Workflow Data/brand-colours.sommer.co/brands/`, which survives workflow updates. You never need to edit them by hand, but you can (or copy a file between Macs):

```json
{
  "name": "Acme Corp",
  "colours": [
    { "name": "Acme Red", "hex": "#d62828", "group": "Primary" },
    { "name": "Sand", "hex": "#f7e8d0" }
  ]
}
```

- Required: `colours`, and for each colour `name` and `hex` (`#rgb` or `#rrggbb`). `group` is optional. A brand's id is its file name; `name` defaults to it.
- Files starting with `_` or `.` are ignored. A file with invalid JSON, or a colour with a bad hex, is skipped and listed as a "Skipped brand file" row.

## Layout

- `info.plist`: Script Filter (`brand`) -> Conditional on `{var:kind}`: `copy` to Copy to Clipboard (+ notification), `update` to `scripts/update.sh install`, `manage` to the Alfred UI object (`brands.alfredui`, its own window; the input is the brand file name to edit, or empty for a new brand). Cmd+Return goes to a Copy to Clipboard with auto-paste; Opt+Return copies the rgb value.
- `scripts/brands.js`: the Script Filter. JXA (`osascript -l JavaScript`), so nothing beyond macOS is needed. Reads the brand files, draws each swatch once into the workflow cache, and adds the update row when a newer release exists. Alfred does the filtering using each item's `match`.
- `brands.alfredui/`: the brand editor window. `ui.json` is the layout; `scripts/ui` is one JXA script with a command per event (`load`, `preview`, `add`, `edit`, `remove`, `import`, `save`, `delete`). The colour list lives in the `colours` UI variable and is passed to the script as an environment variable. `actions/add.json` is shared by the Return keys and the Add button; `components/import-sheet.json` is the Paste JSON sheet.
- `scripts/update.sh`: symlink to the shared `lib/update.sh`.

Build with `scripts/build.sh brand-colours` -> `dist/Brand Colours.alfredworkflow`. Release with `scripts/release.sh brand-colours`.

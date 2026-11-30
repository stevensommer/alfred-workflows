# Alfred Workflows

A collection of [Alfred 6](https://www.alfredapp.com/) workflows, distributed through [GitHub Releases](https://github.com/stevensommer/alfred-workflows/releases).

| Workflow | Keyword | What it does |
| -------- | ------- | ------------ |
| [UTC Now](workflows/utc-now/README.md) | `utc` | Shows the current UTC date and time (live); copy or paste any row |
| [Brand Colours](workflows/brand-colours/README.md) | `brand` | Search brand colours by name and copy the hex value; add your brands in a built-in editor window |
| [GST calculator](workflows/gst-calculator/README.md) | `gst` | Split a price into ex-GST, GST and total (10% GST); add `inc` or `ex` after the amount |
| [UUID Generator](workflows/uuid-generator/README.md) | `uuid` | Generate random UUIDs (v4, v7), several at once with `uuid 5`, or check and reformat one; copy or paste any row |

Alfred needs the Powerpack to run workflows.

## Install

1. Open the [Releases page](https://github.com/stevensommer/alfred-workflows/releases) and find the latest release for the workflow you want (releases are named `<workflow>-v<version>`, e.g. `utc-now-v1.0.1`).
2. Download the `.alfredworkflow` file from the release's **Assets**.
3. Double-click the file. Alfred shows an import dialog; click **Import**.

Or install from the terminal (this example is UTC Now 1.0.1):

```bash
curl -fsSL -o /tmp/utc-now.alfredworkflow https://github.com/stevensommer/alfred-workflows/releases/download/utc-now-v1.0.1/UTC.Now.alfredworkflow && open /tmp/utc-now.alfredworkflow
```

Alfred cannot install a workflow straight from a URL, so downloading the file and opening it is the only way in. The same file is also committed in [`dist/`](dist/), but the Releases page is the source for versioned downloads.

## Updating

Workflows check GitHub for newer releases themselves. When one is available, an **Update available** row appears at the top of the workflow's results. Press Return on it: the new version is downloaded and Alfred opens its import dialog. Click **Import** and the new version replaces the old one (Alfred matches workflows by bundle ID).

The check is cached and runs in the background, so it never slows the workflow down. See the first item under [Troubleshooting](#troubleshooting) for the timing.

## Troubleshooting

### The update row doesn't appear after a new release

Expected, up to a point. Each workflow remembers the latest release it found for **24 hours** (the TTL is deliberate) and refreshes it in a background process. So:

- A copy can take **up to 24 hours** to notice a new release.
- The check is non-blocking: when the cache goes stale, the *current* run still uses the old answer and starts a refresh behind the scenes. The row shows up on a later run (typically a few seconds after).
- A check made just before a release (for example while testing) will keep saying "no update" until the cache expires.

To check right now, delete the workflow's cache file, type the keyword once, wait 2-3 seconds, then type it again:

```bash
rm ~/Library/Caches/com.runningwithcrayons.Alfred/Workflow\ Data/<bundle id>/latest-release
```

Bundle IDs: UTC Now is `utc-now.sommer.co`, Brand Colours is `brand-colours.sommer.co`, GST calculator is `co.sommer.gstcalc`, UUID Generator is `co.sommer.uuid-generator`. Other workflows use the `bundleid` in their `workflows/<name>/info.plist`.

The row also only appears if the release version is higher than the installed version. If you get the same version again, there is nothing to update.

### The "Update available" row says nothing or nothing happens on Return

- Open the workflow in Alfred, click the debugger (bug) icon at the top right, and press Return on the row again; script output and errors are logged there.
- The updater only downloads from `https://github.com/...` URLs and needs a working internet connection. If you are offline, or GitHub is rate limiting you (60 anonymous API requests per hour per IP), the check silently does nothing and tries again after the cache expires.

### macOS blocks the download or the import

Files downloaded with a browser are quarantined. If Alfred or macOS refuses to open the file, right-click it and choose **Open With → Alfred**, or install it with the `curl` command above (which does not set the quarantine flag).

### Installing didn't replace the old version / I have two copies

Alfred matches workflows by bundle ID. If an older copy was created by hand (different bundle ID), delete it in Alfred's workflow list and import again.

## Development

See [`AGENTS.md`](AGENTS.md) for the repository layout, how to build with `scripts/build.sh`, how to cut a release with `scripts/release.sh`, and how the update check and cache work.

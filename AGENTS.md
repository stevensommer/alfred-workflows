# Alfred Workflows

Workflows for Alfred 6. Workflow UIs are built mainly with the `/alfred-ui` skill (`.alfredui` bundles / `ui.json`).

`README.md` is the user-facing install, update and troubleshooting guide; keep it in step with changes to the update flow or cache behaviour documented below.

## Layout

- `workflows/<name>/`: unpacked workflow source (`info.plist`, `icon.png`, `scripts/`, any `.alfredui` bundles). This is the source of truth; edit here.
- `dist/`: built `.alfredworkflow` files, committed. Regenerate with `scripts/build.sh [name]` after any change to a workflow.
- `lib/update.sh`: shared GitHub Releases updater. Each workflow symlinks it at `scripts/update.sh` (the build dereferences it) and sets `UPDATE_REPO` / `UPDATE_TAG_PREFIX` before calling `update.sh check`.
- `.github/workflows/release.yml`: builds and publishes a release when a `<folder>-v<version>` tag is pushed.
- Keep script logic in `scripts/*.sh` (or similar) files, not inlined in `info.plist`.

## Releasing a workflow

1. Bump `version` in `workflows/<name>/info.plist`, run `scripts/build.sh <name>`, commit and push.
2. Run `scripts/release.sh <name>`. It tags `<name>-v<version>`, and the Action attaches the built `.alfredworkflow` to a GitHub release.
3. Installed copies see the new release via their update row (checked at most once a day) and update through Alfred's import dialog.

Releases live in one repo; each workflow has its own tag prefix, so the updater must filter the release list by prefix (never `/releases/latest`).

### Update check cache

`lib/update.sh` caches the latest known release in `latest-release` inside the workflow's cache folder (`~/Library/Caches/com.runningwithcrayons.Alfred/Workflow Data/<bundle id>/`, i.e. `$alfred_workflow_cache`).

- **TTL is 24 hours on purpose** (`CACHE_TTL` in `lib/update.sh`; keep it that way). The check never blocks: a stale cache is refreshed in a detached background process, and the row is built from whatever is cached.
- **Consequence:** an installed copy can take up to 24 hours to notice a new release. A check made just before a release (for example while testing) will say "no update" until the cache expires.
- **To test an update immediately**, delete the cache file, then type the workflow keyword and wait 2-3 seconds for the background refresh (the first run shows nothing, a later run shows the row):

  ```bash
  rm ~/Library/Caches/com.runningwithcrayons.Alfred/Workflow\ Data/<bundle id>/latest-release
  ```

- The update row only appears when the cached release is newer than `$alfred_workflow_version` (the `version` in `info.plist`), so bump the plist version for every release.
- The update row's Return action is routed by a Conditional on `{var:kind}`: the script filter sets `kind` to `copy` for every row and `update` on the update row. Workflows that add the updater need the same Conditional and a Run Script object calling `update.sh install "$1"`.

Verified end to end in Alfred with 1.0.0 → 1.0.1: the update row appears, Return downloads the release and opens Alfred's import dialog, and the new version replaces the old one.

## Agent skills

### Issue tracker

Issues and specs are local markdown files under `.scratch/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.

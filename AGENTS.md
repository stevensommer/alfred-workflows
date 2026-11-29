# Alfred Workflows

Workflows for Alfred 6. Workflow UIs are built mainly with the `/alfred-ui` skill (`.alfredui` bundles / `ui.json`).

`README.md` is the user-facing install, update and troubleshooting guide; keep it in step with changes to the update flow or cache behaviour documented below.

## Layout

- `workflows/<name>/`: unpacked workflow source (`info.plist`, `icon.png`, `scripts/`, any `.alfredui` bundles). This is the source of truth; edit here.
- `dist/`: built `.alfredworkflow` files, committed. Regenerate with `scripts/build.sh [name]` after any change to a workflow.
- `lib/update.sh`: shared GitHub Releases updater. Each workflow symlinks it at `scripts/update.sh` (the build dereferences it) and sets `UPDATE_REPO` / `UPDATE_TAG_PREFIX` before calling `update.sh check`.
- `lib/plist.sh`: `plist_get` / `plist_lint` helpers that use `plutil` on macOS and python3's `plistlib` elsewhere. Use these instead of calling `plutil` directly in anything CI runs.
- `scripts/check.sh`: repo consistency checks (plists, versions, unique bundle IDs, updater symlink, `dist/` matching a fresh build). Run it before pushing.
- `.github/workflows/ci.yml`: on PRs and pushes to `main`, runs `scripts/check.sh`, ShellCheck (config in `.shellcheckrc`) and actionlint.
- `.github/workflows/release.yml`: builds and publishes a release when a `<folder>-v<version>` tag is pushed.
- Keep script logic in `scripts/*.sh` (or similar) files, not inlined in `info.plist`.

## Creating a new workflow

`workflows/utc-now/` is the reference example; copy its structure.

1. **Folder:** `workflows/<name>/`, lowercase with hyphens (e.g. `my-workflow`). The folder name is the release tag prefix (`<name>-v<version>`), so it must be stable; renaming it later breaks update checks for installed copies.
2. **`info.plist`:**
   - `bundleid`: unique and never changed afterwards (Alfred replaces an installed workflow with the same bundle ID on import; the updater's cache folder is named after it). Pattern for new workflows: reverse-DNS, `co.sommer.<name>` (e.g. `co.sommer.gstcalc`). `utc-now` (`utc-now.sommer.co`) and `brand-colours` (`brand-colours.sommer.co`) predate this and keep their IDs, because changing a shipped ID stops installed copies from updating.
   - `name`: the display name. The built file is `dist/<name>.alfredworkflow`, and the release asset is named after it (GitHub turns spaces into dots).
   - `version`: start at `1.0.0`.
   - `createdby`, `description`, `readme`, `webaddress` as in `utc-now`.
3. **Other files:** `icon.png`, `scripts/` for the logic (not inlined in the plist), and a `README.md` (excluded from the built bundle). The release workflow publishes the README as the release notes, stopping at the `## Layout` heading, so write everything above it for users (what it does, keys, settings) and put developer notes under `## Layout`.
4. **Update check:** every workflow gets the shared updater, wired as follows.
   - `ln -s ../../../lib/update.sh workflows/<name>/scripts/update.sh`. The build dereferences the symlink, so the bundle contains a real file.
   - In the Script Filter script, before building the JSON, export `UPDATE_REPO="stevensommer/alfred-workflows"` and `UPDATE_TAG_PREFIX="<name>-v"`, run `"$(dirname "$0")/update.sh" check`, and when it prints `<version>\t<url>` emit an update row as the first item. Copy the block from `workflows/utc-now/scripts/utc.sh` (title "Update available: …", `arg` = the URL, `"variables": { "kind": "update" }`, `mods.cmd.valid` false). Also set top-level `"variables": { "kind": "<your normal kind>" }` in the JSON so ordinary rows route correctly.
   - In `info.plist`, connect the Script Filter's Return output to a **Conditional** (`alfred.workflow.utility.conditional`) testing `{var:kind}` (match mode 0, "is equal to"): `update` goes to a **Run Script** (`alfred.workflow.action.script`, `scriptargtype` 1) running `/bin/bash ./scripts/update.sh install "$1"`, and every other kind goes to the workflow's normal action. Copy the Conditional, the Run Script and the `sourceoutputuid` connections from `utc-now`, and give new objects new UUIDs.
   - Modifier connections (e.g. Cmd+Return) can stay wired straight from the Script Filter. Set `valid: false` on the update row's mods so they do nothing for it.
5. **Build and check:** `scripts/build.sh <name>` (this also lints `info.plist`), run `scripts/check.sh`, then import `dist/<name>.alfredworkflow` into Alfred to try it. The update row cannot appear until a newer release exists; test it using the steps under "Update check cache".
6. **Register:** add a row to the workflow table in the root `README.md` (name, keyword, one-line description), commit `workflows/<name>/` and `dist/`, push.
7. **First release:** follow "Releasing a workflow" below. The first tag is `<name>-v1.0.0`.

## CI

`.github/workflows/ci.yml` runs on every PR and every push to `main`, and fails if `scripts/check.sh`, ShellCheck or actionlint fail. The most common failure is a stale `dist/`: re-run `scripts/build.sh [name]` and commit the result.

- **Keep CI on `ubuntu-latest`, in one job.** macOS runners use 10x the free-tier minutes, and every extra job rounds up to a whole billed minute. Don't add macOS-only tools (`plutil`, `sips`, ...) to anything CI runs; go through `lib/plist.sh` or a portable equivalent. To test the Linux code path on a Mac: `PLIST_BACKEND=python scripts/check.sh`.
- `dist/` is compared by extracted contents, not bytes, because zip embeds timestamps and no two builds are byte-identical.
- Scripts must pass ShellCheck. For variables Alfred provides at run time (e.g. `alfred_workflow_version`) add `# shellcheck disable=SC2154` with a short reason.
- To run the same checks locally: `scripts/check.sh`, `shellcheck $(git ls-files '*.sh')` and `actionlint`.

## Releasing a workflow

Use this for the first release of a new workflow and for every later update.

1. Bump `version` in `workflows/<name>/info.plist`, run `scripts/build.sh <name>`, commit and push.
   - For a brand-new workflow, `version` is already `1.0.0`, so skip the bump.
   - Use plain `X.Y.Z` versions (the updater compares with `sort -V` and skips pre-releases and drafts).
2. Run `scripts/release.sh <name>`. It refuses unless the working tree is clean, HEAD is pushed and the tag doesn't exist yet, then asks `[y/N]` before tagging `<name>-v<version>` and pushing the tag. The Action (`.github/workflows/release.yml`) checks the tag version matches `info.plist`, rebuilds, and attaches the `.alfredworkflow` to a GitHub release whose notes are the workflow's README (up to `## Layout`) plus an install line.
3. Watch the **Release workflow** run on GitHub (Actions tab) and confirm the release has the `.alfredworkflow` asset. If the run fails (e.g. tag/plist version mismatch), fix it, delete the tag locally and on GitHub (`git tag -d <tag>`, `git push origin :refs/tags/<tag>`), and release again.
4. Installed copies see the new release via their update row (checked at most once a day) and update through Alfred's import dialog.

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

# Alfred Workflows

Workflows for Alfred 6. Workflow UIs are built mainly with the `/alfred-ui` skill (`.alfredui` bundles / `ui.json`).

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

## Agent skills

### Issue tracker

Issues and specs are local markdown files under `.scratch/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.

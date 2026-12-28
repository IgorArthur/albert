# Albert: Personal Trainer — LinkedIn Release Announcements

Per Compasso Tech policy, LinkedIn posts are generated **only for Minor (`1.Y.0`) and Major (`X.0.0`) releases** (never for individual feature commits or patch `x.y.Z` hotfixes).

## Directory Structure

```text
albert/docs/linkedin/
├── README.md                # Release posting workflow & schema reference
├── release_history.json     # Chronological ledger of announced minor/major releases (deduplication & diff anchor)
└── releases/                # Generated release bundles (v1.1.0.json, v1.1.0.md, v2.0.0.json, ...)
    └── .gitkeep
```

## How to Generate a Release Announcement

When cutting a new minor or major release (e.g. `1.1.0` or `2.0.0` in `albert/pubspec.yaml`), ask Antigravity:

> *"Draft the LinkedIn release post for Albert 1.1.0"*

The **`squad-release-post`** skill (from the global `compasso-squad` plugin) will:
1. Validate via `check_semver_gate.py` that the version is `MINOR` (`x.Y.0`) or `MAJOR` (`X.0.0`).
2. Invoke the **`compasso-linkedin`** persona to inspect `git log`, `albert/docs/specs/`, and `release_history.json`.
3. Output:
   - `releases/v<version>.json` — strict JSON payload (`version`, `release_type`, `target_page`, `post_text`, `recommended_asset`, `first_comment`, `compasso_tech_repost_note`) ready for Make.com / webhook / API consumption.
   - `releases/v<version>.md` — human-readable Portuguese-first + English preview.
4. Append the release metadata to `release_history.json`.

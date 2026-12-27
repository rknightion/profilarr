# profilarr - Profilarr v2 database for Radarr and Sonarr

[![CI](https://github.com/rknightion/profilarr/actions/workflows/ci.yml/badge.svg)](https://github.com/rknightion/profilarr/actions/workflows/ci.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/rknightion/profilarr/badge)](https://scorecard.dev/viewer/?uri=github.com/rknightion/profilarr)
[![Profilarr v2.0+](https://img.shields.io/badge/Profilarr-v2.0%2B-003f40?style=flat)](pcd.json)
[![Licence: MIT](https://img.shields.io/badge/Licence-MIT-003f40?style=flat)](pcd.json)

A curated **Profilarr Compliant Database (PCD)** (`rk-profilarr-db`) providing quality profiles, custom formats, regex patterns, delay profiles and media management settings for **Radarr** and **Sonarr**. Built for [Profilarr v2](https://github.com/Dictionarry-Hub/profilarr) (`minimum_version` 2.0.0) using append-only Operational SQL (OSQL) - not compatible with Profilarr v1 (the retired v1 YAML database is preserved at git tag `v1-final`).

## Use in Profilarr v2

1. If you are new to Profilarr, start with the [Profilarr v2 installation guide](https://v2.dictionarry.dev/profilarr-setup/installation/).
   In Profilarr, open **Databases -> Link** and add this repository on branch `main`:
   ```text
   https://github.com/rknightion/profilarr
   ```
   Profilarr resolves the [`Dictionarry-Hub/schema`](https://github.com/Dictionarry-Hub/schema) dependency automatically from [`pcd.json`](pcd.json).
2. Connect your Radarr and Sonarr instances under **Settings -> Arr**.
3. Use the profile table below to choose what to sync to each instance.

## How it works

A PCD stores configuration as an ordered, append-only sequence of SQL operations (`ops/`) rather than static YAML or JSON state. Table definitions, languages and canonical qualities come from the pinned `schema` PCD, and this repository replays its operations on top before Profilarr syncs to Radarr and Sonarr.

```mermaid
flowchart LR
    S["Dictionarry-Hub/schema (DDL, languages, qualities)"] --> P["Profilarr v2 (OSQL replay)"]
    R["rknightion/profilarr (pcd.json + ops/*.sql)"] --> P
    P --> Radarr["Radarr (Films + 4K)"]
    P --> Sonarr["Sonarr (TV + 4K)"]
```

## What is inside

### Quality profiles

| Profile | Target | Focus |
| --- | --- | --- |
| `1080p Films` | Radarr | Codec-neutral 1080p films ranked by source and tiered release groups (TRaSH HD Bluray/WEB tiers alongside x265 tiers), tuned for direct play with a high upgrade ceiling. |
| `4K x265 DV HDR` | Radarr, Sonarr | 4K HEVC/x265 releases preferring HDR10-compatible Dolby Vision, HDR10+, HDR10 and DD+ Atmos, with a high upgrade ceiling. |
| `1080p x265 TV` | Sonarr | 1080p x265 series with tiered release groups, a lower upgrade ceiling so watched episodes are not churned, and controlled fallbacks for older or rare releases. |

### Scoring, blocks and media management

- **Tiered custom formats and regexes** - release group ladders, codec and HDR scoring, and direct-play audio preferences (preferring DD+ Atmos and DDP 5.1; penalising DTS and lossless tracks; blocking Dolby Vision Profile 5 without HDR10 fallback on films).
- **Hard blocks (`-10000`)** - rejects TRaSH low-quality release groups and titles, Opus/Vorbis audio, 3D releases, foreign/multi-audio/dual-audio tags, line/mic dubs and banned groups, with per-arr (`radarr`, `sonarr`, `all`) score overrides where behaviour differs.
- **Delay profiles** - `Default` and `TV` delay profiles with custom-format score bypass thresholds so high-tier releases grab immediately while weaker releases wait.
- **Media management** - aligned naming schemes and bitrate/size quality definitions for both Radarr and Sonarr.

## Repository layout

```text
pcd.json    # Manifest: identity, arr_types, schema dependency, min Profilarr version
ops/        # Ordered, append-only SQL operations ("OSQL") that build the database
tweaks/     # Optional variant operations
```

## Maintaining the database

Author changes inside the **Profilarr v2 app**, export each change as a new numbered `ops/N.*.sql` file, and commit it. Do not rewrite existing ops or recreate the retired v1 YAML layout (preserved at tag `v1-final`). To push in-app edits back to GitHub, attach a GitHub PAT to the linked database in Profilarr.

## Validate locally

CI checks that [`pcd.json`](pcd.json) is valid UTF-8 JSON. To also replay the operations against the
schema version in that manifest, run this from the repository root with Bash, Git, jq, GNU sort and SQLite:

```bash
(
  set -euo pipefail
  schema_url=https://github.com/Dictionarry-Hub/schema
  schema_version=$(jq -er --arg url "$schema_url" '.dependencies[$url]' pcd.json)
  scratch_dir=$(mktemp -d)
  trap 'rm -rf "$scratch_dir"' EXIT
  git clone --quiet --depth 1 --branch "$schema_version" "$schema_url" "$scratch_dir/schema"

  for ops_dir in "$scratch_dir/schema/ops" ops; do
    find "$ops_dir" -maxdepth 1 -name '*.sql' -print0 | sort -zV |
      while IFS= read -r -d '' op; do
        sqlite3 -bail "$scratch_dir/check.db" < "$op"
      done
  done

  violations=$(sqlite3 -bail "$scratch_dir/check.db" 'PRAGMA foreign_key_check;')
  if [ -n "$violations" ]; then
    printf '%s\n' "$violations" >&2
    exit 1
  fi
)
```

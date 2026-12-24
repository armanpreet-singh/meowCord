# P0.97: bitflags 1.3.2 archive and source evidence

**Status:** Engineering evidence capture complete and independently inspected. The P1 package-review row remains OPEN; this task does not select or interpret a license.

Exact Windows workflow run [51547005454](https://github.com/armanpreet-singh/meowCord/actions/runs/51547005454) passed all steps and uploaded artifact [17752125925](https://github.com/armanpreet-singh/meowCord/actions/runs/51547005454/artifacts/17752125925). The 113,497-byte artifact was downloaded and passed ZIP integrity testing; its independently calculated SHA-256 is `47bc703f51b789d8ef95abccf5f9d21d79c0e5506ba80a94cb0e4555f75c222c`.

## Selection and package identity

The post-merge mainline Dependency License Inventory artifact 17751267237 contains 839 package-review rows. The slint-tokio row for bitflags 1.3.2 is:

| Field | Value |
|---|---|
| Project | slint-tokio |
| Package | bitflags |
| Version | 1.3.2 |
| Review priority/category/state | P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN |
| Raw Cargo expression | MIT/Apache-2.0 |
| Candidate package-local files | LICENSE-APACHE, LICENSE-MIT |
| Candidate evidence count | 2 |
| Cargo.lock SHA-256 | bef38d45163c2f1dde094a7dfd33ccf595c92905c8f8f4fdc18d06fb1037718a |
| Native build signal | False |

The lockfile contains exactly one crates.io record for this package in the Slint/Tokio PoC. No LiveKit lockfile entry is claimed.

## Validation results

- The published `bitflags-1.3.2.crate` is 23,021 bytes. Its SHA-256 `bef38d45163c2f1dde094a7dfd33ccf595c92905c8f8f4fdc18d06fb1037718a` matches the single Slint/Tokio Cargo.lock checksum exactly.
- The archive contains 38 regular-file members. The archive exporter rejects unsafe paths, duplicate paths, non-regular entries, checksum drift, altered raw license metadata, a missing candidate license file, or a mismatched Cargo VCS commit.
- The published `.cargo_vcs_info.json` identifies commit `ed185cfb1c447c1b4bd6ac021c9ec3bb02c9e2f2` at repository root. This matches the upstream 1.3.2 release tag commit.
- All 36 original published files match the pinned upstream Git tree by byte size, SHA-256, and Git blob SHA-1. The two generated Cargo package metadata files are classified separately. All 38 crosswalk rows are accounted for.
- Both package-local license files match pinned source: `LICENSE-APACHE` SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`; `LICENSE-MIT` SHA-256 `6485b8ed310d3f0340bf1ad1f47645069ce4069dcc6bb46c7d5c6faf41de1fdb`.
- The Windows fixture suite passed positive archive capture and negative cases for checksum mismatch, SPDX rewriting, missing MIT text, and VCS commit drift.

The evidence archive and crosswalk prove package/source provenance only. They do not resolve the license grant, establish compatibility, or approve redistribution.

## Candidate upstream identity

The published manifest repository field is https://github.com/bitflags/bitflags. The upstream tag 1.3.2 resolves to commit:

ed185cfb1c447c1b4bd6ac021c9ec3bb02c9e2f2

The release commit prepares the 1.3.2 release. Its root manifest records package bitflags 1.3.2, repository https://github.com/bitflags/bitflags, and raw license expression MIT/Apache-2.0. The package README does not provide a clear explicit either-at-option grant in the reviewed release text. This commit is a candidate source identity until the published crate's .cargo_vcs_info.json and complete source crosswalk corroborate it.

## Evidence implementation

The dedicated Windows workflow P0.97 bitflags 1.3.2 archive and source evidence:

1. Fetches the exact locked crates.io archive.
2. Verifies the archive SHA-256 against the Slint/Tokio Cargo.lock checksum.
3. Validates package identity, repository, raw license expression and Cargo VCS metadata.
4. Captures package-local LICENSE-APACHE and LICENSE-MIT.
5. Crosswalks each non-generated published archive member against the immutable upstream Git tree by byte size, SHA-256 and Git blob SHA-1.
6. Tests checksum drift, raw license metadata drift, missing candidate license text and Cargo VCS commit drift with fixtures.

No Cargo manifest, lockfile, dependency declaration, license text, package-review queue state or project licensing decision is changed.

## License and review boundary

Preserve MIT/Apache-2.0 exactly as UNRESOLVED_LEGACY_SLASH. Two license files alone do not establish whether the grant is alternative or cumulative. Even a complete archive/source match is evidence provenance only, not legal clearance, license selection, compatibility approval or redistribution permission. The queue row remains P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN.

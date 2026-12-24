# P0.97: bitflags 1.3.2 archive and source evidence

**Status:** Selected from the refreshed mainline package-review queue. Engineering evidence capture is in progress. The P1 package-review row remains OPEN; this task does not select or interpret a license.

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

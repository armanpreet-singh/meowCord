# P0.92: version_check 0.9.5 archive and source evidence

**Status:** Exact archive/source evidence captured and independently verified by the dedicated Windows workflow [50491258719](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719), which passed all 10 steps. Exact PR-head validation and broader Inventory/LiveKit checks remain pending. Both P1 package-review rows remain OPEN; human license review remains open.

## Scope and package-review records

P0.92 covers `version_check 0.9.5` in both the `livekit-windows` and `slint-tokio` PoCs. The regenerated mainline dependency inventory contains two P1 rows classified `LEGACY_SEPARATOR_SOURCE_TEXT / OPEN`, one per project.

Both `poc/livekit-windows/Cargo.lock` and `poc/slint-tokio-windows/Cargo.lock` pin the same crates.io archive checksum:

`0b928f33d975fc6ad9f86c8f283853ad26bdd5b10b7f1542aa2fa15e2289105a`

The original Cargo manifest license value is `MIT/Apache-2.0`. Preserve it verbatim as `UNRESOLVED_LEGACY_SLASH`; keep both package-review rows OPEN. Each project has two package-local license candidates in the generated inventory:

| Candidate | SHA-256 |
|---|---|
| `LICENSE-APACHE` | `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` |
| `LICENSE-MIT` | `b7e650f3fce5c53249d1cdc608b54df156a97edd636cf9d23498d0cfe7aec63e` |

No native build signal is recorded for this package in the current queue.

## Candidate upstream identity

The published package metadata and upstream repository identify `https://github.com/SergioBenitez/version_check`. GitHub's `refs/tags/v0.9.5` reference points directly to commit `d77ef9f27cc336719b2d839d09ee6635dd22f758`. GitHub reports that commit as **unsigned**; this is not a verified signed-tag claim.

The candidate root manifest at that commit identifies package `version_check 0.9.5`, the same repository URL and raw `MIT/Apache-2.0` value. The root includes `LICENSE-APACHE`, `LICENSE-MIT` and a README whose license section states that either Apache-2.0 or MIT is available at the recipient's option. This is candidate source context only until the published crate's own `.cargo_vcs_info.json` is confirmed to pin this exact commit and every original published member is crosswalked.

## Engineering implementation

The P0.92 branch is `audit/p0-92-version-check-0-9-5-archive-source-evidence`, initially based on main commit `93266476202f6c712fab5e3a8f98c02b22c1a4b0`.

The implementation adds:
- `scripts/windows/Export-VersionCheck095ArchiveEvidence.ps1`
- `scripts/windows/Export-VersionCheck095SourceEvidence.ps1`
- `scripts/windows/Invoke-VersionCheck095Evidence.ps1`
- `scripts/windows/Test-VersionCheck095ArchiveEvidence.ps1`
- `scripts/windows/Test-VersionCheck095EvidenceScripts.ps1`
- `.github/workflows/p0-92-version-check-evidence.yml`

The archive exporter checks the exact published archive independently against both Cargo.lock records, validates archive member paths/types/duplicates and package metadata, and preserves both candidate license texts. The source exporter requires the archive's Cargo VCS metadata to match the exact candidate upstream commit at repository root, then crosswalks every original published source member by byte size, SHA-256 and Git blob SHA-1. Fixtures cover a positive dual-lock archive, each individual lock mismatch, raw license drift, missing `LICENSE-APACHE`, missing `LICENSE-MIT`, and both archive reporting and source-exporter rejection for absent VCS metadata.

No Cargo manifest, Cargo.lock, dependency declaration, package-review queue status, runtime source or license metadata is changed.

## Validation results

The dedicated Windows workflow [50491258719](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719) passed all 10 steps. It fetched both locked registry graphs, parsed the PowerShell scripts, executed positive and negative fixtures, and captured the exact package archive and pinned source evidence.

The published `version_check-0.9.5.crate` is 15,554 bytes with SHA-256 `0b928f33d975fc6ad9f86c8f283853ad26bdd5b10b7f1542aa2fa15e2289105a`, matching both Cargo.lock records. The crate contains 13 regular-file entries. No link or special archive member was accepted. Both independent Cargo.lock rows record the same matching archive checksum.

Cargo VCS metadata is present and pins commit `d77ef9f27cc336719b2d839d09ee6635dd22f758`, with an empty `path_in_vcs` identifying the repository-root package. The `v0.9.5` ref resolves directly to a commit (lightweight tag); GitHub reports the commit signature as unsigned. The evidence record preserves this status as `UNSIGNED`. Source identity is corroborated by the package's own VCS metadata and complete published-file crosswalk, not by a signature.

The 13-row crosswalk contains 11 original published members and two generated Cargo metadata entries. All 11 original members match the pinned source by byte size, SHA-256 and Git blob SHA-1. Both `LICENSE-APACHE` and `LICENSE-MIT` match the regenerated queue hashes. All 19 source-evidence manifest entries exist and match their recorded sizes and SHA-256 values.

The push artifact [17310568518](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719/artifacts/17310568518), 77,068 bytes, SHA-256 `fd92be73180f459328fc74f4fa6eea58dff927c761c2f593a8fcd4510c9e08a7`, was downloaded, matched GitHub's artifact digest and passed ZIP integrity. Its extracted contents were independently checked for crate checksum, archive member types, both Cargo.lock rows, VCS commit/path/tag status, all crosswalk hashes, both license hashes and all 19 manifest entries.

## License and review boundary

Preserve `MIT/Apache-2.0` exactly as `UNRESOLVED_LEGACY_SLASH`. The README's either-at-option wording is source evidence for human review only. It is not license selection, legal clearance, SPDX normalization or redistribution approval. Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT package-review rows remain OPEN.

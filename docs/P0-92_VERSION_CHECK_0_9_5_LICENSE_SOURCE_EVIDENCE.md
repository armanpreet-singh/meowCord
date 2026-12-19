# P0.92: version_check 0.9.5 archive and source evidence

**Status:** Evidence tooling prepared on the P0.92 branch. Exact registry archive capture, published Cargo VCS metadata, complete source crosswalk and dedicated Windows validation are pending. Human license review remains open.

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

The archive exporter checks the exact published archive independently against both Cargo.lock records, validates archive member paths/types/duplicates and package metadata, and preserves both candidate license texts. The source exporter requires the archive's Cargo VCS metadata to match the exact candidate upstream commit at repository root, then crosswalks every original published source member by byte size, SHA-256 and Git blob SHA-1. Fixtures cover a positive dual-lock archive, each individual lock mismatch, raw license drift, missing `LICENSE-APACHE`, and VCS metadata absence.

No Cargo manifest, Cargo.lock, dependency declaration, package-review queue status, runtime source or license metadata is changed.

## Validation results

Pending the dedicated Windows workflow. No archive size, package VCS commit, member count or source crosswalk result is asserted until the exact published registry archive has been fetched by Cargo from the locked Windows PoC and independently inspected.

## License and review boundary

Preserve `MIT/Apache-2.0` exactly as `UNRESOLVED_LEGACY_SLASH`. The README's either-at-option wording is source evidence for human review only. It is not license selection, legal clearance, SPDX normalization or redistribution approval. Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT package-review rows remain OPEN.

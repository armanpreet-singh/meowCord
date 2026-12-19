# P0.90: same-file 1.0.6 archive and source evidence

**Status:** In progress. Archive/source exporters, dual-lock verification, fixtures and the dedicated Windows workflow are present on the P0.90 branch. Exact-head validation has not yet completed.

## Scope and queue records

P0.90 covers same-file 1.0.6 in both livekit-windows and slint-tokio. The generated dependency review inventory contains two P1 rows classified LEGACY_SEPARATOR_SOURCE_TEXT / OPEN, one per PoC.

Both poc/livekit-windows/Cargo.lock and poc/slint-tokio-windows/Cargo.lock pin the same crates.io archive checksum:

93fc1dc3aaa9bfed95e02e6eadabb4baf7e3078b0bd1b4d7b6b0b68378900502

The original Cargo manifest value is Unlicense/MIT. Preserve it verbatim and keep both package-review rows OPEN. Evidence that upstream describes an either-at-recipient-option grant is a review lead, not a license decision, SPDX normalization, redistribution approval or legal clearance.

The dependency inventory reports three package-local candidates for each project: COPYING, LICENSE-MIT and UNLICENSE. It reports no native build signal for this package.

## Pinned upstream evidence

The published package manifest identifies https://github.com/BurntSushi/same-file.

The annotated upstream tag 1.0.6 resolves to commit:

5799cd323b8eefd17a089c950dac113f66c89c9e

The annotated tag object is 2bcb146601f1aa991eeb5146f093237363e7ca0b. GitHub reports the tag signature as verified. The commit changes the package manifest version from 1.0.5 to 1.0.6.

The exact tag's Cargo.toml preserves Unlicense/MIT. Its README says the project is dual-licensed under MIT or the Unlicense; COPYING states that the code may be used under either license. The package-level LICENSE-MIT and UNLICENSE files are separate evidence candidates. All three files must be retained and matched to the immutable source tree.

## Engineering acceptance criteria

1. Download the one exact same-file-1.0.6.crate archive through locked Cargo resolution.
2. Independently locate and verify the package name, version, registry source and checksum in both PoC lockfiles. Both must match the same archive checksum.
3. Validate archive member paths and types, reject duplicate or unsafe paths and reject links/reparse points.
4. Preserve the original published manifests, raw license string, Cargo VCS metadata and all three package-local candidate texts.
5. Require .cargo_vcs_info.json to identify BurntSushi/same-file@5799cd323b8eefd17a089c950dac113f66c89c9e at repository root.
6. Crosswalk every non-generated published member to that immutable Git tree by byte size, SHA-256 and Git blob SHA-1. Classify generated Cargo package metadata separately.
7. Capture pinned repository/package context and a compact SHA-256 manifest for the evidence outputs.
8. Test positive archive capture plus negative cases for primary and secondary lock checksum drift, raw-license drift, missing UNLICENSE, and absent VCS metadata handling.

## Current implementation

The existing P0.90 branch is audit/p0-90-same-file-1-0-6-archive-source-evidence.

The implementation reuses scripts/windows/PinnedGitSourceEvidence.psm1 and adds:

- scripts/windows/Export-SameFile106ArchiveEvidence.ps1
- scripts/windows/Export-SameFile106SourceEvidence.ps1
- scripts/windows/Invoke-SameFile106Evidence.ps1
- scripts/windows/Test-SameFile106ArchiveEvidence.ps1
- scripts/windows/Test-SameFile106EvidenceScripts.ps1
- .github/workflows/p0-90-same-file-evidence.yml

The archive exporter emits one shared archive record and a separate two-row lockfile verification CSV. No Cargo.lock, dependency declaration, source code, package-review queue status or license expression is changed.

## Validation status

The dedicated Windows workflow is responsible for PowerShell parser checks, positive/negative archive fixtures, exact Cargo archive capture, VCS/source crosswalk and artifact upload. Results must be recorded only after the exact-head run completes. No local PowerShell runtime is available in the current development environment, so Windows CI is the execution environment for these scripts.

## Next action

Complete the exact-head P0.90 Windows workflow, inspect its logs and artifact, correct any failures, then reconcile the evidence note, roadmap, changelog and development handoff before opening the P0.90 PR. Preserve both review rows as OPEN.

# P0.98 filetime 0.2.30 archive, source and build-script evidence

**Status:** Merged; engineering evidence complete; human license review remains OPEN.
**Project:** meowCord
**Scope:** slint-tokio Windows PoC dependency filetime 0.2.30
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN
**Original Cargo expression:** MIT/Apache-2.0

## Selection basis

The target was selected from the post-merge Dependency License Inventory run [51544788270](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270), artifact [17751267237](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270/artifacts/17751267237). The ZIP contains 839 package-review records, all OPEN: 45 P1, 88 P2 and 706 P3.

The slint-tokio / filetime 0.2.30 queue record is P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. The queue lists two package-local license candidates:

- LICENSE-APACHE SHA-256: a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2
- LICENSE-MIT SHA-256: 378f5840b258e2779c39418f3f2d7b2ba96f1c7917dd6be0713f88305dbda397

The mainline Slint/Tokio Cargo.lock is unchanged from the inventory checkpoint (blob 516bcf2eace9e3a4c008f18154aa97d11b03534b). It contains one crates.io entry for version 0.2.30 with checksum:

e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7

## Candidate upstream source identity

The upstream repository is alexcrichton/filetime. Tag 0.2.30 resolves to commit:

13bf4e976d2488444a9c0245fe05bf177126cb28

GitHub reports that commit as unsigned. The tagged manifest declares version 0.2.30, the repository URL, and the original MIT/Apache-2.0 value. Its README states that the project is licensed under either Apache 2.0 or MIT at the user's option. This wording is source evidence only. It does not itself authorize a queue disposition or establish legal clearance.

The tagged build.rs reads RUSTC, invokes rustc --version, and emits cargo:rustc-cfg=rust_199 when the detected compiler minor version is at least 99. The current inventory identifies a custom-build signal for this package in the Windows x64 MSVC footprint; its Cargo-links and native-crate-type fields are empty. A custom-build marker is not proof of a native binary payload.

## Evidence procedure

The dedicated Windows workflow:

1. Fetches the Slint/Tokio lockfile dependency archives with cargo fetch --locked.
2. Verifies exactly one locked filetime 0.2.30 crates.io record and checks the archive SHA-256 against its Cargo.lock checksum.
3. Checks archive path safety, duplicate entries, regular-file/directory member types, and reparse points before and after extraction.
4. Validates package identity, repository URL, original raw license expression and Cargo VCS metadata.
5. Retains both package-local license candidates and the published build.rs file as explicit evidence.
6. Crosswalks every non-generated published archive member to the pinned immutable Git tree by byte size, SHA-256 and Git blob SHA-1.
7. Separately classifies Cargo-generated metadata and maps Cargo.toml.orig to the upstream root Cargo.toml.
8. Runs positive and negative PowerShell fixtures for checksum, raw license metadata, missing notice, VCS commit and native-link directive drift.

## Evidence results

**Branch-push evidence workflow:** passed run [51550793832](https://github.com/armanpreet-singh/meowCord/actions/runs/51550793832). All archive and source evidence steps, positive/negative fixtures and artifact upload completed successfully.

**Inspected artifact:** [17752444550](https://github.com/armanpreet-singh/meowCord/actions/runs/51550793832/artifacts/17752444550), 78,816 bytes, GitHub SHA-256 `33d7613fac29c886fa8ade79ef60739e5b9389ea8c276df4407658a9e3b2febd`. The downloaded ZIP independently matched that SHA-256 and passed ZIP integrity testing.

- Published archive: 17,688 bytes; SHA-256 `e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7`, exactly equal to the single Slint/Tokio Cargo.lock checksum.
- Archive members: 20 total. Seventeen original published files matched the pinned Git tree; three generated Cargo metadata files were classified separately.
- Source identity: Cargo VCS metadata and the upstream release tag both identify `alexcrichton/filetime@13bf4e976d2488444a9c0245fe05bf177126cb28`; package path is the repository root.
- License candidates: both LICENSE-APACHE and LICENSE-MIT were present in the published archive and their content matched the pinned source by byte size, SHA-256 and Git blob SHA-1.
- Build script: published and pinned `build.rs` SHA-256 is `05d8ed648915ea7705859e95bd692d0083b80163e3c89cd24e5f69b1a30955ff`. The file probes the Rust compiler version and conditionally emits `rust_199`. No cargo:rustc-link-lib, cargo:rustc-link-search, cc::Build or cmake::Config directive was observed in this source file.
- The generated report explicitly limits this finding to static inspection of filetime's own build.rs. It does not claim a full transitive native-link or final executable audit.

The exact-head P0.98 PR workflow [51552117626](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117626) passed on final head `218c2b6f741bc6e2a01f64aff813e20b6a793c0a`. LiveKit Windows MSVC [51552117878](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117878) and MergeGuard [51552117647](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117647) also passed on that head. PR [#136](https://github.com/armanpreet-singh/meowCord/pull/136) merged to `main` as `011b1fd6f6fc3631fac3ea4d1eccecb9a1ed4dc1` on 2026-12-24 15:51:25 UTC. Exact-head artifact [17754301124](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117626/artifacts/17754301124), 78,828 bytes, SHA-256 `3c2c1cba79d36fa1f4a8e426116cd1c5890f5f8718b4af8653acfee74d1b8e4b`, was independently downloaded, matched GitHub's artifact digest and passed ZIP integrity. It contains 52 ZIP entries; the embedded 20-row package crosswalk has 17 exact original-source matches and three generated Cargo metadata rows, with zero mismatches.

## Review boundary

Preserve MIT/Apache-2.0 exactly as UNRESOLVED_LEGACY_SLASH. Do not rewrite Cargo metadata or infer an SPDX OR or AND operator based only on file presence or README wording. The source statement is relevant evidence, not a legal conclusion. Keep the package-review row P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN until separately reviewed.

No Cargo manifest, lockfile, dependency declaration, project license decision or runtime source is changed by this task.

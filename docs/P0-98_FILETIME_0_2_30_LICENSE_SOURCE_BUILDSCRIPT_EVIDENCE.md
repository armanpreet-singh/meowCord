# P0.98 filetime 0.2.30 archive, source and build-script evidence

**Status:** Selected for evidence capture; exact-head CI and artifact verification pending.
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

Pending the exact-head Windows workflow. Populate this section only after:

- the archive checksum equals the exact Cargo.lock checksum;
- all published files match the pinned source tree, with generated metadata classified separately;
- both package-local license files match upstream;
- the build-script source is identical to the pinned version and its behavior report is generated;
- fixture and dedicated workflow checks pass; and
- the uploaded artifact is inspected and its checksum independently verified.

## Review boundary

Preserve MIT/Apache-2.0 exactly as UNRESOLVED_LEGACY_SLASH. Do not rewrite Cargo metadata or infer an SPDX OR or AND operator based only on file presence or README wording. The source statement is relevant evidence, not a legal conclusion. Keep the package-review row P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN until separately reviewed.

No Cargo manifest, lockfile, dependency declaration, project license decision or runtime source is changed by this task.

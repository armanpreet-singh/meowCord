# P0.75 libseat 0.2.4 and libseat-sys 0.2.0 archive/source evidence

**Status:** Archive/source evidence capture completed on the original implementation branch `audit/p0-75-libseat-pair-evidence-mainline`. Exact-head Windows Dependency License Inventory [48951693360](https://github.com/armanpreet-singh/meowCord/actions/runs/48951693360) passed 277/277 on head `40dba0d24820e43072c28648b68413a02b246eb6`. The review branch `audit/p0-75-libseat-pair-evidence-mainline-rebased` repeats exact-head CI after incorporating current main `0140b3e77d63ac04452688be34a5eee417633768`.

## 1. Exact package identities

| Field | `libseat` | `libseat-sys` |
|---|---|---|
| Project | `slint-tokio` | `slint-tokio` |
| Version | `0.2.4` | `0.2.0` |
| Cargo.lock SHA-256 | `6656c69b6e0366ffb83faa232f3e4fda5fc91161722d140f2c95ce2e90b1ef31` | `e8a484fa48be5f62a8d3ffed767779d0ab808cfead91de98ef4362d469097dfb` |
| Published archive size | 6,675 bytes | 5,364 bytes |
| Published archive SHA-256 | matches Cargo.lock | matches Cargo.lock |
| Cargo SPDX declaration | `MIT` | `MIT` |
| Native build/link signal | YES | YES |
| Published repository | `https://github.com/PolyMeilex/libseat-rs` | `https://github.com/PolyMeilex/libseat-rs` |
| Published Cargo VCS commit | `00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c` | `cfc67eeb449b5a034a192a2fa8d23ca44d59832d` |
| Published `path_in_vcs` | empty | `libseat-sys` |
| Upstream package path | repository root | `libseat-sys/` |

Each package has one unique Slint lockfile row and no corresponding LiveKit lockfile row. The two published VCS records confirm distinct package-specific commits and paths, despite sharing a Git repository.

## 2. Published archive and source crosswalk

Each exact .crate SHA-256 matches its corresponding Cargo.lock checksum. Both archives were extracted only after safe path and archive entry-type checks. Published normalized Cargo manifests were checked for package name, version, repository, MIT expression and absence of a `license-file` declaration.

The published archives contain 21 package files in total. Fifteen payload/source rows were reconciled to immutable source with matching byte size, SHA-256 and Git blob SHA-1. The two `Cargo.toml.orig` files match the pinned package manifests. The two normalized `Cargo.toml` files were verified by package identity/metadata rather than treated as byte-identical upstream files. Each archive's `.cargo_vcs_info.json` is preserved as provenance metadata. Each archive also contains a `Cargo.lock` file absent from the pinned upstream Git tree; these two generated lockfiles are recorded as archive context, not misclassified as source-tree payload.

The source evidence contains 15 `ArchiveMatchesPinnedSource=True` crosswalk rows, 20 source evidence rows, two package-generated lockfile context records, 27 archive manifest entries and 22 source manifest entries.

## 3. Immutable upstream build and package boundaries

The root `libseat` manifest directly declares version 0.2.4, MIT and the upstream repository. Its published `build.rs` is feature-gated: without `custom_logger`, it is empty; with the default `custom_logger` feature, it probes system `libseat` via pkg-config and compiles `log_handler/log_handler.c` with `cc`.

The nested `libseat-sys` manifest directly declares version 0.2.0, MIT and the same repository. Its `build.rs` probes system `libseat` through pkg-config by default. The optional `use_bindgen` feature invokes bindgen against `src/wrapper.h`; the `docs_rs` path skips native probing/generation.

These are native build/link signals, not a claim that a system `libseat` library is bundled in the Rust crate archive.

## 4. License and notice evidence boundary

Neither published archive contains a common LICENSE/LICENCE/COPYING/COPYRIGHT/NOTICE/PATENTS/UNLICENSE/AUTHORS filename candidate. The archive candidate count is zero for both packages.

The source exporter made 28 immutable Git path probes across the two selected commits, covering repository root and `libseat-sys/` for common LICENSE, COPYING, NOTICE and AUTHORS names. All 28 returned absent at the selected commits. This is limited to the exact probed paths and filenames. It does not rule out license text elsewhere, other contractual terms, or additional native library obligations.

The SPDX expression remains `MIT` for each package, as declared by the published manifest and Cargo lock context. Do not infer that MIT license text is included in the published archive. Both P0.17 rows remain unresolved evidence records pending human license-scope review.

## 5. Exact-head CI and artifact

- Exact-head Dependency License Inventory: [run 48951693360](https://github.com/armanpreet-singh/meowCord/actions/runs/48951693360), **277/277 steps passed** on `40dba0d24820e43072c28648b68413a02b246eb6`.
- P0.75 archive/source gate passed, followed by SPDX expression validation, source-license checks, native-build footprint validation, package-review queue generation and queue tests.
- Artifact [16606509330](https://github.com/armanpreet-singh/meowCord/actions/runs/48951693360/artifacts/16606509330), 13,328,190 bytes, SHA-256 `71b4b618686122de160241bae148cb097678591e156971fd02fcf3439244a0b9`, was downloaded. Its ZIP digest matches GitHub artifact metadata. The artifact contains 2,328 entries.
- The generated package-review queue contains 839 rows, all `OPEN`. The selected `libseat` and `libseat-sys` P0.17 rows remain P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN, each with zero candidate license/notice files.

## 6. Implementation scope

Five Windows PowerShell scripts add archive extraction/validation, package identity checks, separate Cargo VCS verification, pinned Git source crosswalk, source license-path probes, regression fixtures and orchestration. The Dependency License Inventory workflow includes syntax parsing and exact archive/source/SPDX/source-license/native-build/queue stages.

No Cargo manifest, Cargo.lock, dependency version, dependency selection, runtime behavior or distribution configuration changed.

## 7. Disposition and next action

Both P0.17 rows remain `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`. All 839 generated package-review rows remain OPEN. No legal clearance or redistribution approval is implied.

The rebased review branch repeats the exact-head workflow against current main before the draft PR is opened. The next untouched P0.17 candidate is `slint-tokio / rspolib 0.1.2`, Cargo.lock SHA-256 `4fda9a7796aff63a7b1b39ccc93fffaaf65e20042984b4843041a49ca4677535`. P0.56 `profiling 1.0.18` already has a separate completed but unmerged evidence branch and must not be duplicated.

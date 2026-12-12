# P0.76 rspolib 0.1.2 archive and source evidence

**Status:** In progress on `audit/p0-76-rspolib-0-1-2-evidence-mainline`, based on main `a6a32f1a7f6cd5d2016489fb5f28e68ca6116509`. The Windows inventory gate now captures the exact published .crate archive and reads the package source commit and workspace path from its embedded Cargo VCS metadata.

## 1. Selected package identity

| Field | Value |
|---|---|
| Project | `slint-tokio` |
| Package | `rspolib` |
| Version | `0.1.2` |
| Cargo.lock SHA-256 | `4fda9a7796aff63a7b1b39ccc93fffaaf65e20042984b4843041a49ca4677535` |
| Cargo SPDX expression | `MIT` |
| Inventory build signal | `custom-build` |
| Published repository lead | `https://github.com/mondeja/rspolib` |
| Workspace manifest lead | `rust/Cargo.toml` |
| Manifest README input | `../README.md` |

The selected package has one Slint Cargo.lock row and no corresponding LiveKit lock row. P0.56 `profiling 1.0.18` already has an existing evidence branch and is deliberately not repeated.

## 2. Upstream source lead and build boundary

The public `mondeja/rspolib` repository has a `v0.1.2` tag. The Rust package manifest under `rust/Cargo.toml` declares package/version `rspolib 0.1.2`, MIT and the repository URL. The manifest identifies the README as `../README.md`. The repository root has an MIT `LICENSE` file.

The inspected `rust/build.rs` generates `poparser-transitions.rs` under `OUT_DIR` and emits `cargo:rerun-if-changed=build.rs`. It does not use pkg-config, `cc::Build`, bindgen or Cargo native-link directives at the inspected release tag. P0.76 records the Cargo inventory's `custom-build` signal separately from actual native linking.

The release tag/default branch is only a source lead. The exact VCS commit and `path_in_vcs` are not hardcoded. CI reads both from the published crate's `.cargo_vcs_info.json`, validates that the package path is a safe relative path, and uses that exact commit/path for source retrieval.

## 3. Evidence capture design

The P0.76 Windows gate performs:
- unique Slint Cargo.lock identity and archive SHA-256 verification;
- safe archive path and entry-type validation;
- published Cargo.toml package/version/repository/MIT metadata checks;
- exact `.cargo_vcs_info.json` commit and `path_in_vcs` capture;
- package-local LICENSE/NOTICE candidate inventory and full package-file hashes;
- published build-script classification, with pure-Rust code generation distinguished from native linking;
- archive-to-source byte crosswalk for every published source file, using SHA-256, size and Git blob SHA-1;
- root and package-subtree license/notice path probes against the archive-derived immutable source commit;
- per-file SHA-256 manifests for the exported archive and source evidence.

The scripts do not modify Cargo manifests, Cargo.lock, dependencies, runtime code or distribution settings.

## 4. Validation status

- Baseline main: `a6a32f1a7f6cd5d2016489fb5f28e68ca6116509`.
- Implementation branch: `audit/p0-76-rspolib-0-1-2-evidence-mainline`.
- Cargo.lock/archive checksum: pending Windows CI.
- Archive Cargo VCS commit/path: pending Windows CI.
- Archive/source Git blob and SHA-256 crosswalk: pending Windows CI.
- Package/source license/notice candidate counts: pending Windows CI.
- Build script/native-link classification: pending Windows CI.
- Final workflow artifact digest and manifest validation: pending.

## 5. Disposition

The P0.17 `rspolib 0.1.2` row remains `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`. The declared MIT expression and upstream root LICENSE are evidence leads, not proof that the published crate archive contains all required license/notice text. Do not close the review row or infer legal clearance or redistribution approval.

## 6. Next action

Complete the exact-head Windows workflow. Inspect the published archive's actual VCS commit/path and file list, verify all source crosswalk rows against the pinned Git tree, and record the exact artifact digest. Keep the P0.17 row OPEN pending human review.

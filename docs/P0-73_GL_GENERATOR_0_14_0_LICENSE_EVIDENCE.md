# P0.73 gl_generator 0.14.0 archive and upstream source evidence

**Status:** Implementation is staged on `audit/p0-73-gl-generator-0-14-0-evidence-mainline-rebased` from merged P0.72 mainline commit `71fd1b230b955e25c5932ca331e6583c648b569f`. Exact-head Windows Dependency License Inventory and regression fixtures are pending GitHub Actions execution. No test result is claimed in this document until the workflow reports it.

## Selected dependency identity

P0.73 captures the single P0.17 standard-SPDX row `slint-tokio / gl_generator 0.14.0`.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Lockfile | `poc/slint-tokio-windows/Cargo.lock` |
| Package | `gl_generator` |
| Version | `0.14.0` |
| Cargo.lock SHA-256 | `1a95dfc23a2b4a9a2f5ab41d194f8bfda3cabec42af4e39f08c339eb2a0c124d` |
| Cargo SPDX declaration | `Apache-2.0` |
| P0.17 native-build signal | `NO_P0_17_SIGNAL_RECORDED` |

The package/version row occurs once in the Slint lockfile and is absent from the LiveKit lockfile. Its direct locked dependencies are `khronos_api`, `log`, and `xml-rs`. No dependency or lockfile is changed by this evidence task.

## Pinned upstream release

- Canonical repository used for immutable retrieval: `rust-windowing/gl-rs`.
- Release tag: `gl-v0.14.0`.
- Tag commit: `ea503e8d5fb6d73c6030e6191ce738cd3bf3433e`.
- Package path in the upstream workspace: `gl_generator`.
- The published `.cargo_vcs_info.json` identifies the same commit but does not record `path_in_vcs`. The archive evidence retains its exact bytes under the artifact-safe name `vcs-provenance/cargo-vcs-info.json`; the table records `path_in_vcs` as `NOT_RECORDED` without inferring the package subdirectory from it.
- The upstream package path `gl_generator/` is independently verified from the immutable Git tree, package manifest blob and workspace membership in the pinned root Cargo.toml.
- The package manifest retains the historical declared repository URL `https://github.com/brendanzab/gl-rs/`; this declaration is not silently rewritten to the current canonical owner.

Pinned Git blob identities:

| Source | Git blob SHA-1 |
|---|---|
| `gl_generator/Cargo.toml` | `e49ff88c9812101d5a7c048e0146ba7bb50ec62d` |
| Workspace `Cargo.toml` | `b4d7ce1d2ba739177ba1974e7de299edaaba0fca` |
| `gl_generator/README.md` | `36d3e707b6c9adc64560b1c8b5ecf513503ff6d3` |
| `gl_generator/lib.rs` | `ebeb07be2556dbc27040f1b64159b15c35d9bed3` |
| Repository-root `LICENSE` | `d645695673349e3947e8e5ae42332d0ac3164cd7` |

The immutable package manifest declares `Apache-2.0`, repository URL `https://github.com/brendanzab/gl-rs/`, and `README.md`. The library source header independently identifies Apache License 2.0. The repository-root `LICENSE` is also Apache License 2.0. It is recorded as upstream repository context only; it is not assumed to be inside the published `.crate` archive.

## Package boundaries and native-build distinction

The `gl_generator` crate is a workspace member under `gl_generator/`. The pinned package manifest has no `license-file`, `build`, or `links` setting. The pinned package directory has no `build.rs`. The P0.17 native-build signal therefore remains NO. The workspace root LICENSE is not automatically treated as a package-local license file.

The source exporter separately records the absence of common package-local license/notice paths and `gl_generator/build.rs`. Git lookup failures other than the helper's exact missing-blob result fail closed; network or API errors are not converted into absence evidence.

## Implementation

Four PowerShell files are added:

- `Export-GlGenerator014CrateArchiveEvidence.ps1`
- `Test-GlGenerator014CrateArchiveEvidence.ps1`
- `Export-GlGenerator014UpstreamSourceEvidence.ps1`
- `Test-GlGenerator014UpstreamSourceEvidence.ps1`

The Dependency License Inventory workflow adds six P0.73 gates for exact archive capture, archive fixtures and validation, pinned upstream source capture, source fixtures and source validation. The syntax validation step parses all four scripts. Archive capture checks both Cargo lockfiles, requires exactly one Slint package row, reconciles the archive SHA-256 with Cargo.lock, validates package metadata and embedded Cargo VCS commit, records the missing `path_in_vcs` metadata faithfully, and copies the VCS JSON as a non-hidden artifact file so reviewer downloads retain it. License/notice candidates are captured with path, size and SHA-256. The package's upstream workspace path is established separately by immutable Git source evidence, not assumed from Cargo archive VCS metadata. Upstream capture pins manifest, workspace, README, source header and root LICENSE blobs independently.

No Cargo manifest, Cargo.lock, runtime source, dependency version or dependency selection is changed.

## Validation status

- Pinned tag-to-commit identity and source blob IDs: verified from GitHub repository data.
- Exact crates.io archive capture: pending Windows workflow.
- Archive checksum, lockfile crosswalk and license/notice candidate scan: pending Windows workflow.
- Upstream source blob verification and absence probes: pending Windows workflow.
- PowerShell regression fixtures and exact-head Dependency License Inventory: pending Windows workflow.
- Physical Windows GUI/audio acceptance: outside this dependency-evidence task.

## Disposition

The selected P0.17 row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN` until exact archive and source evidence is captured and reviewed. All 839 generated package-review rows remain OPEN. Apache-2.0 metadata, a source header, and a workspace-root license file are evidence, not legal clearance or redistribution approval.

## Next action

Run the exact-head Dependency License Inventory workflow. Review the published archive candidate list and every source manifest hash. Correct any failed fixture or evidence mismatch before opening a pull request against `main`.

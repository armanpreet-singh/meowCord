# P0.76 rspolib 0.1.2 published archive and source evidence

**Status:** Evidence capture and exact-head CI completed on `audit/p0-76-rspolib-0-1-2-evidence-mainline`. Dependency License Inventory [48960178784](https://github.com/armanpreet-singh/meowCord/actions/runs/48960178784) passed 278/278 on commit `3978e8d8d05a13173a12d60725bdec5f1845fd33`. Artifact [16611306246](https://github.com/armanpreet-singh/meowCord/actions/runs/48960178784/artifacts/16611306246), SHA-256 `ca2aa32533efc235ab63524f3dea9d8ffe389ea9d2973bee0b778ae2a864387b`, was downloaded, ZIP-tested and matched to GitHub metadata.

## Selected P0.17 identity

- **Project:** `slint-tokio`
- **Package:** `rspolib 0.1.2`
- **Cargo.lock checksum / published archive SHA-256:** `4fda9a7796aff63a7b1b39ccc93fffaaf65e20042984b4843041a49ca4677535`
- **Published archive size:** 54,704 bytes
- **Normalized manifest SPDX expression:** `MIT`
- **Upstream repository:** `https://github.com/mondeja/rspolib`
- **Cargo VCS commit:** `8170d99ebad29d894712ccb3dc6d0be2198d3055`
- **Cargo VCS package path:** `rust`
- **Manifest README input:** `../README.md`

The selected identity occurs exactly once as a registry package in the Slint lockfile and zero times in the LiveKit lockfile.

## Published archive and source provenance

The exact crates.io archive checksum equals the Slint Cargo.lock checksum. Its embedded `.cargo_vcs_info.json` supplies commit `8170d99ebad29d894712ccb3dc6d0be2198d3055` and `path_in_vcs=rust`; the package path is not inferred from the tag or current default branch.

All 65 published package source files were fetched from the immutable `mondeja/rspolib` commit under `rust/`. Every record matched archive byte size, SHA-256 and Git blob SHA-1. The evidence package contains 68 archive entries, 65 archive-to-source crosswalk rows and 66 source evidence rows including one separate repository-license context record.

## License and notice boundary

- The published archive contains **zero** common package-local LICENSE/NOTICE filename candidates.
- Normalized Cargo.toml declares MIT; the published manifest has no separate `license-file` value.
- The immutable repository-root `LICENSE` exists at the exact commit and contains the MIT License text. It is outside the published package path `rust/` and is captured as `UPSTREAM_REPOSITORY_LICENSE_CONTEXT`, with status `NOT_IN_PUBLISHED_CRATE`. It is not counted as a license file in the crate archive.
- Eighteen selected source path probes were recorded: the repository-root `LICENSE` is PRESENT, while 17 other checked root/package-path alternatives are ABSENT.

The presence of an upstream repository license file does not establish that the published archive includes that license text or that all package/source notice obligations are satisfied. The P0.17 review row remains OPEN.

## Build-script boundary

The published `build.rs` SHA-256 is `62b2e4cad022f1d0be09eb67fff4dda579a41638eca50af8342bc87089588315`. It generates parser transition Rust source under `OUT_DIR` and emits `cargo:rerun-if-changed=build.rs`. The exporter classifies it as `PURE_RUST_CODE_GENERATION`. No pkg-config, cc, bindgen or rustc-link directive was found in the published script. Therefore:
- Cargo custom-build signal: YES.
- Native link signal: NO.
- Do not confuse a build script with native linking.

## Exact-head validation

- **Workflow:** [Dependency License Inventory run 48960178784](https://github.com/armanpreet-singh/meowCord/actions/runs/48960178784), 278/278 steps passed.
- **Head:** `3978e8d8d05a13173a12d60725bdec5f1845fd33`.
- **Artifact:** [16611306246](https://github.com/armanpreet-singh/meowCord/actions/runs/48960178784/artifacts/16611306246), 13,567,439 bytes, SHA-256 `ca2aa32533efc235ab63524f3dea9d8ffe389ea9d2973bee0b778ae2a864387b`.
- **Artifact inspection:** downloaded ZIP integrity passed; SHA-256 matches the GitHub Actions artifact digest. The archive contains the rspolib published crate, normalized/original manifests, Cargo VCS JSON, package tree, upstream source crosswalk, source license path probes and per-file SHA-256 manifests.
- **Generated package-review queue:** 839 rows total. The `rspolib 0.1.2` row remains `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`, SPDX validation `VALID`, `CandidateEvidenceCount=0`, and broad `HasNativeBuildSignal=True` because a custom build script exists. All 839 rows remain OPEN.

## Implementation scope

P0.76 adds a published archive exporter and fixture, an archive-pinned source exporter and fixture, an orchestrator, a selected-package Windows inventory step and this evidence report. It does not change Cargo manifests, Cargo.lock, dependency version/selection, runtime behavior or distribution configuration.

## Disposition

Keep the P0.17 `rspolib 0.1.2` row `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`. The package declares MIT but the published archive contains no package-local license/notice candidate. The upstream MIT LICENSE is repository context outside the published `rust/` package path. Human review must determine whether the published distribution has adequate license and notice coverage. Evidence collection is not legal clearance or redistribution approval.


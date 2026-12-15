# P0.82: Skia 0.157.0 Crate, Source and Conditional Native Payload Evidence

**Status:** In progress. Evidence scripts and workflow integration are committed on the P0.82 feature branch. The exact-head Windows evidence run and independent artifact inspection are pending.

**Branch:** `audit/p0-82-skia-0-157-0-crate-native-payload-evidence`

**Base:** PR #99 documentation merge `297ce2ed5667582046008abb2bb0173cf157aae1`.

## 1. Scope and exact Cargo identities

P0.82 covers the paired Slint / Windows PoC dependency records:

| Package | Version | Cargo.lock crate SHA-256 | Direct package license | Upstream package path |
|---|---:|---|---|---|
| `skia-bindings` | `0.157.0` | `3930c7f5e8d813364d74c3b17b227f3bb3a84504f93bb1f8c222d8fd5a7d9c6f` | MIT | `skia-bindings` |
| `skia-safe` | `0.157.0` | `dc1c946dbc1a10b6b1ace7e368ea71f96c81448bbf55effcad0a9a3a392358eb` | MIT | `skia-safe` |

Both manifests directly declare repository `https://github.com/rust-skia/rust-skia`. The exact crate archives must be located in the Cargo registry cache, checked against these lockfile checksums, safely inspected and inventoried before this task can be called archive-complete. CI runs `cargo fetch --locked` before export.

The published Cargo VCS metadata is expected to identify Rust-Skia commit:

- Repository: [rust-skia/rust-skia](https://github.com/rust-skia/rust-skia)
- Tag: [0.157.0](https://github.com/rust-skia/rust-skia/tree/0.157.0)
- Commit: `30669978c3f39a73e8a7ac74eead8d414eb1891d`
- Commit date: 2026-11-03
- Package paths: `skia-bindings` and `skia-safe`

The workflow will crosswalk all published package source members to this immutable commit using byte size, SHA-256 and Git blob SHA-1. Cargo-generated normalized manifest and VCS metadata are treated as generated package metadata, not as upstream source files.

## 2. Manifest and native build signals

The pinned `skia-bindings` manifest declares:

- `version = "0.157.0"`
- `license = "MIT"`
- `build = "build.rs"`
- `links = "skia"`
- package metadata `skia = "m157.2"`
- default features `binary-cache`, `embed-icudtl` and `pdf`

The `skia-safe` manifest also directly declares MIT and pins `skia-bindings = "=0.157.0"`. Its default features include `binary-cache`, `embed-icudtl`, `pdf` and `jpeg`.

The `skia-bindings/build.rs` source has distinct paths for docs.rs stub generation, a system Skia source/library configuration, source compilation, and binary-cache lookup. If a suitable binary-cache asset is not installed, it can fall back to building Skia from source. A crate build can obtain the Skia source tree from the codeload URL driven by the package metadata. These are possible build routes, not proof of which route a particular downstream build actually used.

The binary cache key is derived from the Rust-Skia source revision prefix, target triple, selected features and CRT mode. When the target CRT is static, the key includes a separate `static` component.

P0.82 captures the exact upstream key and mode implementation separately: `binary_cache/binaries.rs` constructs the hyphen-separated key and archive layout; `binary_cache/git.rs` derives the repository revision component; `build_support/cargo.rs` resolves the target and `target_crt_static()` state; and `build_support/features.rs` defines the feature-key encoding. These source files are pinned to the same `rust-skia` commit above. The test suite includes a fixture where `static` appears before an optional `debug` component, so it is not mistaken for a trailing-only suffix.

## 3. Skia source submodule and separate license scope

The Rust-Skia commit records a gitlink at `skia-bindings/skia`:

| Field | Verified identity |
|---|---|
| Submodule repository | [rust-skia/skia](https://github.com/rust-skia/skia) |
| Declared submodule tag | `m157.2` |
| Recorded gitlink commit | `6a8fe80eadfac737c12e64229a1b9530bc78f3d1` |
| Skia source commit date | 2026-11-02 |

The evidence script checks the recorded gitlink using `git ls-tree` and independently checks that `refs/tags/m157.2` resolves to the same commit.

Do not conflate the two repository license contexts:

- Rust-Skia wrapper repository root `LICENSE`: MIT.
- Skia source submodule root `LICENSE`: separate BSD-style license text.

The Skia source tree also includes a `DEPS` manifest and a `third_party/README` that describes third-party-specific license terms and external dependencies. Selected license/provenance candidates in the pinned Skia tree are captured separately:

- `third_party/etc1/LICENSE` and `third_party/etc1/README.google`
- `third_party/expat/LICENSE`
- `third_party/harfbuzz/LICENSE` and its generated-source README
- `third_party/freetype2/include/README.md`
- `third_party/wuffs/LICENSE`
- `include/third_party/vulkan/LICENSE`
- `modules/skcms/LICENSE`
- `modules/canvaskit/npm_build/LICENSE`
- `bazel/rbe/gce_linux/LICENSE`

These files are evidence candidates, not a statement that every component is compiled into the current Windows target. For example, the etc1 provenance record identifies Apache-2.0 and says it is not shipped. The DEPS inputs and build configuration require further dependency-to-binary reconciliation before a complete native notice inventory can be claimed.

## 4. Binary-cache release metadata and CRT mismatch

The inspected [rust-skia/skia-binaries release](https://github.com/rust-skia/skia-binaries/releases/tag/0.157.0) is tag `0.157.0`, published 2026-11-03. It contains 152 assets. The evidence script records all matching x86-64 Windows MSVC asset metadata, including published size, GitHub SHA-256 digest and download URL.

A published non-static Windows x64 MSVC candidate is:

- Asset: `skia-binaries-30669978c3f39a73e8a7-x86_64-pc-windows-msvc-d3d-ganesh-gl-jpegd-jpege-pdf.tar.gz`
- Size: 9,857,451 bytes
- GitHub asset digest: `sha256:68983371dd59129d771ba798e0e5ed280a7ce5c470f4f4ef40bc4f532daf4ebd`

The current repository `.cargo/config.toml` requests `-C target-feature=+crt-static` for `x86_64-pc-windows-msvc` and `aarch64-pc-windows-msvc`. Upstream key generation adds `static` when CRT static is active. The inspected release list contains no Windows x64 MSVC asset with that static-key suffix. Accordingly, the published non-static candidate is not asserted to match this repository's current target configuration. The default build logic can fall back to source compilation; the actual result also depends on build environment variables, system library settings and any configured URL override.

P0.82 captures release metadata only. It does not download or unpack any Skia binary asset. The inspected upstream download-and-unpack path contains a TODO to verify the cache key after unpacking. Release metadata digests therefore remain external integrity evidence and are not enforced by that upstream build path.

## 5. Current PoC selection boundary

The committed `poc/slint-tokio-windows/Cargo.toml` disables Slint default features and enables:

- `std`
- `compat-1-2`
- `backend-winit`
- `renderer-software`

It does not enable `renderer-skia`. Slint 1.19.1 declares Skia as a separate optional renderer feature. The Skia path is therefore a conditional dependency/native build path in this repository's all-features inventory, not part of the currently selected software-renderer Windows executable. No application feature, runtime dependency, Cargo manifest or lockfile is changed by P0.82.

## 6. Evidence implementation

P0.82 adds:

- `scripts/windows/Export-Skia157CrateArchiveEvidence.ps1`
- `scripts/windows/Test-Skia157CrateArchiveEvidence.ps1`
- `scripts/windows/Export-Skia157UpstreamSourceEvidence.ps1`
- `scripts/windows/Test-Skia157UpstreamSourceEvidence.ps1`
- `scripts/windows/Invoke-Skia157Evidence.ps1`
- `scripts/windows/Test-Skia157EvidenceScripts.ps1`

The scripts use the existing `PinnedGitSourceEvidence.psm1` helper. The Dependency License Inventory workflow fetches the locked crates, runs the syntax/fixture checks, then exports both package archives, package source crosswalks, Rust-Skia context, Skia submodule context and binary release metadata. Archive and source output manifests record relative path, size and SHA-256.

Expected artifact outputs include:

- Two exact crate archive records and per-package file inventories.
- Archive checksum match results against the Slint lockfile.
- Per-package Cargo VCS source revision and package path.
- Source crosswalk for every published non-generated package source member.
- Rust-Skia wrapper manifest/license/build context.
- Skia submodule gitlink/tag verification.
- Selected Skia source license, DEPS and third-party context.
- Pinned binary-cache key constructor, Git revision helper, target/CRT detection and feature-key source, plus Windows x64 MSVC binary release asset metadata and CRT-key match analysis.
- SHA-256 manifests for all captured evidence files.

## 7. Validation and open actions

Before completion:

1. Run the P0.82 exact-head Dependency License Inventory and resolve any script, fixture, archive, source crosswalk or release metadata failure.
2. Inspect the generated workflow artifact independently. Verify its GitHub digest, ZIP integrity, both crate archive checksums, all per-file manifests and all source crosswalk entries.
3. Confirm the regenerated package-review queue still contains 839 OPEN rows and both P0.17 Skia entries remain P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN.
4. Determine whether a future Skia-enabled target will use system libraries, a matching prebuilt asset, or source compilation. Capture its exact native payload and selected transitive dependencies if/when that renderer is enabled.
5. Reconcile actual Skia binary/source contents with all applicable third-party notices before making any distribution decision.

**P0.82 is engineering evidence capture, not legal advice, legal clearance, complete native SBOM, redistribution approval or a claim that Skia is part of the current PoC executable.**

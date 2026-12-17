# P0.82: Skia 0.157.0 Crate, Source and Conditional Native Payload Evidence

**Status:** Complete as engineering provenance capture. PR #100 merged to main as `298ed969d71bb7b161b333f148120fe4bf3e2051`. Exact-head Dependency License Inventory, LiveKit Windows MSVC and MergeGuard passed; the inventory artifact was independently digest/ZIP and manifest verified. Human license and complete third-party/native notice review remain open.

**Branch:** `audit/p0-82-skia-0-157-0-crate-native-payload-evidence`

**Base:** PR #99 documentation merge `297ce2ed5667582046008abb2bb0173cf157aae1`.

**Merge:** PR [#100](https://github.com/armanpreet-singh/meowCord/pull/100), merge commit `298ed969d71bb7b161b333f148120fe4bf3e2051`.

**Exact-head checks:** Dependency License Inventory [49948661960](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960), LiveKit Windows [49948662043](https://github.com/armanpreet-singh/meowCord/actions/runs/49948662043), and MergeGuard [49948661975](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661975) all passed.

**Artifact:** [17068541970](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960/artifacts/17068541970), 18,211,781 bytes, SHA-256 `1538249e6cad8ea98152b5203dc3e0dcbba10f3edb150f9c9a720f90577afa5a`. Independent checks verified the GitHub digest, ZIP integrity, both crate archive checksums, 422 archive/source manifest entries and 373 source crosswalk rows.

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

The workflow crosswalks every published upstream source member to this immutable commit using byte size, SHA-256 and Git blob SHA-1. Cargo-generated normalized manifest and VCS metadata are treated as generated package metadata, not as upstream source files. One additional published member, `skia-bindings/bindings_docs.rs`, is deliberately generated for docs.rs and is not an upstream Git blob. It is independently recorded in package-context evidence with its exact size/SHA-256, generator identity, Cargo VCS dirty flag and the pinned publish recipe.

## 2. Manifest and native build signals

The pinned `skia-bindings` manifest declares:

The published `skia-bindings` package also contains a build dependency on `bindgen = 0.73.2`. Cargo VCS metadata records `git.dirty = true` for this crate because its publish procedure temporarily adds generated `bindings_docs.rs`; `skia-safe` has no `dirty` property in its published VCS metadata.


- `version = "0.157.0"`
- `license = "MIT"`
- `build = "build.rs"`
- `links = "skia"`
- package metadata `skia = "m157.2"`
- default features `binary-cache`, `embed-icudtl` and `pdf`

The `skia-safe` manifest also directly declares MIT and pins `skia-bindings = "=0.157.0"`. Its default features include `binary-cache`, `embed-icudtl`, `pdf` and `jpeg`.

The `skia-bindings/build.rs` source has distinct paths for docs.rs stub generation, a system Skia source/library configuration, source compilation, and binary-cache lookup. If a suitable binary-cache asset is not installed, it can fall back to building Skia from source. A crate build can obtain the Skia source tree from the codeload URL driven by the package metadata. These are possible build routes, not proof of which route a particular downstream build actually used.

### Generated docs.rs bindings member

The published `skia-bindings-0.157.0.crate` includes `bindings_docs.rs` even though the pinned upstream Git tree has no blob at that path. This is expected, not source drift:

- The pinned Rust-Skia `justfile` recipe `bindings-docs` builds the docs.rs feature set and copies the generated bindings to `/tmp/bindings.rs`.
- The `publish-bindings-docs` recipe copies that output to `skia-bindings/bindings_docs.rs`, executes `cargo publish -vv --no-verify --allow-dirty`, then removes the generated file.
- The pinned `skia-bindings/build.rs` `fake_bindings()` path requires this file for docs.rs builds, because docs.rs builds without network access, and copies it into `OUT_DIR`.
- The published member begins with `/* automatically generated by rust-bindgen 0.73.2 */`.

The observed package member is 1,890,413 bytes with SHA-256 `13a3c68dfba1897b596cc592e52c1cf53393557a23aeb33ef7466cdd0799ee05`. The archive exporter classifies this as `GENERATED_PUBLISHED_BINDINGS_DOCS`; it is deliberately excluded from the upstream source crosswalk and recorded with `GeneratedBy=rust-bindgen`, `GeneratorVersion=0.73.2`, `VcsDirty=True`, archive size and SHA-256. The upstream source exporter independently captures and checks the publish recipe and `build.rs` behavior. This classification preserves the archive member without incorrectly asserting that a generated file exists as an immutable upstream Git blob.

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
- Size: 10,163,094 bytes
- GitHub asset digest: `sha256:5428b8b4b9eadf5fa583d1d583d07e137e239500248531d5366857ee065576d5`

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
- Per-package Cargo VCS source revision and package path, including the `skia-bindings` dirty flag.
- Separately hashed `bindings_docs.rs` generated publish artifact, generator version and pinned recipe cross-check.
- Source crosswalk for every published upstream package source member; the generated docs.rs file is tracked as generated package context.
- Rust-Skia wrapper manifest/license/build context.
- Skia submodule gitlink/tag verification.
- Selected Skia source license, DEPS and third-party context.
- Pinned binary-cache key constructor, Git revision helper, target/CRT detection and feature-key source, plus Windows x64 MSVC binary release asset metadata and CRT-key match analysis.
- SHA-256 manifests for all captured evidence files.

## 7. Validation result and remaining boundaries

P0.82 is complete as an engineering evidence task:

1. The PR-head Dependency License Inventory passed all evidence, SPDX, source-license, native-footprint and queue steps. LiveKit Windows MSVC and MergeGuard also passed on the same PR head.
2. The uploaded inventory artifact passed independent SHA-256 verification against GitHub metadata and ZIP integrity validation. Both registry archives match their exact Cargo.lock checksums.
3. All 422 records across the Skia archive/source evidence manifests matched their recorded relative paths, byte sizes and SHA-256 values. All 373 published source-member rows matched the pinned Rust-Skia source by size, SHA-256 and Git blob SHA-1.
4. The regenerated package-review queue contains 839 records, all `OPEN`. Both Skia P0.17 records remain `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`.

Still unresolved:

- The Skia binary release capture records release metadata only. It does not download or inspect the native archive payload bytes.
- The inspected Windows x64 MSVC prebuilt candidate is non-static, while meowCord requests `+crt-static`. It is not asserted to match the current configuration.
- The current Slint PoC selects `renderer-software`, not `renderer-skia`; Skia is a conditional path, not an asserted current executable payload.
- Complete Skia third-party notice scope and human license review remain open.
- P0.17 review and all 839 package-review rows remain OPEN. This evidence does not provide legal advice, legal clearance, a final native payload SBOM or redistribution approval.

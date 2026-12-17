# P0.17 Standard-SPDX Package Source Review

**Review date:** 2026-12-17  
**Baseline commit:** `838ed18be82c48b78b5d8bbae959f415e540802d`  
**Inventory run:** [47635013786](https://github.com/armanpreet-singh/meowCord/actions/runs/47635013786)  
**Inventory artifact:** [15981074521](https://github.com/armanpreet-singh/meowCord/actions/runs/47635013786/artifacts/15981074521)  
**Artifact SHA-256:** `9cf8f943aaf66330d67916a597959d8386f74233a27b2846428e61706db1e6be`

## 1. Executive result

P0.17 reviewed the full set of **92** `STANDARD_ID_MISSING_EVIDENCE` queue records: **34** from `livekit-windows` and **58** from `slint-tokio`. They represent **79 distinct package/version identities** because several packages occur in both PoC lockfiles.

Every selected row had `ReviewState=OPEN`, `CandidateEvidenceCount=0`, and no candidate evidence path or hash in the P0.14 inventory artifact. Every row had a syntactically valid standard SPDX expression. This task therefore reviewed the provenance of upstream license declarations and likely source locations. It did not turn an SPDX identifier into proof that the published package archive carries a complete license or notice set.

**Disposition:** source-provenance review complete for all 92 queue records. **All 92 records remain OPEN.** No queue status, Cargo manifest, Cargo lockfile, package metadata or inventory script was changed. A row may only be reconsidered after evidence is captured for the exact registry package/version, path and SHA-256, and the full license/notice scope is checked. No dependency is approved for distribution by this review.

## 2. Method and limits

The review started from the merged-main P0.14 artifact, not an inferred dependency list. Each selected row was matched to its package name, exact locked version, project and declared Cargo expression. Upstream source was then checked where available, prioritizing exact release tags, workspace manifests, package manifests, license texts and versioned docs.rs package pages.

Where an exact release ref was unavailable, the finding is explicitly identified as a current-branch match, package-page lead or incomplete provenance. A current upstream branch is not silently treated as the historical source archive. A workspace-level license is only applied to a member when the relevant manifest uses the workspace metadata. Generated bindings and native packages require additional source and payload inspection.

The inventory collector only copies common license/notice filenames and declared `license_file` paths located inside the resolved Cargo package directory. This review found several reasons why an upstream repository license may not resolve the package-artifact gap: a workspace-only file may not be included in the published crate, the crate manifest may exclude it, a source package may be generated from external SDK material, or the build may fetch native binary payloads separately. See the inventory method in `docs/DEPENDENCY_LICENSE_AUDIT.md`.

## 3. Source findings by package family

### 3.1 LiveKit Rust SDK workspace: 12 records

The 12 records are `device-info 0.1.1`, `libwebrtc 0.4.2`, `livekit 0.12.2`, `livekit-common 0.2.1`, `livekit-data-stream 0.3.1`, `livekit-datatrack 0.3.1`, `livekit-net 0.2.0`, `livekit-protocol 0.10.0`, `livekit-region 0.1.2`, `livekit-rpc 0.4.1`, `livekit-signaling 0.4.0`, and `webrtc-sys-build 0.3.21`. Their queue expressions are all `Apache-2.0`.

The release source is [LiveKit Rust SDK tag livekit/v0.12.2](https://github.com/livekit/rust-sdks/tree/livekit/v0.12.2). Its workspace root manifest declares `workspace.package.license = "Apache-2.0"`, the package family is under that workspace, and the tag contains the root [Apache-2.0 LICENSE](https://github.com/livekit/rust-sdks/blob/livekit/v0.12.2/LICENSE). The exact `device-info 0.1.1` and `libwebrtc 0.4.2` manifests explicitly inherit `license.workspace = true`: [device-info manifest](https://github.com/livekit/rust-sdks/blob/livekit/v0.12.2/device-info/Cargo.toml), [libwebrtc manifest](https://github.com/livekit/rust-sdks/blob/livekit/v0.12.2/libwebrtc/Cargo.toml).

This is a strong upstream workspace-level provenance match, not a copy of the package-level files into the P0.14 artifact. The queue rows remain OPEN pending exact crate archive evidence capture. The presence of `webrtc-sys-build` also does not resolve the separate licensing and redistribution review for WebRTC/native binaries and third-party components.

### 3.2 Objective-C bindings and dispatch crates: 47 records

This family includes the `block2`, `dispatch2`, `dispatch`, `objc-sys`, `objc2`, `objc2-*` and `objc2-encode` package rows listed in the appendix.

The [objc2 framework release workspace](https://github.com/madsmtm/objc2/tree/frameworks-0.3.2) has a [versioned LICENSE.md](https://github.com/madsmtm/objc2/blob/frameworks-0.3.2/LICENSE.md) that distinguishes package groups: `objc2`, `block2`, `objc2-foundation` and `objc2-encode` are stated as MIT; other framework crates are stated as `Zlib OR Apache-2.0 OR MIT`. The workspace manifest [sets the framework default](https://github.com/madsmtm/objc2/blob/frameworks-0.3.2/Cargo.toml), and the exact Slint v1.19.1 helper and framework manifests are in the repository's [v1.19.1 tag](https://github.com/slint-ui/slint/tree/v1.19.1). Slint's published [third-party component inventory](https://docs.slint.dev/latest/docs/cpp/thirdparty/) also lists package/version-specific entries for the 0.2.2 and 0.3.2 framework generations.

Important limitations remain:
- The framework `0.3.2` source map does not automatically establish the exact contents of every published 0.3.2 crate archive. The `0.2.2` package rows require their own exact package source/archive match; the Slint third-party page is a provenance lead, not a substitute for those files.
- The inspected `frameworks-0.3.2` branch's `block2` and `dispatch2` manifests showed versions that do not match every locked version in this queue. Those mismatches are not represented as exact release matches.
- The objc2 license notice says these crates are usually automatically derived from Apple SDKs and expressly raises uncertainty about whether distribution of derived works is permitted under the Xcode license. Locating the objc2 repository license text does not resolve that underlying third-party/SDK rights question.
- `objc-sys 0.3.5` completed P0.80 exact-package capture through PR [#97](https://github.com/armanpreet-singh/meowCord/pull/97), merged as `346c56ba6f59534064c3ec3cf3e3442da4b10c6a`. Its published archive checksum, Cargo VCS identity, direct MIT expression, Objective-C `links` / `build.rs` signals, zero package-local LICENSE/NOTICE candidates, and published source crosswalk passed the final Dependency License Inventory run [49574572303](https://github.com/armanpreet-singh/meowCord/actions/runs/49574572303). The P0.17 row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN because the crate archive has no package-local license/notice candidate. The upstream root license is retained as context only; this is not legal clearance.
- `dispatch 0.2.0` is a distinct crate from `dispatch2`. Its [upstream manifest](https://github.com/SSheldon/rust-dispatch/blob/master/Cargo.toml) states MIT; this does not supply the absent package evidence copy.

**Disposition:** all 47 rows remain OPEN. Require per-version package evidence and a separate Apple SDK-derived material review before distribution.

### 3.3 JNI family: 4 records

The queue contains `jni 0.22.4`, `jni-macros 0.22.4` and `jni-sys-macros 0.4.1`, with `jni-sys-macros` appearing in both PoCs. The [jni-rs v0.22.4 workspace manifest](https://github.com/jni-rs/jni-rs/blob/v0.22.4/Cargo.toml) declares `MIT OR Apache-2.0`; the [jni-macros v0.22.4 manifest](https://github.com/jni-rs/jni-rs/blob/v0.22.4/crates/jni-macros/Cargo.toml) carries the same expression. The [jni-sys v0.4.1 manifest](https://github.com/jni-rs/jni-sys/blob/v0.4.1/Cargo.toml) and its `jni-sys-macros` member declare `MIT OR Apache-2.0`; its repository includes [LICENSE-MIT](https://github.com/jni-rs/jni-sys/blob/v0.4.1/LICENSE-MIT), with the paired Apache text in the tagged source.

These are version-matched upstream manifest and license-file leads. Capture the files into the exact registry package evidence and verify the complete notice set before changing any queue row. All four rows remain OPEN.

### 3.4 Protobuf JSON family: 3 records

`pbjson 0.9.0`, `pbjson-build 0.9.0` and `pbjson-types 0.9.0` are members of the [InfluxData pbjson 0.9.0 workspace](https://github.com/influxdata/pbjson/tree/0.9.0). The tagged root manifest declares workspace version 0.9.0 and MIT, and the tag contains the [MIT LICENSE](https://github.com/influxdata/pbjson/blob/0.9.0/LICENSE). This includes a build-script-bearing `pbjson-types` row, so the native/build footprint flag should remain visible independently of its license text.

This provides exact workspace provenance but does not populate the P0.14 package evidence artifact. All three rows remain OPEN.

### 3.5 Android NDK family: 3 records

The rows are `ndk 0.9.0`, `ndk-context 0.1.1` and `ndk-sys 0.6.0+11769913`. Their manifests or package metadata identify `MIT OR Apache-2.0`. The [ndk 0.9.0 package manifest](https://github.com/rust-mobile/ndk/blob/master/ndk/Cargo.toml) matches the locked package version, and the upstream repository contains [LICENSE-MIT](https://github.com/rust-mobile/ndk/blob/master/LICENSE-MIT) and [LICENSE-APACHE](https://github.com/rust-mobile/ndk/blob/master/LICENSE-APACHE). The [ndk-context 0.1.1 manifest](https://github.com/rust-mobile/ndk-context/blob/master/ndk-context/Cargo.toml) also matches the locked version; its repository contains the corresponding MIT and Apache texts. The versioned [ndk-sys 0.6.0+11769913 package page](https://docs.rs/crate/ndk-sys/0.6.0+11769913) is an exact package identity lead.

The NDK and ndk-context GitHub manifests were checked on their current repository branches rather than a verified release tag for every package, so this is not treated as complete source-archive provenance. All three rows remain OPEN until the corresponding crate archive contents and hashes are recorded.

### 3.6 Slint helper crates: 4 records

The rows are `const-field-offset 0.2.1`, `const-field-offset-macro 0.2.1`, `vtable 0.5.1` and `vtable-macro 0.5.1`. Their exact manifests are available in Slint tag [v1.19.1](https://github.com/slint-ui/slint/tree/v1.19.1) and declare `MIT OR Apache-2.0`: [const-field-offset](https://github.com/slint-ui/slint/blob/v1.19.1/helper_crates/const-field-offset/Cargo.toml), [const-field-offset-macro](https://github.com/slint-ui/slint/blob/v1.19.1/helper_crates/const-field-offset/macro/Cargo.toml), [vtable](https://github.com/slint-ui/slint/blob/v1.19.1/helper_crates/vtable/Cargo.toml), and [vtable-macro](https://github.com/slint-ui/slint/blob/v1.19.1/helper_crates/vtable/macro/Cargo.toml). The tag contains [MIT](https://github.com/slint-ui/slint/blob/v1.19.1/LICENSES/MIT.txt) and [Apache-2.0](https://github.com/slint-ui/slint/blob/v1.19.1/LICENSES/Apache-2.0.txt) source texts.

All four exact release-manifest matches are documented. For P0.78, both published `vtable 0.5.1` and `vtable-macro 0.5.1` archives embed Slint v1.19.0 commit `e436f546f71481d786cbc2a74316b1be1ef678c1`, not v1.19.1. Both archives carry package-local MIT and Apache-2.0 text files. At the pinned source commit, each package LICENSES path is a Git symlink to root `LICENSES/MIT.txt` or `LICENSES/Apache-2.0.txt`; the symlink pointer blobs and resolved root license-text blobs are distinct and must both be recorded. The published `Cargo.lock` files are package-generated artifacts and are retained as archive-only context. Independent local source blob checks matched 10/10 vtable and 4/4 vtable-macro source files after resolving those links. Windows CI rerun is pending. Both P0.78 rows remain OPEN, as do the two const-field-offset rows.

### 3.7 Lyon geometry family: 4 records

The rows are `lyon_algorithms 1.0.22`, `lyon_extra 1.1.0`, `lyon_geom 1.0.20` and `lyon_path 1.0.19`. The upstream manifests currently report those exact package versions and `MIT OR Apache-2.0`: [algorithms](https://github.com/nical/lyon/blob/main/crates/algorithms/Cargo.toml), [extra](https://github.com/nical/lyon/blob/main/crates/extra/Cargo.toml), [geom](https://github.com/nical/lyon/blob/main/crates/geom/Cargo.toml), and [path](https://github.com/nical/lyon/blob/main/crates/path/Cargo.toml). The repository contains [LICENSE-MIT](https://github.com/nical/lyon/blob/main/LICENSE-MIT) and [LICENSE-APACHE](https://github.com/nical/lyon/blob/main/LICENSE-APACHE).

The checked source is the repository's current branch, not a pinned release ref for all four packages. These version matches are therefore leads rather than historical package evidence. All four rows remain OPEN.

### 3.8 r-efi: 3 records

The lockfiles contain `r-efi 5.3.0` once and `r-efi 6.0.0` twice across the two PoCs. The exact [v5.3.0 manifest](https://github.com/r-efi/r-efi/blob/v5.3.0/Cargo.toml) and [v6.0.0 manifest](https://github.com/r-efi/r-efi/blob/v6.0.0/Cargo.toml) declare `MIT OR Apache-2.0 OR LGPL-2.1-or-later`. Their versioned [AUTHORS file for v5.3.0](https://github.com/r-efi/r-efi/blob/v5.3.0/AUTHORS) and [AUTHORS file for v6.0.0](https://github.com/r-efi/r-efi/blob/v6.0.0/AUTHORS) state the triple-license grant and include license text.

Do not reduce this expression to MIT OR Apache-2.0 or ignore LGPL-2.1-or-later. The available source gives recipients three declared alternatives; the project must choose and document its compliance route if this package is distributed. All three queue rows remain OPEN pending package archive evidence and choice/compatibility review.

### 3.9 Other platform and tooling packages: 12 records

- **clipboard-win 5.5.0, BSL-1.0:** the [upstream manifest](https://github.com/DoumanAsh/clipboard-win/blob/master/Cargo.toml) matches version 5.5.0 and sets `include` to Rust sources, Cargo.toml and README only. The repository has a [Boost Software License 1.0 text](https://github.com/DoumanAsh/clipboard-win/blob/master/LICENSE), but that explicit package include list excludes `LICENSE`. This is a concrete reason not to use a repository-root file as proof that the registry package carries the evidence. OPEN.
- **drm-fourcc 2.2.0, MIT:** P0.72 pins the Slint Cargo.lock row (SHA-256 `0aafbcdb8afc29c1a7ee5fbe53b5d62f4565b35a042a662ca9fecd0b54dae6f4`) and upstream `dzfranklin/drm-fourcc-rs` release commit `7b9f80060ffd4b35cd236437e65a17fb517d163c`, including Cargo.toml, README and build.rs Git blobs. Exact PR-head inventory [48782844779](https://github.com/armanpreet-singh/meowCord/actions/runs/48782844779) and LiveKit Windows [48782844975](https://github.com/armanpreet-singh/meowCord/actions/runs/48782844975) passed. The published `build.rs` is present, but clang/bindgen generation is optional behind `build_bindings`; default feature is `std`. Artifact [16521544081](https://github.com/armanpreet-singh/meowCord/actions/runs/48782838550/artifacts/16521544081) verifies the 12,192-byte lock-matching crate with 14 entries and no license/notice candidates, plus the seven absent pinned upstream root paths. Keep OPEN: MIT metadata and missing release license text do not establish legal clearance.
- **gl_generator 0.14.0, Apache-2.0:** P0.73 exact-head CI [48810107599](https://github.com/armanpreet-singh/meowCord/actions/runs/48810107599) passed all 275 steps. The 22,330-byte published crate SHA-256 `1a95dfc23a2b4a9a2f5ab41d194f8bfda3cabec42af4e39f08c339eb2a0c124d` matches the single `slint-tokio` Cargo.lock row; its archive contains zero LICENSE/NOTICE candidates. The published Cargo VCS JSON pins commit `ea503e8d5fb6d73c6030e6191ce738cd3bf3433e` but does not record `path_in_vcs`; package path `gl_generator` is independently verified from the pinned `rust-windowing/gl-rs` workspace manifest and Git tree. The root Apache LICENSE and source header are contextual evidence only, not proof that the crate carries license text. Evidence artifact [16537546579](https://github.com/armanpreet-singh/meowCord/actions/runs/48810107599/artifacts/16537546579); draft PR [#86](https://github.com/armanpreet-singh/meowCord/pull/86). Keep P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN pending full distribution/legal review.
- **khronos_api 3.1.0, Apache-2.0:** the [versioned package page](https://docs.rs/crate/khronos_api/3.1.0) identifies the crate as data sourced from Khronos specifications/registry material. It has a build-script signal. Verify source-data notices and redistribution scope, not only the Rust wrapper package. OPEN.
- **libseat 0.2.4 and libseat-sys 0.2.0, MIT:** P0.75 verified each published crates.io archive against its unique Slint Cargo.lock checksum and embedded `.cargo_vcs_info.json`. `libseat` pins `PolyMeilex/libseat-rs` commit `00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c` with empty `path_in_vcs`; `libseat-sys` pins commit `cfc67eeb449b5a034a192a2fa8d23ca44d59832d` with `path_in_vcs=libseat-sys`. All 15 published source-file crosswalk rows matched immutable Git source by SHA-256 and Git blob SHA-1. Both archives contain zero package-local LICENSE/NOTICE candidates; 28 selected source-path probes at repository root and `libseat-sys/` are absent. `libseat` has a pkg-config plus default custom_logger C build path; `libseat-sys` probes pkg-config and supports optional bindgen. These are archive/source/build facts, not a license conclusion. Both P0.17 rows remain P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN.
- **profiling 1.0.18, MIT OR Apache-2.0:** the [upstream package manifest](https://github.com/aclysma/profiling/blob/master/profiling/Cargo.toml) matches version 1.0.18 and declares the dual-license expression. The repository has [LICENSE-MIT](https://github.com/aclysma/profiling/blob/master/LICENSE-MIT) and [LICENSE-APACHE](https://github.com/aclysma/profiling/blob/master/LICENSE-APACHE). The source branch is not pinned to a verified release tag here. OPEN.
- **rspolib 0.1.2, MIT:** P0.76 verified the exact 54,704-byte published archive against the unique Slint Cargo.lock SHA-256 `4fda9a7796aff63a7b1b39ccc93fffaaf65e20042984b4843041a49ca4677535`. The archive's `.cargo_vcs_info.json` pins [`mondeja/rspolib`](https://github.com/mondeja/rspolib) commit `8170d99ebad29d894712ccb3dc6d0be2198d3055`, package path `rust`. All 65 published source files match immutable Git source by size, SHA-256 and Git blob SHA-1. The archive contains zero package-local LICENSE/NOTICE filename candidates. The immutable repository-root MIT LICENSE is present but is outside the published `rust/` package path and is captured only as upstream context. Eighteen source filename probes find that root LICENSE and 17 other checked paths absent. Published `build.rs` generates parser transition code in `OUT_DIR`; it is pure-Rust code generation, with no native link directive found. The Cargo `custom-build` signal remains distinct from native linking. P0.17 remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN pending human package-license and notice-scope review.
- **skia-bindings 0.157.0 and skia-safe 0.157.0, MIT:** P0.82 is complete and merged through PR [#100](https://github.com/armanpreet-singh/meowCord/pull/100) as `298ed969d71bb7b161b333f148120fe4bf3e2051`. Exact-head Dependency License Inventory [49948661960](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960), LiveKit Windows [49948662043](https://github.com/armanpreet-singh/meowCord/actions/runs/49948662043), and MergeGuard [49948661975](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661975) passed. Artifact [17068541970](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960/artifacts/17068541970), digest `sha256:1538249e6cad8ea98152b5203dc3e0dcbba10f3edb150f9c9a720f90577afa5a`, passed independent GitHub digest, ZIP, archive/source manifest and source-crosswalk checks. Both crate archive checksums match the Cargo.lock values; all 422 Skia evidence-manifest records and 373 source crosswalk rows passed. The published `bindings_docs.rs` member is separately classified as a generated rust-bindgen 0.73.2 publish artifact. Rust-Skia commit `30669978c3f39a73e8a7ac74eead8d414eb1891d` pins the Skia submodule at `6a8fe80eadfac737c12e64229a1b9530bc78f3d1`. The current Slint PoC still selects `renderer-software`; the Skia binary capture records release metadata only and does not download native archive bytes. The inspected Windows x64 candidate is non-static while meowCord requests `+crt-static`, so no matching binary is asserted. Both Skia P0.17 rows remain P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN; all 839 package-review rows remain OPEN. This is engineering evidence, not legal clearance or redistribution approval.
- **spirv 0.4.0+sdk-1.4.341.0, Apache-2.0:** P0.81 captured the exact registry archive and pinned source evidence through PR [#98](https://github.com/armanpreet-singh/meowCord/pull/98). The lockfile and published archive SHA-256 match `d9571ea910ebd84c86af4b3ed27f9dbdc6ad06f17c5f96146b2b671e2976744f`. The published source's Cargo VCS metadata resolves to gfx-rs/rspirv tag rspirv-0.13.0, annotated tag object `65633ea8a350d84f8f4a3f05c87b1a53a602eacb`, commit `8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4`, path `spirv`; all five published source members match that commit by size, SHA-256 and Git blob SHA-1. The exact package manifest directly declares Apache-2.0. RSPIRV's AutoGen pipeline pins KhronosGroup/SPIRV-Headers commit `04f10f650d514df88b76d25e83db360142c7b174`; the separate Khronos LICENSE and all 16 unified1 grammar inputs are captured. Exact PR-head Inventory [49595473785](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473785) passed 283/283 and its artifact's 15 archive and 39 source/context manifest entries were independently verified. The package-review row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN pending human license and notice-scope review.
- **taffy 0.15.1, MIT:** the Slint Cargo.lock and published archive SHA-256 both equal `31f7bd2d97198df05186f93a3a3c306845f40e8b3c22bf9279cdd7e5cf5fea7d` (270,945 bytes). The archive Cargo VCS metadata pins `DioxusLabs/taffy` commit `0064bd54cbe29d894712ccb3dc6d0be2198d3055` at repository root. The archive has 67 files, zero package-local LICENSE/NOTICE candidates, and all 64 published source files match the pinned Git source by size, SHA-256 and Git blob SHA-1. The root MIT LICENSE exists at that commit but is not in the published crate; the published manifest include list is `src/**/*`, `examples/**/*`, `Cargo.toml` and `README.md`. The package has no `build.rs` or native-link signal. Final-head P0.77 inventory [49025499143](https://github.com/armanpreet-singh/meowCord/actions/runs/49025499143) passed 279/279, LiveKit Windows [49025499151](https://github.com/armanpreet-singh/meowCord/actions/runs/49025499151) passed 31/31 and MergeGuard [49084477801](https://github.com/armanpreet-singh/meowCord/actions/runs/49084477801) passed. Artifact [16638443350](https://github.com/armanpreet-singh/meowCord/actions/runs/49025499143/artifacts/16638443350) was independently ZIP/hash-verified; both internal taffy manifests passed. The queue row remains **P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN** because the published package lacks package-local license/notice text. All 839 review rows remain OPEN.

## 4. Resulting risk register

| Risk | Affected records | Required follow-up |
|---|---:|---|
| Exact package archive still absent from P0.14 evidence artifact | All 92 | Capture the actual locked registry package's license/notice files, source-relative paths, sizes and SHA-256; regenerate the queue and compare row-by-row. |
| Apple SDK-derived/generated Objective-C binding terms | 47 Objective-C/dispatch family records | Trace generated files and SDK source provenance; review Xcode terms, redistribution scope, package exceptions and the applicable notice obligations. |
| Native or external payload closure | `skia-bindings`, `livekit`, `libseat`, `khronos_api`, `drm-fourcc`, `pbjson-types`, `jni`, `jni-macros`, `objc-sys`, `rspolib` build-signalled records | Inspect build scripts, actual downloaded/generated sources and binaries, native transitive dependencies, notices and reproducible source versions. |
| Additional LGPL choice declared | 3 `r-efi` rows | Preserve the full expression; decide the selected compliance path and validate it against meowCord's eventual distribution model. |
| Repository/package evidence mismatch or source not located | `clipboard-win`, `libseat`, `rspolib`, `spirv`, and selected older framework packages | Retrieve the exact published crate archive and authoritative rights-holder material; do not substitute an unrelated current branch or third-party summary. |

## 5. Next steps

1. Extend the evidence collector so it can retain an upstream evidence record when the crate archive omits license/notice files. Keep package-archive evidence and upstream repository evidence as distinct evidence origins.
2. For every selected row, record exact package ID, source, package-relative or upstream-relative path, release/tag/commit, byte count and SHA-256. Require explicit package/workspace membership proof before sharing a workspace license file across packages.
3. Rebuild the review queue from the source evidence and compare all 92 rows to this audit. Do not infer closure from the SPDX expression or from a repository-level license badge.
4. Perform the independent native payload and third-party notice review. Keep this separate from the manifest license review.

**P0.17 is complete as a package/version provenance survey and ambiguity triage. The 92 original queue records stay OPEN until steps 1-3 produce and validate the evidence artifact.** The next planned task is P0.18, the native build/link and bundled payload source/notice audit. The root meowCord distribution license and compatibility decision remain unresolved.

## Appendix A. Exact P0.17 queue rows

This table is the complete P0.14 source queue selection, preserving project, package, locked version, raw SPDX expression and native build signal. Repeated project entries are intentionally retained.

| Project | Package | Version | Cargo SPDX | Native signal |
|---|---|---:|---|---|
| `livekit-windows` | `block2` | `0.6.2` | `MIT` | No |
| `livekit-windows` | `device-info` | `0.1.1` | `Apache-2.0` | No |
| `livekit-windows` | `dispatch2` | `0.3.1` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `jni-sys-macros` | `0.4.1` | `MIT OR Apache-2.0` | No |
| `livekit-windows` | `libwebrtc` | `0.4.2` | `Apache-2.0` | No |
| `livekit-windows` | `livekit` | `0.12.2` | `Apache-2.0` | Yes |
| `livekit-windows` | `livekit-common` | `0.2.1` | `Apache-2.0` | No |
| `livekit-windows` | `livekit-data-stream` | `0.3.1` | `Apache-2.0` | No |
| `livekit-windows` | `livekit-datatrack` | `0.3.1` | `Apache-2.0` | No |
| `livekit-windows` | `livekit-net` | `0.2.0` | `Apache-2.0` | No |
| `livekit-windows` | `livekit-protocol` | `0.10.0` | `Apache-2.0` | No |
| `livekit-windows` | `livekit-region` | `0.1.2` | `Apache-2.0` | No |
| `livekit-windows` | `livekit-rpc` | `0.4.1` | `Apache-2.0` | No |
| `livekit-windows` | `livekit-signaling` | `0.4.0` | `Apache-2.0` | No |
| `livekit-windows` | `objc2` | `0.6.5` | `MIT` | Yes |
| `livekit-windows` | `objc2-cloud-kit` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-core-data` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-core-foundation` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-core-graphics` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-core-image` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-core-location` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-core-text` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-encode` | `4.1.0` | `MIT` | No |
| `livekit-windows` | `objc2-foundation` | `0.3.2` | `MIT` | No |
| `livekit-windows` | `objc2-io-surface` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-quartz-core` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-ui-kit` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `objc2-user-notifications` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `livekit-windows` | `pbjson` | `0.9.0` | `MIT` | No |
| `livekit-windows` | `pbjson-build` | `0.9.0` | `MIT` | No |
| `livekit-windows` | `pbjson-types` | `0.9.0` | `MIT` | Yes |
| `livekit-windows` | `r-efi` | `5.3.0` | `MIT OR Apache-2.0 OR LGPL-2.1-or-later` | No |
| `livekit-windows` | `r-efi` | `6.0.0` | `MIT OR Apache-2.0 OR LGPL-2.1-or-later` | No |
| `livekit-windows` | `webrtc-sys-build` | `0.3.21` | `Apache-2.0` | No |
| `slint-tokio` | `block2` | `0.5.1` | `MIT` | No |
| `slint-tokio` | `block2` | `0.6.2` | `MIT` | No |
| `slint-tokio` | `clipboard-win` | `5.5.0` | `BSL-1.0` | No |
| `slint-tokio` | `const-field-offset` | `0.2.1` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `const-field-offset-macro` | `0.2.1` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `dispatch` | `0.2.0` | `MIT` | No |
| `slint-tokio` | `dispatch2` | `0.3.1` | `Zlib OR Apache-2.0 OR MIT` | No |
| `slint-tokio` | `drm-fourcc` | `2.2.0` | `MIT` | Yes |
| `slint-tokio` | `gl_generator` | `0.14.0` | `Apache-2.0` | No |
| `slint-tokio` | `jni` | `0.22.4` | `MIT OR Apache-2.0` | Yes |
| `slint-tokio` | `jni-macros` | `0.22.4` | `MIT OR Apache-2.0` | Yes |
| `slint-tokio` | `jni-sys-macros` | `0.4.1` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `khronos_api` | `3.1.0` | `Apache-2.0` | Yes |
| `slint-tokio` | `libseat` | `0.2.4` | `MIT` | Yes |
| `slint-tokio` | `libseat-sys` | `0.2.0` | `MIT` | Yes |
| `slint-tokio` | `lyon_algorithms` | `1.0.22` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `lyon_extra` | `1.1.0` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `lyon_geom` | `1.0.20` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `lyon_path` | `1.0.19` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `ndk` | `0.9.0` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `ndk-context` | `0.1.1` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `ndk-sys` | `0.6.0+11769913` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `objc-sys` | `0.3.5` | `MIT` | Yes |
| `slint-tokio` | `objc2` | `0.5.3` | `MIT` | No |
| `slint-tokio` | `objc2` | `0.6.5` | `MIT` | Yes |
| `slint-tokio` | `objc2-app-kit` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-app-kit` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `slint-tokio` | `objc2-cloud-kit` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-contacts` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-core-data` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-core-foundation` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `slint-tokio` | `objc2-core-graphics` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `slint-tokio` | `objc2-core-image` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-core-location` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-core-text` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `slint-tokio` | `objc2-encode` | `4.1.0` | `MIT` | No |
| `slint-tokio` | `objc2-foundation` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-foundation` | `0.3.2` | `MIT` | No |
| `slint-tokio` | `objc2-io-surface` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `slint-tokio` | `objc2-link-presentation` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-metal` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-metal` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `slint-tokio` | `objc2-quartz-core` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-quartz-core` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `slint-tokio` | `objc2-symbols` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-ui-kit` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-ui-kit` | `0.3.2` | `Zlib OR Apache-2.0 OR MIT` | No |
| `slint-tokio` | `objc2-uniform-type-identifiers` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `objc2-user-notifications` | `0.2.2` | `MIT` | No |
| `slint-tokio` | `profiling` | `1.0.18` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `r-efi` | `6.0.0` | `MIT OR Apache-2.0 OR LGPL-2.1-or-later` | No |
| `slint-tokio` | `rspolib` | `0.1.2` | `MIT` | Yes |
| `slint-tokio` | `skia-bindings` | `0.157.0` | `MIT` | Yes |
| `slint-tokio` | `skia-safe` | `0.157.0` | `MIT` | No |
| `slint-tokio` | `spirv` | `0.4.0+sdk-1.4.341.0` | `Apache-2.0` | No |
| `slint-tokio` | `taffy` | `0.15.1` | `MIT` | No |
| `slint-tokio` | `vtable` | `0.5.1` | `MIT OR Apache-2.0` | No |
| `slint-tokio` | `vtable-macro` | `0.5.1` | `MIT OR Apache-2.0` | No |

**Queue-state invariant:** this appendix reproduces the 92 rows as inventoried. All rows remain `OPEN`; the inventory source file was not modified.


## 5. Evidence capture execution status

### P0.35, r-efi crate archive and triple-license source evidence

P0.35 targets three rows from Appendix A: `r-efi 5.3.0` in `livekit-windows`, plus `r-efi 6.0.0` in both `livekit-windows` and `slint-tokio`. It captures two unique published crate archives and retains the three-row project/lockfile crosswalk. The full expression `MIT OR Apache-2.0 OR LGPL-2.1-or-later` remains intact. PR #51 merged as `0d34022385d182dee8fffc4647f47fd9e691068d`; exact-head dependency inventory [47827082351](https://github.com/armanpreet-singh/meowCord/actions/runs/47827082351), LiveKit Windows [47827082511](https://github.com/armanpreet-singh/meowCord/actions/runs/47827082511) and post-merge dependency inventory [47830276815](https://github.com/armanpreet-singh/meowCord/actions/runs/47830276815) all passed. The post-merge dependency inventory completed 58 steps. All three queue records remain OPEN. See `docs/P0-35_REFI_CRATE_LICENSE_EVIDENCE.md`.

P0.35 targets three rows from Appendix A: `r-efi 5.3.0` in `livekit-windows`, plus `r-efi 6.0.0` in both `livekit-windows` and `slint-tokio`. It captures two unique crate archives and retains the three-row project/lockfile crosswalk. The full expression `MIT OR Apache-2.0 OR LGPL-2.1-or-later` remains intact. Version-pinned upstream source evidence comes from the Cargo VCS commit embedded in each published archive and includes the package manifest and AUTHORS file with MIT, Apache and LGPL sections. Exact-head dependency inventory runs [47825431857](https://github.com/armanpreet-singh/meowCord/actions/runs/47825431857) and [47825418695](https://github.com/armanpreet-singh/meowCord/actions/runs/47825418695) passed. Artifact [16062277288](https://github.com/armanpreet-singh/meowCord/actions/runs/47825431857/artifacts/16062277288) was independently verified: two archive rows, three lockfile rows, 14 archive manifest hashes/sizes, four source rows, five source manifest hashes/sizes and all Git blob identities matched. All three queue records remain OPEN; no license option is selected. The separate LiveKit Windows PR check [47825431731](https://github.com/armanpreet-singh/meowCord/actions/runs/47825431731) remains in progress at Release link. See `docs/P0-35_REFI_CRATE_LICENSE_EVIDENCE.md`.


### P0.36, block2 crate archive and MIT license-scope evidence

P0.36 targets three rows from Appendix A: `block2 0.5.1` in `slint-tokio`, plus `block2 0.6.2` in both `livekit-windows` and `slint-tokio`. PR #52 merged to `main` as `2928280bc87a53741ef133db0031fd4643470b18`. Exact-head dependency inventory [47837964990](https://github.com/armanpreet-singh/meowCord/actions/runs/47837964990) (64 steps), LiveKit Windows [47837964971](https://github.com/armanpreet-singh/meowCord/actions/runs/47837964971) (31 steps) and post-merge inventory [47840727749](https://github.com/armanpreet-singh/meowCord/actions/runs/47840727749) (64 steps) all passed. The post-merge artifact [16067818773](https://github.com/armanpreet-singh/meowCord/actions/runs/47840727749/artifacts/16067818773) was independently verified: two archives, three crosswalk rows, six pinned source records, all 19 file manifest entries and all six Git blob identities matched. `0.5.1` source scope uses `LICENSE.txt` with MIT text; `0.6.2` uses `LICENSE.md`, which expressly maps block2 to MIT and retains the Apple SDK/Xcode caveat. All three records remain OPEN. See `docs/P0-36_BLOCK2_CRATE_LICENSE_EVIDENCE.md`.

### P0.37, dispatch2 0.3.1 archive and source evidence (in progress)

P0.37 is selected for two Appendix A rows: `dispatch2 0.3.1` in `livekit-windows` and `slint-tokio`, both with Cargo SPDX `Zlib OR Apache-2.0 OR MIT` and the same Cargo.lock checksum `1e0e367e4e7da84520dedcac1901e4da967309406d1e51017ae1abfb97adbd38`. The previously reviewed `frameworks-0.3.2` branch manifest states `dispatch2 0.3.0`, so P0.37 must capture the exact published 0.3.1 archive and derive the package source commit/path from its embedded Cargo VCS metadata. The source review must preserve the objc2 workspace's Apple SDK/Xcode-derived material caveat. Both P0.17 queue rows remain OPEN. See `docs/P0-37_DISPATCH2_CRATE_LICENSE_EVIDENCE.md`.


### P0.37, dispatch2 0.3.1 archive and source evidence

P0.37 captures the two `dispatch2 0.3.1` records shared by the two PoCs. PR [#53](https://github.com/armanpreet-singh/meowCord/pull/53) merged as `33e5c14f45d1f680abd9416fe0e75424c9f6d0ed`. Exact-head dependency inventory [47846868796](https://github.com/armanpreet-singh/meowCord/actions/runs/47846868796) (70 steps), LiveKit Windows [47846868958](https://github.com/armanpreet-singh/meowCord/actions/runs/47846868958) (31 steps), and post-merge dependency inventory [47849910224](https://github.com/armanpreet-singh/meowCord/actions/runs/47849910224) (70 steps) passed. Artifact [16073891814](https://github.com/armanpreet-singh/meowCord/actions/runs/47849910224/artifacts/16073891814) was independently verified across 18 compact archive/source manifests. Both dispatch2 rows remain OPEN.

### P0.38, objc2 0.6.5 archive and source evidence

P0.38 captured the two `objc2 0.6.5` rows in `livekit-windows` and `slint-tokio`. PR [#54](https://github.com/armanpreet-singh/meowCord/pull/54) merged as `39a1fd9527e1040e4f57fbe31d92f604835495b2`. The post-merge dependency-inventory run [47856832485](https://github.com/armanpreet-singh/meowCord/actions/runs/47856832485) completed successfully with 76 successful steps. Artifact [16075793453](https://github.com/armanpreet-singh/meowCord/actions/runs/47856832485/artifacts/16075793453), digest `sha256:f95bda875f0748543f069bf887f2aecb0ec1bb9d45516c64d7d5f86200f83756`, was independently inspected: all 8 archive manifest entries and 4 source manifest entries matched file sizes and SHA-256; the archive checksum matched both lockfile rows; the two-project crosswalk reconciled; and all three pinned source records matched Git blob identities. The package manifest explicitly declares MIT while the workspace default is `Zlib OR Apache-2.0 OR MIT`; those scopes remain distinct. The pinned root `LICENSE.md` maps objc2 to MIT and preserves the Apple SDK/Xcode caveat. Both P0.17 rows remain OPEN, and the native-material/legal questions remain separate. See `docs/P0-38_OBJC2_CRATE_LICENSE_EVIDENCE.md`.

### P0.39, objc2 0.5.3 archive and source evidence

P0.39 captured the single `slint-tokio` `objc2 0.5.3` row: SPDX `MIT`, lock checksum `19d5490aaf8f1d7cf7688dfa9b0ce07900e168852c45cd2c03f534dfd27cfd0b`, native-build signal `No`. The exact upstream tag `objc2-0.5.3` resolves to commit `5237cbf081d04ef75a1f6a207b4018e7c1ae7438`, path `crates/objc2`; the manifest declares MIT and repository directly, the workspace has no package-license inheritance, and the pinned root `LICENSE.txt` contains the MIT text. PR [#55](https://github.com/armanpreet-singh/meowCord/pull/55) merged as `49f276099feacddd0854d41c7c66933797943821`. Exact-head dependency inventory [48055884500](https://github.com/armanpreet-singh/meowCord/actions/runs/48055884500) passed 82 steps, LiveKit Windows [48055884717](https://github.com/armanpreet-singh/meowCord/actions/runs/48055884717) passed 31 steps, and post-merge inventory [48059880805](https://github.com/armanpreet-singh/meowCord/actions/runs/48059880805) passed 82 steps. Artifact [16167109524](https://github.com/armanpreet-singh/meowCord/actions/runs/48059880805/artifacts/16167109524), digest `sha256:8cb74ebd4bf022bc56697237288985ec861fb8ae20c677b0f9d19b5316b09186`, was independently inspected: all 8 archive and 4 source manifest entries matched byte sizes/SHA-256, the archive matched the lock checksum, and all 3 Git blob identities matched. The P0.17 row remains OPEN because no license/notice candidate exists inside the published crate archive; no queue row is closed. See `docs/P0-39_OBJC2_0_5_3_CRATE_LICENSE_EVIDENCE.md`.


### P0.40, objc2-app-kit 0.2.2 archive and source evidence

P0.40 captured the single slint-tokio objc2-app-kit 0.2.2 row (Cargo SPDX MIT, lock checksum e4e89ad9e3d7d297152b17d39ed92cd50ca8063a89a9fa569046d41568891eff, no recorded native-build signal). PR [#56](https://github.com/armanpreet-singh/meowCord/pull/56) merged as 5b5595ba5afcf11079c440476caf5e1de1c64a26. Exact-head inventory [48062622098] (88 steps), LiveKit Windows [48062621958] (30 steps), and post-merge inventory [48065537198] (88 steps) passed. Post-merge artifact [16168997826](https://github.com/armanpreet-singh/meowCord/actions/runs/48065537198/artifacts/16168997826), digest sha256:d1ed742cf30455ba04c489e5e4cc963d07f370a51c0327fc6d2994bcbe5d09b1, was independently verified: the 337,435-byte crate matched the lockfile checksum, all 8 archive and 4 source manifest entries matched byte sizes/SHA-256, and all 3 source Git blob IDs matched. The published archive contains zero license/notice candidates. The package-review row remains OPEN despite the pinned MIT package manifest and root LICENSE.txt source evidence. See docs/P0-40_OBJC2_APP_KIT_0_2_2_CRATE_LICENSE_EVIDENCE.md.

### P0.41, objc2-app-kit 0.3.2 archive and workspace-license evidence

P0.41 targets the single slint-tokio record for objc2-app-kit 0.3.2, Cargo SPDX Zlib OR Apache-2.0 OR MIT, Cargo.lock SHA-256 d49e936b501e5c5bf01fda3a9452ff86dc3ea98ad5f283e1455153142d97518c, and no recorded P0.17 native-build signal. The frameworks-0.3.2 tag points to immutable commit 7b1abfd750a2cacaea71d6a56ecfb83cb7de560b, repository madsmtm/objc2, package path framework-crates/objc2-app-kit. The package manifest inherits version, repository and license via workspace metadata; the root workspace provides the full trio SPDX expression. The workspace also declares license-file = "LICENSE.md", but the package does not declare license-file.workspace = true. The root LICENSE.md contains the trio-license alternatives and the Apple SDK/Xcode-derived-work caveat.

Exact-head dependency inventory [48071713569](https://github.com/armanpreet-singh/meowCord/actions/runs/48071713569) passed 94/94 steps. Artifact [16173546103](https://github.com/armanpreet-singh/meowCord/actions/runs/48071713569/artifacts/16173546103), digest sha256:48f3a2f47a92bc6cc81e2fde58693d620407d7a9070634a68108ea4f59da351e, was independently checked against GitHub's digest, all 8 archive manifest entries, all 4 source manifest entries and all 3 Git blob identities. The 531,744-byte crate matches the Slint Cargo.lock SHA-256, has 309 members, and contains zero license/notice candidates. The one-row project/lockfile crosswalk matches the exact package/version/SPDX identity. The package-review queue contains 839 records, all OPEN; this package's entry remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidate evidence. The review row is intentionally not closed on the basis of upstream workspace text alone. PR [#57](https://github.com/armanpreet-singh/meowCord/pull/57) merged to main as f9873ea45dd1d5b98c5c72e71548f5801d696d45. Its P0.17 row remains OPEN because the published crate had zero license/notice candidates. See docs/P0-41_OBJC2_APP_KIT_0_3_2_LICENSE_EVIDENCE.md.


### P0.42, objc2-foundation 0.3.2 archive and package/workspace license evidence

P0.42 captured one published objc2-foundation 0.3.2 archive and reconciled both P0.17 rows: livekit-windows and slint-tokio. Both Cargo.lock checksums equal e3e0adef53c21f888deb4fa59fc59f7eb17404926ee8a6f59f5df0fd7f9f3272. Cargo SPDX is MIT, with no recorded P0.17 native-build signal. The immutable upstream identity is repository madsmtm/objc2, tag frameworks-0.3.2, commit 7b1abfd750a2cacaea71d6a56ecfb83cb7de560b, package path framework-crates/objc2-foundation.

The package manifest directly declares MIT and inherits version/repository from workspace metadata. A package-manifest comment separately notes that future contributions are licensed under Zlib OR Apache-2.0 OR MIT. The root workspace default is the trio expression and has license-file = "LICENSE.md", but the member does not inherit those fields. Root LICENSE.md lists objc2-foundation among crates currently MIT-licensed and preserves the Apple SDK/Xcode-derived-work caveat.

Exact-head dependency inventory [48083035254](https://github.com/armanpreet-singh/meowCord/actions/runs/48083035254) passed 100/100; LiveKit Windows [48083035296](https://github.com/armanpreet-singh/meowCord/actions/runs/48083035296) passed 31/31. PR [#58](https://github.com/armanpreet-singh/meowCord/pull/58) merged to main as 2a31920b9c33aeb4a506fbb6c698ddce347395e8. Post-merge inventory [48085867366](https://github.com/armanpreet-singh/meowCord/actions/runs/48085867366) passed 100/100. Artifact [16178402936](https://github.com/armanpreet-singh/meowCord/actions/runs/48085867366/artifacts/16178402936), digest sha256:7c39dbd15248264eb59226226a57d36e8ba2ae572220fbb462b3f70b9fd372cf, was independently downloaded and verified: all 8 archive and 4 source manifest entries and all 3 Git blob identities matched. The 345,384-byte crate matched both lockfiles, contained 239 members and had zero license/notice candidates. All 839 package-review queue records remain OPEN; both objc2-foundation rows are P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidates. See docs/P0-42_OBJC2_FOUNDATION_0_3_2_LICENSE_EVIDENCE.md.

### P0.43, objc2-foundation 0.2.2 archive and pinned source evidence

P0.43 targets the remaining P0.17 package-review row for objc2-foundation 0.2.2 in slint-tokio. Cargo.lock SHA-256 is 0ee638a5da3799329310ad4cfa62fbf045d5f56e3ef5ba4149e7452dcf89d5a8, Cargo SPDX MIT, and no P0.17 native-build signal is recorded. The pinned upstream release is tag frameworks-0.2.2, repository madsmtm/objc2, immutable commit e282618be4c3a3b9542957e0c8540e9588472ce8, package path framework-crates/objc2-foundation.

The package manifest directly declares version 0.2.2, repository and MIT. The root Cargo.toml has no [workspace.package] inheritance block; root LICENSE.txt contains the MIT grant and conditions. The exact 249,330-byte published crate matches Cargo.lock SHA-256 and has 233 members. Its actual license/notice candidate count is zero. The archive has two source files whose basenames are copying.rs; those are Rust source code, not license texts. The collector excludes source-code extensions and its fixture verifies a real LICENSE.txt is retained while Rust copying.rs files are not misclassified.

Dependency inventory [48092115604](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115604) passed 106/106 steps on exact head 20c5ad247681df421ae308dd3547ae349ad6768b; all six P0.43 archive/source stages passed. Artifact [16183041277](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115604/artifacts/16183041277), digest sha256:424a5acd34cc4113f258b3134acd502738d590b51dbfb702a599858779835564, size 8,845,173 bytes, was downloaded and independently verified. Its ZIP contains 1,695 entries. All 8 archive and 4 source manifest entries passed size/SHA-256 verification, and all 3 source files matched independently recomputed Git blob SHA-1 identities. The 1-row crosswalk matches slint-tokio. The 839-record queue is all OPEN; the target row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidate evidence.

LiveKit Windows validation [48092115521](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115521) is still in progress. PR [#59](https://github.com/armanpreet-singh/meowCord/pull/59) remains draft and unmerged. See docs/P0-43_OBJC2_FOUNDATION_0_2_2_LICENSE_EVIDENCE.md.


## P0.44 selected package and capture checkpoint

P0.44 is the next focused evidence task selected from Appendix A: the single `slint-tokio / objc2-cloud-kit 0.2.2` row. Its Cargo.lock SHA-256 is `74dd3b56391c7a0596a295029734d3c1c5e7e510a4cb30245f8221ccea96b009`, Cargo SPDX is `MIT`, and no P0.17 native-build signal is recorded.

The exact source identity is repository `madsmtm/objc2`, tag `frameworks-0.2.2`, immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, package path `framework-crates/objc2-cloud-kit`. The pinned package manifest directly declares MIT and the repository. The root workspace includes `framework-crates/*` and has no `[workspace.package]` license inheritance section; the pinned root `LICENSE.txt` contains MIT text. Root source text is not proof of a license/notice file in the published crate.

Four package-specific archive/source exporters and fixtures plus six inventory capture/verification stages have been added on branch `audit/p0-44-objc2-cloud-kit-0-2-2-evidence`, based on main `1e0dc085aa66c73e11ddaacf64f1b2b5402767af`. Exact-head Windows CI and artifact inspection are pending. Do not infer archive candidate count, close the row, or approve redistribution until exact archive and source artifact evidence has been independently verified.

The queue-state invariant remains unchanged: all 92 Appendix A records are OPEN, and the 839-record generated package review queue remains OPEN in full.

## P0.45 verified package archive and pinned source evidence

P0.45 captured the single `slint-tokio / objc2-contacts 0.2.2` Appendix A row. The Cargo.lock SHA-256 is `a5ff520e9c33812fd374d8deecef01d4a840e7b41862d849513de77e44aa4889`; its SPDX expression is MIT and no P0.17 native-build signal is recorded. The archive-derived source identity is `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-contacts`.

The exact 17,094-byte published archive matches its Cargo.lock checksum. Its 37 members contain zero package-level license/notice candidates. Embedded Cargo VCS provenance matches the immutable source commit and path. The package manifest, root workspace manifest and root `LICENSE.txt` were captured and their canonical Git blob SHA-1 identities independently recomputed and verified. Exact-head dependency inventory [48135864779](https://github.com/armanpreet-singh/meowCord/actions/runs/48135864779) passed 119/119; LiveKit Windows [48135864760](https://github.com/armanpreet-singh/meowCord/actions/runs/48135864760) passed 31/31; post-merge inventory [48236057203](https://github.com/armanpreet-singh/meowCord/actions/runs/48236057203) passed 119/119. Post-merge artifact [16252505714](https://github.com/armanpreet-singh/meowCord/actions/runs/48236057203/artifacts/16252505714), digest `sha256:ac90e063c35c0e35d22c47d58f0fb7fcd678e3a0a01074e5ab63012758b36d3a`, was independently verified across 34 compact manifests and 325 file entries with zero mismatches. The 839-row generated queue remains all OPEN; the target row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.

## P0.46 verified package archive and pinned source evidence

P0.46 captured the single `slint-tokio / objc2-core-data 0.2.2` Appendix A row. Its Cargo.lock SHA-256 is `617fbf49e071c178c0b24c080767db52958f716d9eabdf0890523aeae54773ef`, Cargo SPDX is MIT, and no P0.17 native-build signal is recorded. The separate `livekit-windows / objc2-core-data 0.3.2` row is a different version and was outside this task.

The exact 30,575-byte published archive matches Cargo.lock, contains 62 regular members, has no symlinks or hardlinks, and contains zero package-level license/notice candidates. Embedded Cargo VCS provenance identifies `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-core-data`. The package manifest, workspace manifest, and root `LICENSE.txt` were captured and their canonical Git blob SHA-1 values confirmed: `03337329e977867c8603cbffde45ce2c546c4d61`, `101da673b2274b0824e2225bc2333c86a0c7da12`, and `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`.

PR [#63](https://github.com/armanpreet-singh/meowCord/pull/63) merged as `66403fec26dcfd531fa27460d8c103c1654bb2cc`. Exact-head dependency inventory [48237302805](https://github.com/armanpreet-singh/meowCord/actions/runs/48237302805) passed 125/125; LiveKit Windows [48237302729](https://github.com/armanpreet-singh/meowCord/actions/runs/48237302729) passed 31/31. Exact-head artifact [16252304727](https://github.com/armanpreet-singh/meowCord/actions/runs/48237302805/artifacts/16252304727), digest `sha256:6e5e94f98d3b946da41786369419a677730ea1e9fc00dbbebef0f058591a20ca`, was independently verified across 36 compact manifests and 337 entries. Post-merge inventory [48239173964](https://github.com/armanpreet-singh/meowCord/actions/runs/48239173964) passed 125/125. Post-merge artifact [16254081801](https://github.com/armanpreet-singh/meowCord/actions/runs/48239173964/artifacts/16254081801), size 8,964,211 bytes and digest `sha256:7cb9446d521a6c15b6a5cb231ab42cc412977db08fbcbb1c498bb62a2be52c63`, was independently verified across 36 compact manifests and 337 file entries with zero mismatches. The post-merge queue contains 839 rows, all OPEN. The target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.

## P0.47 selected package and capture checkpoint

P0.47 selects the next legacy Appendix A row: `slint-tokio / objc2-core-image 0.2.2`. Its Cargo.lock SHA-256 is `55260963a527c99f1819c4f8e3b47fe04f9650694ef348ffd2227e8196d34c80`, Cargo SPDX is MIT, and no P0.17 native-build signal is recorded. This is distinct from the separate `livekit-windows / objc2-core-image 0.3.2` row.

Pinned source identity: repository `madsmtm/objc2`, tag `frameworks-0.2.2`, commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-core-image`. The package manifest directly declares MIT and the repository; root workspace membership is `framework-crates/*` with no inherited license metadata; root `LICENSE.txt` contains MIT text. Expected Git blob SHA-1 values: `946d1cdf4551287bbe6d883c367bbd6008da9606` (package manifest), `101da673b2274b0824e2225bc2333c86a0c7da12` (root workspace), and `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad` (root LICENSE).

P0.47 archive/source capture implementation is present on `audit/p0-47-objc2-core-image-0-2-2-evidence`. Exact archive checksum, archive-derived VCS identity, package candidate count and CI/artifact verification remain pending. The target P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. The 92 Appendix A records and 839 generated package-review records remain OPEN.


## P0.47 completion and P0.48 target selection

P0.47 merged as PR #64 at `aa0a9f0ee4a7ffadd6a2140604b38c5f99964373`. Its dependency inventory, LiveKit Windows, MergeGuard, MergeGuard follow-up and post-merge dependency inventory runs all passed (runs 48240063856, 48240063874, 48240063929, 48243671293 and 48243698623 respectively). The P0.17 target record remains OPEN.

P0.48 selects `slint-tokio / objc2-core-location 0.2.2`, checksum `000cfee34e683244f284252ee206a27953279d370e309649dc3ee317b37e5781`, SPDX MIT, native-build signal No. The different LiveKit 0.3.2 row is excluded. Pinned source commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, package manifest blob `353861c70ff6873c94212b9735d28f417f6094ea`; archive-derived VCS provenance and Windows validation are not yet verified. Keep the P0.17 target OPEN. All 92 Appendix A and 839 package-review records remain OPEN.


## P0.55 completion and P0.56 selection

P0.55 captured the single `slint-tokio / objc2-user-notifications 0.2.2` row. The 9,600-byte published crate matched Cargo.lock SHA-256 `76cfcbf642358e8689af64cee815d139339f3ed8ad05103ed5eaf73db8d84cb3`, embedded Cargo VCS metadata matched `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8` and path `framework-crates/objc2-user-notifications`, and the package archive contained zero license/notice candidates. The package manifest, workspace manifest and root MIT license matched all three pinned Git blob IDs. Exact-head Windows run [48315710991](https://github.com/armanpreet-singh/meowCord/actions/runs/48315710991) passed 179/179; artifact [16292456401](https://github.com/armanpreet-singh/meowCord/actions/runs/48315710991/artifacts/16292456401), digest `sha256:ea9d74c5a0513c2d85f1ffddc0b1e4b08a2351c3fbd05b2dfe08edcfaedcb467`, passed independent verification across 445 entries in 54 manifests. The 839-row generated package-review queue remains all OPEN; the P0.55 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.

P0.56 selects `slint-tokio / profiling 1.0.18`, Cargo.lock SHA-256 `3d595e54a326bc53c1c197b32d295e14b169e3cfeaa8dc82b529f947fba6bcf5`, SPDX `MIT OR Apache-2.0`, native-build signal No. The distinct upstream release is `aclysma/profiling` commit `8271551172eb6fa4cba47369aedd93790c623df9`, path `profiling`; expected Git blob IDs are `f1a1a97cfa6e3b1bcafc6f53c91671cecf319f43` (package manifest), `8e089ad85fc2ed9a59bad17a08fc10ab762a5251` (workspace manifest), `6a84e059ad8b43e03c2b06bc2af4dc1d8442808d` (LICENSE-MIT), and `139dce95d473c201a8561ef17536314d8b8cda65` (LICENSE-APACHE). Preserve the full dual-license expression. The row remains OPEN pending published archive evidence and license-scope review.


## P0.71 package/source evidence checkpoint: dispatch 0.2.0

P0.17 contains one `slint-tokio / dispatch 0.2.0` row with Cargo SPDX `MIT`, no native-build signal, and Cargo.lock SHA-256 `bd0c93bb4b0c6d9b77f4435b0ae98c24d17f1c45b2ff844c6151a07256ca923b`. It is distinct from `dispatch2 0.3.1` (P0.37).

The pinned upstream `SSheldon/rust-dispatch` tag `0.2.0` resolves to unsigned commit `82d6c7a5b75dc0c71c3f46f87bb6c16a476f7748`. At that commit, Cargo.toml blob `8cc82a81526484217820b15c59af4bae8fb924fd` directly declares MIT and repository `http://github.com/SSheldon/rust-dispatch`; README blob `2a6d1a4bb64a4014061265b2337f164bbe7799a0`. The pinned source tree contains no LICENSE/COPYING/NOTICE text file among the common probed names. The missing upstream license text is tracked as an evidence gap, not interpreted as MIT license clearance.

P0.71 archive/source exporters, positive/negative fixtures and six Windows inventory gates are staged on `audit/p0-71-dispatch-0-2-0-evidence-mainline`. Exact-head CI is running. The P0.17 target remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`; all 839 package-review queue rows remain OPEN.


## P0.80 objc-sys 0.3.5 exact package capture checkpoint

P0.80 targets the single `slint-tokio / objc-sys 0.3.5` row. Its Slint Cargo.lock SHA-256 is `cdb91bdd390c7ce1a8607f35f3ca7151b65afc0ff5ff3b34fa350f7d7c7e4310`. The annotated `objc-sys-0.3.5` tag resolves to `madsmtm/objc2` commit `4fc083f1c6d6784577e38b0ee8dbd344481e2fd2`, package path `crates/objc-sys`. Upstream package manifest directly declares MIT, repository `madsmtm/objc2`, `links = "objc_0_3"`, and `build = "build.rs"`; the root workspace has no inherited package license field. The version-pinned root `LICENSE.txt` contains MIT text but is outside the published crate package root.

The pinned `build.rs` emits Objective-C runtime link directives (`objc` / `objfw-rt`). The optional `unstable-exception` feature enables the optional `cc` build dependency to compile `extern/exception.m`. These are package source/build declarations, not proof that those runtime libraries are part of the Windows PoC binary. The exact target-specific Windows native footprint remains a separate build-output question.

The feature branch adds a registry-archive checksum/member collector, package manifest and VCS identity checks, immutable source crosswalk by file size/SHA-256/Git blob SHA-1, separate package/workspace/root-license evidence scopes, positive/negative archive fixtures, script syntax validation and a Windows inventory invocation gate. The published archive's zero package-local LICENSE/NOTICE candidate count is asserted against actual crate bytes at runtime; it is not marked complete until Windows CI executes successfully. No human license or notice determination is implied.

At this checkpoint the P0.80 feature branch is committed, but no PR or exact-head Windows run has been created. The P0.17 queue row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN, and all 839 package-review rows remain OPEN.


## P0.80 Windows validation failure and correction

The exact-head Dependency License Inventory run [49563900525](https://github.com/armanpreet-singh/meowCord/actions/runs/49563900525) successfully validated the `objc-sys 0.3.5` published archive checksum, Cargo VCS identity, direct MIT expression, Objective-C `links`/`build.rs` signals, zero package-local LICENSE/NOTICE candidates, every published source member by size/SHA-256/Git blob SHA-1, and both positive/negative archive regression fixtures. The orchestration then failed because the generated package-context metadata rows were emitted without a `SourcePath` property. PowerShell `Export-Csv` takes the first object's properties as its CSV header, so the later root-license context row's `SourcePath` column was omitted; the `Where-Object` predicate then accessed a missing property under `Set-StrictMode -Version Latest`.

Commit `adde5bcceb32c8be6b4350d3733586e7dcdb91a1` adds `SourcePath = ""` and companion empty fields to generated metadata records, makes the orchestrator's `SourcePath`/`Role`/`Status` filter property-aware, and tests both heterogeneous-row filtering and CSV export/import schema retention. The row stays P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN until a fresh exact-head Windows run passes and human review is completed.


## P0.83 next priority: repository-owned PoC license decision

The P0.82 inventory artifact regenerated 839 package-review records and identified two P0 / WORKSPACE_LICENSE_DECISION / OPEN records for meowCord-owned workspace packages:

- `livekit-windows / meowcord-livekit-windows-poc 0.1.0`.
- `slint-tokio / meowcord-slint-tokio-poc 0.1.0`.

Both Cargo manifests omit `license` and `license-file`, both declare `publish = false`, and neither package has package-local license/notice evidence. The repository tree has no root Cargo.toml or root LICENSE/COPYING/NOTICE file. The Slint PoC has a custom-build signal that requires separate native-build and third-party notice review. No project license choice should be inferred or added automatically. P0.83 is blocked pending the project owner's explicit rights and distribution decision. See `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md`.


## P0.84 selected pair: from_variants 1.0.2

The P0.82 regenerated 839-row queue identifies two LiveKit Windows P1 records: `from_variants 1.0.2` and `from_variants_impl 1.0.2`. Their Cargo.lock SHA-256 values are `4e859c8f2057687618905dbe99fc76e836e0a69738865ef90e46fc214a41bbf2` and `55a5e644a80e6d96b2b4910fa7993301d7b7926c045b475b62202b20a36ce69e`. The queue retains the raw Cargo metadata `MIT/Apache-2.0`, category `LEGACY_SEPARATOR_MISSING_EVIDENCE`, and zero candidate evidence for both rows.

P0.84 is in progress on branch `audit/p0-84-from-variants-1-0-2-pair-evidence`. The archive exporter checks the exact crates.io archives against Cargo.lock, captures all published members and package-local license/notice candidates, and reads each package's immutable Cargo VCS metadata. The source exporter crosswalks published source members to the pinned Git commit and separately probes package/repository license context. The raw slash expression is kept verbatim and remains unresolved; no `OR` interpretation is asserted.

Exact-head Windows CI and independent artifact inspection are pending. Both rows remain `P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN`. This engineering evidence is not license selection, legal clearance or redistribution approval. P0.83 remains blocked on the separate project-owner licensing decision.


## P0.84 completion: from_variants 1.0.2 pair

P0.84 captured the LiveKit Windows P1 rows for `from_variants 1.0.2` and `from_variants_impl 1.0.2`. PR [#102](https://github.com/armanpreet-singh/meowCord/pull/102) merged as `4f70f227c0c04012a58ae07fe0c73dc83ca8b2fa`. Both exact Cargo.lock SHA-256 values match the published archives. The archive-derived Cargo VCS metadata pins `TedDriggs/from_variants` commit `5ced1950ed3f5bc01b10cf8c036588ac4b02558a`, with package paths repository-root and `from_variants_impl`. All 16 published source members match immutable source by size, SHA-256 and Git blob SHA-1; the 21-row crosswalk separates five generated Cargo metadata records. Thirty-three source-license/context probes found only README and Cargo manifest context, with no probed LICENSE/COPYING/NOTICE/AUTHORS file at the pinned root or package paths. Both crate archives contain zero package-local license/notice candidates.

Exact-head Inventory [49954835950](https://github.com/armanpreet-singh/meowCord/actions/runs/49954835950), LiveKit Windows [49954836102](https://github.com/armanpreet-singh/meowCord/actions/runs/49954836102), and MergeGuard [49956209225](https://github.com/armanpreet-singh/meowCord/actions/runs/49956209225) passed. PR artifact [17071501810](https://github.com/armanpreet-singh/meowCord/actions/runs/49954835950/artifacts/17071501810), SHA-256 `1ec1b45de747dcb7635b4f7558d7bb962e3223df609a5a61aec3ecb20cc3c746`, passed independent digest/ZIP and all source/archive manifest checks. Both P1 queue rows remain OPEN because no package-local license/notice candidates were present and the legacy slash metadata has not been resolved.

## P0.85 selected target: fnv 1.0.7

The next selected LiveKit Windows P1 record is `fnv 1.0.7`. The generated queue category is `LEGACY_SEPARATOR_SOURCE_TEXT`, with raw license value `Apache-2.0 / MIT`, two package-local candidates, `LICENSE-APACHE` and `LICENSE-MIT`, and no native build signal. Their inventory SHA-256 values are `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` and `65fdb6c76cd61612070c066eec9ecdb30ee74fb27859d0d9af58b9f499fd0c3e`.

P0.85 is in progress on branch `audit/p0-85-fnv-1-0-7-archive-source-evidence`. It captures the exact archive against Cargo.lock, reads the published Cargo VCS commit/path, crosswalks every published source member to immutable Git source, and captures the actual archive license texts plus separate upstream context. The raw slash expression remains unresolved. Do not normalize it to SPDX `OR` without an authoritative grant interpretation. Keep the row P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN pending exact-head CI, artifact verification and human review.
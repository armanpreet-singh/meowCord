# meowCord Development Handoff

**Last reviewed:** 2026-12-15
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current task:** P0.82 paired Skia `0.157.0` crate archive, source/submodule and conditional native payload provenance. Scripts and workflow integration are committed on the active feature branch; exact-head CI and artifact review remain pending.
**Active branch:** `audit/p0-82-skia-0-157-0-crate-native-payload-evidence`.
**Branch base:** PR #99 merge commit `297ce2ed5667582046008abb2bb0173cf157aae1`.
**Last completed implementation task:** P0.81, spirv 0.4.0+sdk-1.4.341.0 archive and generated-source provenance evidence, merged through PR #98 as 4cfcfbc900a951a75e7512899de1bc506d66b968 on 2026-12-15 at 17:05:29 UTC.
**Latest verified mainline commit:** 297ce2ed5667582046008abb2bb0173cf157aae1.

## 1. Verified repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: main.
- Latest main: `297ce2ed5667582046008abb2bb0173cf157aae1`.
- PR [#99](https://github.com/armanpreet-singh/meowCord/pull/99), the P0.81 documentation reconciliation, merged as `297ce2ed5667582046008abb2bb0173cf157aae1`. Exact-head Inventory [49599559564](https://github.com/armanpreet-singh/meowCord/actions/runs/49599559564), LiveKit Windows [49599559790](https://github.com/armanpreet-singh/meowCord/actions/runs/49599559790), and MergeGuard [49599600420](https://github.com/armanpreet-singh/meowCord/actions/runs/49599600420) passed.
- P0.80 PR #97 merged as 346c56ba6f59534064c3ec3cf3e3442da4b10c6a.
- P0.81 PR [#98](https://github.com/armanpreet-singh/meowCord/pull/98) merged at 2026-12-15 17:05:29 UTC as 4cfcfbc900a951a75e7512899de1bc506d66b968.
- PR #98 exact-head Dependency License Inventory [49595473785](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473785) passed all 283 steps. This included P0.81 archive/source capture, SPDX validation, source-license verification, native-build footprint verification, package-review queue generation and queue tests.
- PR #98 exact-head LiveKit Windows Audio PoC [49595473800](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473800) passed. Release linking, WebRTC provenance collection and final native artifact uploads completed.
- MergeGuard [49595699749](https://github.com/armanpreet-singh/meowCord/actions/runs/49595699749) passed on the exact PR head. MergeGuard automatically merged PR #98 after the exact-head checks and mergeability gates succeeded.
- PR #98 exact-head dependency inventory artifact [16907146874](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473785/artifacts/16907146874) is 15,045,769 bytes with SHA-256 720ea57dd40fa6ee2aef8ffca62d772eea097d231af5acd0bfc744cf3a1044fd.
- The artifact ZIP digest matched GitHub's digest and ZIP integrity passed. All 15 archive-manifest and 39 source/context-manifest file entries matched their recorded byte sizes and SHA-256 values. The 41,285-byte spirv archive matched the exact Slint Cargo.lock checksum. All five published source members matched the pinned RSPIRV source by byte size, SHA-256 and Git blob SHA-1.
- The upstream evidence export recorded 34 files. It includes RSPIRV repository/generator context and the Khronos SPIRV-Headers LICENSE plus 16 unified1 grammar inputs, all pinned to submodule commit 04f10f650d514df88b76d25e83db360142c7b174.
- Post-merge main Dependency License Inventory run [49597827578](https://github.com/armanpreet-singh/meowCord/actions/runs/49597827578) passed all 283 steps on merge commit 4cfcfbc900a951a75e7512899de1bc506d66b968. Artifact [16907288658](https://github.com/armanpreet-singh/meowCord/actions/runs/49597827578/artifacts/16907288658), 15,045,769 bytes, SHA-256 aebd692c569db2ef877ab424cd48624167ef235cf5ff4c76de13bcce7a145951, was downloaded, digest-verified and ZIP-tested. The regenerated package-review queue contains 839/839 OPEN rows, and the P0.81 archive/source evidence remains present in the post-merge artifact.

## 2. Completed P0.80 and P0.81 work

P0.80 captured the exact objc-sys 0.3.5 registry archive, Slint Cargo.lock checksum, Cargo VCS commit/package path, direct MIT manifest and Objective-C native build/link source signals. The archive had zero package-local license/notice filename candidates; repository-root LICENSE.txt was retained separately as context. PR #97 merged as 346c56ba6f59534064c3ec3cf3e3442da4b10c6a. Its PR-head Inventory passed 282/282, LiveKit Windows and MergeGuard passed, and post-merge main Inventory passed 282/282 with LiveKit Windows passing.

P0.81 captured the exact slint-tokio / spirv 0.4.0+sdk-1.4.341.0 archive. The published archive SHA-256 matches the Cargo.lock checksum d9571ea910ebd84c86af4b3ed27f9dbdc6ad06f17c5f96146b2b671e2976744f. Its exact package manifest directly declares Apache-2.0. Cargo VCS metadata resolves to gfx-rs/rspirv tag rspirv-0.13.0, commit 8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4, package path spirv. All five published source members match that immutable source commit. The release's Khronos SPIRV-Headers submodule gitlink was verified against commit 04f10f650d514df88b76d25e83db360142c7b174; the Khronos license and 16 generator grammar inputs were captured separately from published crate members.

Both tasks are complete as engineering evidence capture only. Neither task closes any package-review row or grants redistribution approval.

## 3. P0.81 exact package identity

| Field | Verified value |
|---|---|
| Project | slint-tokio |
| Package | spirv |
| Version | 0.4.0+sdk-1.4.341.0 |
| Cargo.lock SHA-256 | d9571ea910ebd84c86af4b3ed27f9dbdc6ad06f17c5f96146b2b671e2976744f |
| Cargo license expression | Apache-2.0 |
| Upstream source | gfx-rs/rspirv |
| Release tag | rspirv-0.13.0 |
| Tag-resolved commit | 8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4 |
| Cargo package path | spirv |
| Khronos submodule | KhronosGroup/SPIRV-Headers |
| Khronos submodule commit | 04f10f650d514df88b76d25e83db360142c7b174 |

## 4. P0.82 current task

P0.82 is being implemented on `audit/p0-82-skia-0-157-0-crate-native-payload-evidence`, based on main commit `297ce2ed5667582046008abb2bb0173cf157aae1`.

Exact Slint lockfile identities:

| Package | Version | Cargo.lock SHA-256 | Direct manifest license |
|---|---:|---|---|
| `skia-bindings` | `0.157.0` | `3930c7f5e8d813364d74c3b17b227f3bb3a84504f93bb1f8c222d8fd5a7d9c6f` | MIT |
| `skia-safe` | `0.157.0` | `dc1c946dbc1a10b6b1ace7e368ea71f96c81448bbf55effcad0a9a3a392358eb` | MIT |

Both packages point to `rust-skia/rust-skia`; tag `0.157.0` resolves to `30669978c3f39a73e8a7ac74eead8d414eb1891d`. Cargo VCS metadata must crosswalk both package paths to that commit. The bindings package has `build.rs`, `links = "skia"`, default `binary-cache`, `embed-icudtl` and `pdf` features, and metadata `skia = "m157.2"`. The exact rust-skia tree pins `rust-skia/skia` at `6a8fe80eadfac737c12e64229a1b9530bc78f3d1`, tag `m157.2`.

The first archive capture confirmed one intentionally generated published file that is not in the upstream Git tree: `skia-bindings/bindings_docs.rs`. The pinned Rust-Skia `justfile` recipe `bindings-docs` builds the docs.rs feature set, then `publish-bindings-docs` copies the output to this path, runs `cargo publish -vv --no-verify --allow-dirty`, and removes the generated file. The pinned `skia-bindings/build.rs` requires it for docs.rs' network-isolated fake-bindings build. The file header identifies rust-bindgen 0.73.2; the observed crate member is 1,890,413 bytes with SHA-256 `13a3c68dfba1897b596cc592e52c1cf53393557a23aeb33ef7466cdd0799ee05`. Cargo VCS metadata records `dirty=true` for `skia-bindings`; `skia-safe` has no dirty field. The archive exporter records this generated member separately with its exact hash, generator version and dirty flag. The source exporter crosswalks every true upstream source member and separately verifies this generated artifact against the pinned publish recipe, rather than pretending it is a Git blob.

The rust-skia wrapper root LICENSE is MIT. The Skia source submodule root LICENSE is separate BSD-style material. The submodule `DEPS`, third-party README and selected license/provenance candidates are separate context, not evidence that every candidate is compiled or included in a binary. The binary-cache source uses a release asset key containing repository hash, target, features and a `static` token when CRT static is requested. The capture includes `binary_cache/binaries.rs` (key constructor), `binary_cache/git.rs` (revision helper), `build_support/cargo.rs` (target/CRT detection) and `build_support/features.rs` (feature-key encoding), all pinned to the Rust-Skia commit. The published `0.157.0` Windows x64 MSVC asset candidate is non-static; current meowCord `.cargo/config.toml` requests `+crt-static`. A regression fixture checks the static token before an optional debug token. Do not claim that the non-static candidate is the selected matching asset. No binary release archive bytes are downloaded by P0.82.

The current Slint PoC manifest continues to use `renderer-software` and does not enable `renderer-skia`. Treat this as a conditional dependency/native-build path, not current executable payload.

Added:
- Dual-package Cargo archive verification and positive/negative checksum fixtures.
- Generated `bindings_docs.rs` docs.rs artifact classification, archive hash and Cargo VCS dirty-state verification against the pinned `justfile` publish recipe and `build.rs` behavior.
- Pinned Rust-Skia package source crosswalk, submodule gitlink/tag check and selected Skia third-party source/notice capture.
- Skia binary release metadata inspection and explicit static-CRT mismatch capture.
- Evidence orchestrator, syntax guard and Dependency License Inventory workflow integration.
- Dedicated P0.82 evidence note and P0.17/roadmap/changelog/handoff updates.

**Validation state:** The first exact-head run verified both crate archives and fixtures but stopped when the generated `bindings_docs.rs` member was incorrectly treated as an upstream Git blob. The exporter and source validation have now been corrected to classify the intentional generated docs artifact separately and verify its pinned publish recipe; a fresh exact-head run and artifact inspection are pending. Do not mark the P0.17 rows complete. All 839 package-review rows remain OPEN; no legal clearance or redistribution approval is inferred.

## 5. Package-review and product acceptance boundaries

- The latest generated package-review queue contains 839 rows. All 839 remain OPEN.
- The P0.81 spirv row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN.
- Evidence capture is not legal advice, license compatibility approval, a license choice, or redistribution permission.
- P0.81 is evidence tooling only. No Cargo manifest, Cargo.lock or application runtime code was changed.
- No performance measurement is applicable to the evidence-only task.
- Physical Windows UI acceptance (P0.2), physical device/two-client voice acceptance (P0.3), combined validation (P0.4), native/WebRTC notice review and the Slint distribution-license decision remain open or blocked.

## 6. Exact next action

1. Run the exact-head Dependency License Inventory for the P0.82 branch. Fix all script parsing, archive fixture, source crosswalk, binary-release metadata or manifest integrity failures. Do not bypass a failed check.
2. Verify the two crate archives match the exact Slint Cargo.lock checksums and every published source file matches the pinned rust-skia commit by size, SHA-256 and Git blob SHA-1.
3. Verify the rust-skia gitlink and `m157.2` tag resolve to the same Skia commit. Review the Skia `DEPS`, third-party license candidates and binary release metadata. Preserve the static-CRT mismatch as an unresolved native payload selection issue.
4. Independently inspect the P0.82 workflow artifact, ZIP integrity, archive/source manifests and all 839 review queue statuses. Keep the two P0.17 Skia package rows OPEN pending human license and complete third-party notice review.
5. Open the P0.82 PR against `main` only after exact-head evidence is complete. Let MergeGuard perform its normal eligibility, exact-head checks and merge process. After merge, verify the main workflow and artifact before selecting another queue item.

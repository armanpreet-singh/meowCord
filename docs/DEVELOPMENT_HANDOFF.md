# meowCord Development Handoff

**Last reviewed:** 2026-12-19
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current task:** P0.92, shared `version_check 0.9.5` archive/source evidence, tracked in PR [#115](https://github.com/armanpreet-singh/meowCord/pull/115). The push workflow passed 10/10; its 15,554-byte crate, unsigned upstream VCS pin and complete 11-file source crosswalk are independently verified from artifact [17310568518](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719/artifacts/17310568518), SHA-256 `fd92be73180f459328fc74f4fa6eea58dff927c761c2f593a8fcd4510c9e08a7`. Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT rows remain OPEN with raw `MIT/Apache-2.0`. Exact PR-head dedicated evidence, Dependency License Inventory and LiveKit Windows checks are being triggered through the new workflow path filters. P0.83 remains blocked on the project-owner rights and distribution decision.
**Active branch:** `audit/p0-92-version-check-0-9-5-archive-source-evidence` (PR #115).
**Branch base:** latest verified main commit `c2c7c700811952c6e25635695e89196c90c24e88`, including post-P0.91 documentation PR #114.
**Last completed evidence task:** P0.91, `walkdir 2.5.1`, merged through PR #113 as `93266476202f6c712fab5e3a8f98c02b22c1a4b0`.
**Latest verified mainline commit:** `c2c7c700811952c6e25635695e89196c90c24e88` (PR #114 documentation reconciliation).

**P0.91 exact-head validation:** dedicated archive/source [50487864343](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864343) passed 10/10; Dependency License Inventory [50487864386](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864386) passed 294/294; LiveKit Windows MSVC [50487864371](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864371) passed 31/31; MergeGuard merged PR #113.
**P0.91 post-merge inventory artifact:** [17309504887](https://github.com/armanpreet-singh/meowCord/actions/runs/50489179215/artifacts/17309504887), 18,444,595 bytes, SHA-256 `cb1c4c4716fbb5a465b085ccae134ce49945aab1d2e6a4fd923a0da39e60008e`; independently downloaded, digest-verified and ZIP-tested.
**P0.90 exact-head CI:** Dependency License Inventory [50475703071](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703071) passed 294/294; LiveKit Windows MSVC [50475703082](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703082) passed 31/31; dedicated archive/source workflow [50475703117](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703117) passed; MergeGuard [50475703143](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703143) passed and merged PR #111.
**P0.90 inventory artifact:** [17304639503](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703071/artifacts/17304639503), 18,444,586 bytes, SHA-256 `92c7dbee8d02c00c04ff55d698726810ff28e5d985c438710a5e2b4687e7aeea`; downloaded, digest-verified against GitHub metadata and ZIP-tested.
**P0.90 dedicated artifact:** [17304578986](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703117/artifacts/17304578986), 54,166 bytes, SHA-256 `f13f15ef7d012622488c7e69d11994e1175169fa61936a09f747e217ba535480`; independently downloaded, digest-verified and ZIP-tested.
**P0.82 exact-head CI:** Dependency License Inventory [49948661960](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960), LiveKit Windows [49948662043](https://github.com/armanpreet-singh/meowCord/actions/runs/49948662043), and MergeGuard [49948661975](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661975) all passed.
**P0.82 artifact:** [17068541970](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960/artifacts/17068541970), 18,211,781 bytes, SHA-256 `1538249e6cad8ea98152b5203dc3e0dcbba10f3edb150f9c9a720f90577afa5a`; independently digest, ZIP, archive/source manifest and source-crosswalk checks passed.

## 1. Verified repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: main.
- Latest main: `93266476202f6c712fab5e3a8f98c02b22c1a4b0` (P0.91 merge commit).
- PR [#101](https://github.com/armanpreet-singh/meowCord/pull/101) reconciled the post-P0.82 roadmap, source review and handoff; it merged as `1aff2a06c855ff1cde14c264e2bebae0910a1b81` after exact-head Inventory, LiveKit Windows and MergeGuard all passed.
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

## 4. P0.82 completed evidence checkpoint

P0.82 captured the paired Slint dependencies `skia-bindings 0.157.0` and `skia-safe 0.157.0`. PR [#100](https://github.com/armanpreet-singh/meowCord/pull/100) merged as `298ed969d71bb7b161b333f148120fe4bf3e2051`.

Both published crate archives match their exact Cargo.lock SHA-256 values. The Rust-Skia source tag resolves to commit `30669978c3f39a73e8a7ac74eead8d414eb1891d`; all 373 published upstream source-member crosswalk rows match the pinned Git source. The Skia source submodule is pinned to `6a8fe80eadfac737c12e64229a1b9530bc78f3d1`. The generated `bindings_docs.rs` member is separately identified as a rust-bindgen 0.73.2 publish artifact, not a missing upstream Git blob.

Exact-head Dependency License Inventory [49948661960](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960), LiveKit Windows MSVC [49948662043](https://github.com/armanpreet-singh/meowCord/actions/runs/49948662043), and MergeGuard [49948661975](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661975) passed. Artifact [17068541970](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960/artifacts/17068541970) is 18,211,781 bytes with SHA-256 `1538249e6cad8ea98152b5203dc3e0dcbba10f3edb150f9c9a720f90577afa5a`. Independent checks confirmed the GitHub digest, ZIP integrity, both crate checksums, all 422 Skia archive/source manifest records and all 373 source crosswalk rows.

P0.82 does **not** download or hash the Skia binary release payload itself. It records release metadata and the static-CRT mismatch. The current PoC selects `renderer-software`; no claim is made that Skia belongs to the current executable. Both Skia P0.17 rows remain P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN. The 839-row generated queue remains OPEN in full. This evidence is not legal clearance or redistribution approval.
## 5. P0.84 completed evidence checkpoint

P0.84 captured the exact `from_variants 1.0.2` and `from_variants_impl 1.0.2` crates.io archives for the LiveKit Windows project. PR [#102](https://github.com/armanpreet-singh/meowCord/pull/102) merged as `4f70f227c0c04012a58ae07fe0c73dc83ca8b2fa`.

The archives are 4,357 and 3,745 bytes respectively and match their Cargo.lock SHA-256 values. Their Cargo VCS metadata identifies upstream commit `5ced1950ed3f5bc01b10cf8c036588ac4b02558a`, with package paths repository-root and `from_variants_impl`. All 16 published source files match the pinned source by byte size, SHA-256 and Git blob SHA-1; the 21-row crosswalk also classifies five generated Cargo metadata members separately. The source evidence manifest contains 25 records, and the source-license probe contains 33 paths. Five non-license context files were found (README and Cargo manifests); no probed LICENSE/COPYING/NOTICE/AUTHORS file exists at the pinned root or package paths. Neither crate archive contains a package-local license/notice candidate.

Exact-head Inventory [49954835950](https://github.com/armanpreet-singh/meowCord/actions/runs/49954835950), LiveKit Windows [49954836102](https://github.com/armanpreet-singh/meowCord/actions/runs/49954836102), and MergeGuard [49956209225](https://github.com/armanpreet-singh/meowCord/actions/runs/49956209225) passed. PR artifact [17071501810](https://github.com/armanpreet-singh/meowCord/actions/runs/49954835950/artifacts/17071501810), 18,266,080 bytes, SHA-256 `1ec1b45de747dcb7635b4f7558d7bb962e3223df609a5a61aec3ecb20cc3c746`, passed independent digest, ZIP, archive, crosswalk and source-manifest checks. Both queue rows remain `P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN`; the original `MIT/Apache-2.0` expression is unchanged. Post-merge main Inventory [49956080804](https://github.com/armanpreet-singh/meowCord/actions/runs/49956080804) passed all 288 steps. Post-merge artifact [17073050008](https://github.com/armanpreet-singh/meowCord/actions/runs/49956080804/artifacts/17073050008), SHA-256 `530d96f1b38cc76f525d4228faab9d15ca07fde14d04a2e05bdd502c53a300f4`, passed independent digest/ZIP and P0.84 evidence checks.

## 6. Package-review and product acceptance boundaries

- The latest generated package-review queue contains 839 rows. All 839 remain OPEN.
- The P0.81 spirv row and both P0.82 Skia rows remain P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN.
- Evidence capture is not legal advice, license compatibility approval, a license choice, or redistribution permission.
- P0.82 is evidence tooling only. No Cargo manifest, Cargo.lock or application runtime code was changed.
- No performance measurement is applicable to the evidence-only task.
- Physical Windows UI acceptance (P0.2), physical device/two-client voice acceptance (P0.3), combined validation (P0.4), native/WebRTC notice review and the Slint distribution-license decision remain open or blocked.

## 7. P0.85 post-merge verification

PR [#103](https://github.com/armanpreet-singh/meowCord/pull/103) merged on 2026-12-17 as `e82e319c0bdafb55a235d6917bdd6cf9d7a3998f`.

- Post-merge Dependency License Inventory [49960614772](https://github.com/armanpreet-singh/meowCord/actions/runs/49960614772) passed all 288 steps on the merge commit. The P0.85 focused script fixtures and exact archive/source capture both passed.
- Artifact [17074011898](https://github.com/armanpreet-singh/meowCord/actions/runs/49960614772/artifacts/17074011898), 18,324,340 bytes, declares SHA-256 `2b112bcc7b16324a5a4c77f094709209a9dec4a9683798c696818137179c75d7`. It was downloaded; the local SHA-256 matched GitHub's digest and ZIP integrity passed.
- The `fnv 1.0.7` archive is 11,266 bytes and its SHA-256 exactly matches LiveKit Cargo.lock: `3f9eec918d3f24069decb9af1554cad7c880e2da24a9afd88aca000531ab82c1`.
- Archive Cargo VCS metadata pins `servo/rust-fnv@4b4784ebfd3332dc61f0640764d6f1140e03a9ab`; the package path is the repository root. All six non-generated source members match by size, SHA-256 and Git blob SHA-1; generated Cargo metadata is explicitly classified separately.
- Both package-local license texts are preserved: `LICENSE-APACHE` (10,847 bytes, SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`) and `LICENSE-MIT` (1,056 bytes, SHA-256 `65fdb6c76cd61612070c066eec9ecdb30ee74fb27859d0d9af58b9f499fd0c3e`). Upstream root LICENSE files are separately captured as context; LICENSE, LICENSE.txt, COPYING and NOTICE absence probes are retained.
- The original `Apache-2.0 / MIT` string remains `UNRESOLVED_LEGACY_SLASH`. The P1 row remains OPEN pending human review. No SPDX OR rewrite or redistribution approval is inferred.
- MergeGuard post-merge runs [49960827705](https://github.com/armanpreet-singh/meowCord/actions/runs/49960827705) and [49961669836](https://github.com/armanpreet-singh/meowCord/actions/runs/49961669836) succeeded. No post-merge LiveKit Windows run exists for this SHA in the inspected Actions run set; do not claim a post-merge LiveKit result.

## 8. P0.86 post-merge verification

PR [#105](https://github.com/armanpreet-singh/meowCord/pull/105) merged as `a3ea480dbfb0504a6e322f1cc838f7a54fb387f6`.

- Exact-head Dependency License Inventory [50273220946](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220946), LiveKit Windows MSVC [50273220987](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220987), and MergeGuard [50273220966](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220966) passed.
- Artifact [17216687651](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220946/artifacts/17216687651), 18,377,871 bytes, SHA-256 `3127992735b1acc061d56f0063c04de30da3be1967758acaec9df6d5932a2b23`, was downloaded; the local digest matched GitHub's artifact digest and ZIP integrity passed.
- The 10,555-byte `cesu8 1.1.0` archive matches its exact LiveKit Cargo.lock SHA-256. All seven published archive files crosswalk to `emk/cesu8-rs@f18962a9de5189f21600b7ff2898845157df4447` by byte size, SHA-256 and Git blob SHA-1. The `COPYRIGHT-RUST.txt` file hash matches the existing package-evidence candidate.
- The archive lacks `.cargo_vcs_info.json` and `Cargo.toml.orig`; the exporter records those absences and sources identity from the complete seven-file crosswalk instead. No archive metadata is invented.
- Raw Cargo metadata `Apache-2.0/MIT` remains unresolved, and the P1 queue row remains OPEN. Evidence capture is not license selection or redistribution approval.

## 9. P0.87 post-merge verification

PR [#106](https://github.com/armanpreet-singh/meowCord/pull/106) merged on 2026-12-18 as `369ad12e0bb058254166593496514c0dbcff6a73`.

- Exact-head Dependency License Inventory [50282338669](https://github.com/armanpreet-singh/meowCord/actions/runs/50282338669) passed 294/294, LiveKit Windows MSVC [50282338663](https://github.com/armanpreet-singh/meowCord/actions/runs/50282338663) passed 31/31, and MergeGuard [50282352040](https://github.com/armanpreet-singh/meowCord/actions/runs/50282352040) succeeded after exact-head checks completed.
- PR Inventory artifact [17220784304](https://github.com/armanpreet-singh/meowCord/actions/runs/50282338669/artifacts/17220784304), 18,444,586 bytes, SHA-256 `ff4886eabfc254d5b75ffd9ab1a97b583df84caa6155d6ec4460d0e0defc7ce7`, was downloaded; its digest matched GitHub and ZIP integrity passed. The 13,138-byte archive matches the LiveKit Cargo.lock checksum. All eleven package-member rows were recorded; the ten original files match pinned upstream commit `e1d4843b7c19e3ce1ecbae92255223de31b36d3b` by size, SHA-256 and Git blob SHA-1. The archive lacks `.cargo_vcs_info.json`, and the exporter records that absence.
- The two package-local license files are preserved. The pinned README refers to the terms of both licenses; it does not establish an either-at-option grant. Keep raw Cargo value `MIT/Apache-2.0` unresolved and the P1 row OPEN.
- Post-merge main Dependency License Inventory [50284115173](https://github.com/armanpreet-singh/meowCord/actions/runs/50284115173) passed all 294 listed steps on the merge commit. Artifact [17222255833](https://github.com/armanpreet-singh/meowCord/actions/runs/50284115173/artifacts/17222255833), 18,444,586 bytes, SHA-256 `340cd1bc40d2bc6a7ecc537742a7262c7a7f7b1fc8f52d5c3af8114c52e44164`, was downloaded and independently digest/ZIP verified.

## 10. P0.88 post-merge verification

PR [#107](https://github.com/armanpreet-singh/meowCord/pull/107) merged on 2026-12-18 as `1ff814cd6a6703460908b761d9364a2f04310cb5`.

- Exact-head Dependency License Inventory [50287515397](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515397) passed 294/294, LiveKit Windows MSVC [50287515391](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515391) passed 31/31, dedicated P0.88 archive/source workflow [50287515486](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515486) passed 9/9, and MergeGuard [50287515393](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515393) merged.
- Dedicated artifact [17222831584](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515486/artifacts/17222831584), 23,809 bytes, SHA-256 `6810460a1b37503ac6225e30aee122577c7a9c116672982649d717896c53453f`, was downloaded; local digest matched GitHub and ZIP integrity passed. The 3,492-byte `ident_case 1.0.1` archive matches Cargo.lock, VCS JSON pins `bf0d863e3006b40a0d923a81d7b2dd2db1136c2c`, and all seven original files crosswalk by size, SHA-256 and Git blob SHA-1.
- The package has one MIT-only `LICENSE` while the manifest retains `MIT/Apache-2.0` and README gives no Apache clarification. Preserve the legacy slash and keep P1/OPEN.
- Post-merge main Inventory [50289189360](https://github.com/armanpreet-singh/meowCord/actions/runs/50289189360) passed all 294 steps on the merge commit. Artifact [17221844302](https://github.com/armanpreet-singh/meowCord/actions/runs/50289189360/artifacts/17221844302), 18,444,578 bytes, SHA-256 `1f68a1a2ff4f5da66a4a7480d10815782e0436a5bb52743636572f4e4d48f688`, was downloaded and independently digest/ZIP verified.

## 11. P0.89 implementation scope (completed by PR #109)

P0.89 targets LiveKit Windows `jni 0.21.1`, Cargo.lock SHA-256 `1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97`. The queue classifies it as `P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN`. Existing package-local candidate hashes are `LICENSE-APACHE` = `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` and `LICENSE-MIT` = `fea1d5bf3dd71605ce5d7d2ff695c1837e914c77195e523a86b5391716477960`.

The pinned upstream is `jni-rs/jni-rs`, tag `v0.21.1`, signed commit `09a5911358ffa846b5c85451c050a0e64669e863` (2023-03-15), tree `7c6f930d18fc412776527d013016cdd8973d3548`. The pinned manifest preserves the raw `MIT/Apache-2.0` value. Both root license files are present, and the README explicitly offers either license at the recipient's option. P0.89 keeps the old `jni 0.21.1` separate from P0.31's already captured `jni 0.22.4` and does not change that earlier tooling.

The P0.89 archive exporter verifies the exact Cargo.lock checksum, validates archive paths/types/reparse points, verifies both manifests and preserves both license texts. The source exporter requires Cargo VCS metadata to pin the signed tag/root path and crosswalks every non-generated published member to the immutable Git tree by byte size, SHA-256 and Git blob SHA-1. Focused positive/negative fixtures cover checksum drift, raw-license drift, missing license candidate and VCS-metadata absence handling. The dedicated Windows workflow, archive capture and source crosswalk were completed by PR #109. Exact-head dedicated workflow, Dependency License Inventory, LiveKit Windows MSVC and MergeGuard all passed; see section 12 for merge and artifact metadata.

Keep the historical Cargo value `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`. The README's either-at-option wording and dual upstream files are evidence for human review, not an automatic metadata rewrite or legal clearance. P0.83 remains blocked pending the project-owner rights/distribution decision; physical Windows UI P0.2 and two-client voice P0.3 acceptance remain outstanding.


## 12. P0.89 post-merge reconciliation (2026-12-19)

PR [#109](https://github.com/armanpreet-singh/meowCord/pull/109) completed P0.89 and merged to `main` on 2026-12-18 as merge commit `fd8aec07d2e54c3902d55952ea10a89766098aa9`. The PR head was `be4e735ad13cf49209635d585d9f4f521fee2efe`; its first parent is P0.88 merge commit `1ff814cd6a6703460908b761d9364a2f04310cb5`. The exact `main` ref was rechecked and points to `fd8aec07d2e54c3902d55952ea10a89766098aa9`.

Exact-head validation for PR #109:
- Dedicated P0.89 JNI archive/source workflow [50291831912](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831912): successful. The job completed script syntax/fixture checks, archive/source capture and artifact upload.
- Dependency License Inventory [50291831747](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831747): successful; 294 steps completed, including JNI archive and source evidence capture.
- LiveKit Windows MSVC [50291831850](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831850): successful; the Windows validation job completed all 31 steps.
- MergeGuard [50291831871](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831871): successful; the dedicated merge job completed and PR #109 merged.

GitHub artifact metadata reports dedicated evidence artifact [17224611017](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831912/artifacts/17224611017), 441,379 bytes, SHA-256 `69fe256e9f0163d8f4b8a2fd17d86fed112d769193725f59b1117b5669449f81`; Inventory artifact [17224506978](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831747/artifacts/17224506978), 18,444,581 bytes, SHA-256 `98456e757f48bcd0f1ea718081a828a6d5bf49ceef46ae534a41f5d38b75a6b4`. Artifact metadata and availability were inspected; the ZIPs were not downloaded and independently rehashed in this session. Do not describe them as independently reverified here.

P0.89 implementation captures the exact `jni 0.21.1` crates.io archive, requires Cargo VCS metadata to pin `jni-rs/jni-rs@09a5911358ffa846b5c85451c050a0e64669e863` at repository root, preserves both package-local license files, and crosswalks original published source files by size, SHA-256 and Git blob SHA-1. The package-review row remains P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. Preserve raw `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`; no legal clearance or redistribution approval is inferred.

### Current checkpoint after P0.89
- Current phase: Phase 0, Windows technical validation, dependency provenance and merge-governance hardening.
- Last completed task: P0.89, PR #109, merge `fd8aec07d2e54c3902d55952ea10a89766098aa9`.
- In-progress task: none recorded as started after P0.89.
- Next task: finish P0.90 exact-head Windows validation and artifact inspection for `same-file 1.0.6`, fix any failures, and update the evidence note, roadmap and handoff with only verified results. Both P1 rows remain OPEN.
- Active branch: `main` at `fd8aec07d2e54c3902d55952ea10a89766098aa9`. Create a dedicated P0.90 branch from this exact SHA after choosing the queue row.
- P0.89 changed files: `.github/workflows/p0-89-jni-0211-evidence.yml`, `CHANGELOG.md`, `ROADMAP.md`, `docs/DEPENDENCY_LICENSE_AUDIT.md`, `docs/DEVELOPMENT_HANDOFF.md`, P0.88/P0.89 evidence notes and five P0.89 PowerShell scripts.
- Known issues: 839 package-review rows remain OPEN; P0.83 remains blocked on the owner rights/distribution decision; physical Windows UI P0.2 and two-client voice P0.3 acceptance remain unverified; combined P0.4 remains gated on them.
- Performance measurements: not applicable to P0.89 evidence tooling.
- Documentation changes from PR #109 are merged. This post-merge reconciliation updates the stale P0.89 state and records exact workflow results and the next action.


## 13. P0.90 implementation continuation (2026-12-19)

The recovered P0.90 branch already contained four commits from 2026-12-18:
- abde4d900516c67fd9ad59bceb558410541ddd67 - archive evidence exporter.
- 0c32e67c0c151cf5714d483a5160d09c4668221e - pinned source crosswalk.
- 035a0a696a2cf4d43c80792ac89397766b0de7ed - evidence orchestration.
- 93f3d18ce59d09921cd525c29f68fec0cae11ad5 - archive fixtures.

The original archive exporter was incomplete and not executable: its license-candidate regex was unterminated, a duplicate fragment from unrelated license-candidate logic remained, and the repository URL/source slug disagreed with the actual published manifest and the source crosswalk. These defects were corrected. The exporter now uses https://github.com/BurntSushi/same-file and verifies one locked archive checksum independently against both livekit-windows and slint-tokio, recording two project lock rows.

The fixture suite now covers both positive lockfile matches, primary and secondary lock checksum drift, raw-license drift, missing UNLICENSE, and VCS metadata absence. A script wrapper performs PowerShell parser checks before running fixtures. The dedicated Windows workflow fetches both locked dependency sets, runs the fixtures, captures the archive and source crosswalk, and uploads the evidence artifact.

Exact-head dedicated Windows workflow [50475175455](https://github.com/armanpreet-singh/meowCord/actions/runs/50475175455) passed on commit edc128772a192b76de42d969c35e1139912921f0. Both Cargo fetches, PowerShell parser checks, positive/negative fixtures, archive/source capture and artifact upload completed successfully. Artifact [17304053771](https://github.com/armanpreet-singh/meowCord/actions/runs/50475175455/artifacts/17304053771) is 54,166 bytes, SHA-256 232ad1979690ff4261de035dff2cd08f79c99de0d1186c63e3b35f1c26b1f678; it was downloaded and independently ZIP/hash verified. The crate checksum matches both lockfiles; all 13 non-generated files crosswalk, with 3 generated metadata rows; all 22 evidence manifest file entries were independently verified. PR exact-head checks remain pending.

### P0.90 pre-merge checkpoint (historical; superseded by Section 14)

- Last completed task: P0.89, merged through PR #109 as fd8aec07d2e54c3902d55952ea10a89766098aa9.
- In-progress task: P0.90, shared same-file 1.0.6 archive/source evidence across both Windows PoCs.
- Next action: open the P0.90 PR from the existing branch, let MergeGuard bring it forward to current main commit 33f6a30422b639fdaacb20d1b6f38ad521cf5c0d, then verify all exact-head PR workflows before recording merge completion.
- Active branch: audit/p0-90-same-file-1-0-6-archive-source-evidence, currently based on P0.89 merge fd8aec07d2e54c3902d55952ea10a89766098aa9.
- Main has advanced to 33f6a30422b639fdaacb20d1b6f38ad521cf5c0d through PR #110. Bring this feature branch forward before opening/merging the P0.90 PR. Do not reset, delete or recreate the existing branch.
- Changed implementation files: four original P0.90 scripts, the archive/source corrections, script-validation wrapper and .github/workflows/p0-90-same-file-evidence.yml.
- Current tests: dedicated Windows workflow [50475175455](https://github.com/armanpreet-singh/meowCord/actions/runs/50475175455) passed; artifact [17304053771](https://github.com/armanpreet-singh/meowCord/actions/runs/50475175455/artifacts/17304053771) independently verified. PR exact-head checks still pending. Local PowerShell execution is unavailable in this environment.
- License boundary: preserve Unlicense/MIT as unresolved; keep both P1 queue rows OPEN. No license decision or redistribution approval is inferred.
- Known issues remain: 839 package-review rows OPEN, P0.83 owner decision blocked, physical Windows UI P0.2 and two-client voice P0.3 acceptance unverified, P0.4 gated on those acceptances.
- Performance measurements: not applicable to archive/source evidence tooling.


## 14. P0.90 post-merge reconciliation and initial P0.91 selection (historical; superseded by Sections 15-16)

PR [#111](https://github.com/armanpreet-singh/meowCord/pull/111) completed P0.90 and merged to `main` at 2026-12-19 10:32:58 UTC as `09c5f6b1bef0a31621131aa7bf73ace930b6ec90`. The merged PR head was `9a9d8764e02f528112e396bff08a93ef0f6ccee6`; the exact `main` ref was verified at the merge commit. PR #108 was closed as superseded by merged PR #109; no duplicate changes were merged from #108.

Exact-head validation for PR #111:
- Dedicated P0.90 archive/source workflow [50475703117](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703117): successful on the exact PR head.
- Dependency License Inventory [50475703071](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703071): successful; all 294 steps completed.
- LiveKit Windows MSVC [50475703082](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703082): successful; all 31 steps completed.
- MergeGuard [50475703143](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703143): successful and merged PR #111. Exact-head check runs all completed successfully; CodeRabbit was skipped under the repository's manual-review policy.

The exact same-file artifact [17304578986](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703117/artifacts/17304578986) is 54,166 bytes with SHA-256 `f13f15ef7d012622488c7e69d11994e1175169fa61936a09f747e217ba535480`. It was downloaded and independently verified. The 10,183-byte crate matches both project lockfiles, all archive entries are regular files, Cargo VCS metadata pins `BurntSushi/same-file@5799cd323b8eefd17a089c950dac113f66c89c9e`, and all 13 original source members crosswalk by byte size, SHA-256 and Git blob SHA-1. All 22 evidence-manifest entries matched recorded sizes and hashes.

The P0.90 PR-head inventory artifact [17304639503](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703071/artifacts/17304639503) is 18,444,586 bytes with SHA-256 `92c7dbee8d02c00c04ff55d698726810ff28e5d985c438710a5e2b4687e7aeea`. It was downloaded, matched GitHub's digest and passed ZIP integrity testing. Its generated package-review queue has 839 rows; all remain OPEN. Evidence capture does not close a package-review row or authorize distribution.

### P0.91 queue selection at the P0.90 checkpoint (historical)

P0.91 implements the shared `walkdir 2.5.1` evidence task for `livekit-windows` and `slint-tokio`. Both Cargo.lock records use SHA-256 `b42e295b7452c4604982280d8586001fcad9b8b201cac67bca9771e7a7475403`. The generated queue records both as P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN with raw Cargo value `Unlicense/MIT`. Candidate files are `COPYING` (SHA-256 `01c266bced4a434da0051174d6bee16a4c82cf634e2679b6155d40d75012390f`), `LICENSE-MIT` (SHA-256 `0f96a83840e146e43c0ec96a22ec1f392e0680e6c1226e6f3ba87e0740af850f`) and `UNLICENSE` (SHA-256 `7e12e5df4bae12cb21581ba157ced20e1986a0508dd10d0e8a4ab9a4cf94e85c`). No native build signal is recorded. Published manifest and Cargo VCS metadata pin `BurntSushi/walkdir@c00aa730c3e58ebe9677052c5f123f80d53fc9ff`, the GitHub-verified signed tag `2.5.1`, with an empty `path_in_vcs` (repository root). The 25,486-byte published archive matches both lockfiles; all 18 original source members crosswalk by size, SHA-256 and Git blob SHA-1. Preserve the raw slash expression; do not infer an SPDX choice or close either human-review row.

### Current checkpoint
- P0.90 completed through PR #111, merge commit `09c5f6b1bef0a31621131aa7bf73ace930b6ec90`; PR #112 documentation reconciliation merged as `76c8896b3a421eeb1456ccaf1cf47ec7f71cb41b`.
- P0.91 completed through PR #113, merge commit `93266476202f6c712fab5e3a8f98c02b22c1a4b0`; `main` was verified at this exact SHA.
- Exact PR-head P0.91 archive/source workflow [50487864343](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864343) passed 10/10; Dependency License Inventory [50487864386](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864386) passed 294/294; LiveKit Windows MSVC [50487864371](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864371) passed 31/31; MergeGuard merged PR #113.
- PR-head artifact [17309522128](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864343/artifacts/17309522128), 106,842 bytes, SHA-256 `9ab4f5e431bf5b55bcfcf06f9e3f6d739767f28a8aa6aac3c0a9b569ace4e545`, was downloaded, digest-verified and ZIP-tested. It records the 25,486-byte crate, two lockfile matches, 18 original source crosswalk rows, three generated metadata rows and 27 verified source-manifest entries.
- Post-merge mainline Dependency License Inventory [50489179215](https://github.com/armanpreet-singh/meowCord/actions/runs/50489179215) passed 294/294. Artifact [17309504887](https://github.com/armanpreet-singh/meowCord/actions/runs/50489179215/artifacts/17309504887), 18,444,595 bytes, SHA-256 `cb1c4c4716fbb5a465b085ccae134ce49945aab1d2e6a4fd923a0da39e60008e`, was independently downloaded, digest-verified and ZIP-tested. Its regenerated queue still contains 839 OPEN rows.
- Current documentation branch: `docs/p0-91-post-merge-reconciliation`. The next feature task is P0.92, shared `version_check 0.9.5`; start its implementation branch from the latest verified `main` after this docs PR merges.
- Known issues remain: all 839 package-review rows OPEN; P0.83 owner decision blocked; physical Windows UI P0.2 and two-client voice P0.3 acceptance unverified; combined P0.4 gated on those acceptances.
- Performance measurements: not applicable to archive/source evidence tooling.


## 15. P0.91 implementation and evidence checkpoint (historical pre-merge record)

PR [#113](https://github.com/armanpreet-singh/meowCord/pull/113) implements archive/source evidence for shared `walkdir 2.5.1`. Its dedicated Windows workflow passed all 10 steps on push [50487074183](https://github.com/armanpreet-singh/meowCord/actions/runs/50487074183) and exact PR head [50487079009](https://github.com/armanpreet-singh/meowCord/actions/runs/50487079009). MergeGuard's initial PR event [50487079027](https://github.com/armanpreet-singh/meowCord/actions/runs/50487079027) passed its own three-step gate but correctly did not merge while broader exact-head checks and branch synchronization were incomplete.

The PR-head artifact [17308344863](https://github.com/armanpreet-singh/meowCord/actions/runs/50487079009/artifacts/17308344863), 106,842 bytes, SHA-256 `504987ceb1e478e49b1994db91042196ca91d2b2eac6444646ced26a43ceffdb`, was downloaded, matched GitHub's artifact digest and passed ZIP integrity testing. The 25,486-byte crate matches both lockfile checksums. The archive contains 21 regular-file/directory entries. Cargo VCS metadata pins the root package to signed tag `2.5.1`, commit `c00aa730c3e58ebe9677052c5f123f80d53fc9ff`. The 21-row crosswalk contains 18 original source matches verified by byte size, SHA-256 and Git blob SHA-1, plus three generated Cargo metadata rows. All three package-local license candidates match their regenerated inventory hashes; all 27 evidence-manifest entries match recorded size and hash. Push artifact [17309436518](https://github.com/armanpreet-singh/meowCord/actions/runs/50486579867/artifacts/17309436518), 106,842 bytes, SHA-256 `c1e1a78c08da26c0bfc07459127eeb111ae0f22b1648c088764b98520cc7bb4a`, also passed independent digest and ZIP verification.

PR #113 was opened against main commit `09c5f6b1bef0a31621131aa7bf73ace930b6ec90`. Documentation PR #112 has since merged as `76c8896b3a421eeb1456ccaf1cf47ec7f71cb41b`; PR #113 must incorporate this mainline change, then obtain fresh dedicated P0.91, Dependency License Inventory and LiveKit Windows exact-head successes. MergeGuard will perform the safe branch update and merge decision; no manual merge bypass is permitted.

Preserve raw Cargo value `Unlicense/MIT` as `UNRESOLVED_LEGACY_SLASH`. Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT package-review rows remain OPEN. Evidence capture does not make a license selection, approve distribution or close human review.


## 16. P0.91 post-merge checkpoint and P0.92 selection (2026-12-19)

PR [#113](https://github.com/armanpreet-singh/meowCord/pull/113) merged on 2026-12-19 at 12:47:06 UTC as `93266476202f6c712fab5e3a8f98c02b22c1a4b0`. The merge was performed by the dedicated MergeGuard bot `FunctionFox-star`; `main` was verified at the exact merge commit. The synchronized final PR head was `0b3c585021d474a648a330dddd2287a50963196c`.

Exact-head PR #113 validations all passed:
- P0.91 dedicated Windows evidence [50487864343](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864343): 10/10.
- Dependency License Inventory [50487864386](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864386): 294/294.
- LiveKit Windows MSVC [50487864371](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864371): 31/31.
- MergeGuard [50488281204](https://github.com/armanpreet-singh/meowCord/actions/runs/50488281204): successful; final merge confirmed in the PR record.

The exact PR-head P0.91 artifact [17309522128](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864343/artifacts/17309522128), 106,842 bytes, SHA-256 `9ab4f5e431bf5b55bcfcf06f9e3f6d739767f28a8aa6aac3c0a9b569ace4e545`, was downloaded and independently digest/ZIP verified. It confirms the 25,486-byte crate matches both Cargo.lock entries, with 21 regular file/directory entries, 18 original source members crosswalked by size/SHA-256/Git blob SHA-1, three generated Cargo metadata entries classified separately, three candidate license file hashes matching queue inventory, and all 27 evidence-manifest entries matching recorded hashes/sizes.

Post-merge main Inventory [50489179215](https://github.com/armanpreet-singh/meowCord/actions/runs/50489179215) passed 294/294. Its 18,444,595-byte artifact [17309504887](https://github.com/armanpreet-singh/meowCord/actions/runs/50489179215/artifacts/17309504887), SHA-256 `cb1c4c4716fbb5a465b085ccae134ce49945aab1d2e6a4fd923a0da39e60008e`, was independently downloaded, matched GitHub metadata and passed ZIP integrity. The refreshed review queue remains 839 rows, all OPEN.

### P0.92 selected queue item

The next bounded candidate is `version_check 0.9.5`, shared by both Windows PoCs. Both Cargo.lock entries use SHA-256 `0b928f33d975fc6ad9f86c8f283853ad26bdd5b10b7f1542aa2fa15e2289105a`. The refreshed queue records both as P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN with raw Cargo expression `MIT/Apache-2.0`. Both inventory records contain package-local `LICENSE-APACHE` and `LICENSE-MIT` candidates, with SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` and `b7e650f3fce5c53249d1cdc608b54df156a97edd636cf9d23498d0cfe7aec63e`, respectively. No native build signal is recorded.

The published manifest identifies `https://github.com/SergioBenitez/version_check`. The upstream tag ref `v0.9.5` points directly to commit `d77ef9f27cc336719b2d839d09ee6635dd22f758` (dated 2024-07-25); GitHub reports the commit as unsigned. The root manifest declares package `version_check 0.9.5`, repository URL above and raw `MIT/Apache-2.0`; it contains both license files and the README's either-at-recipient-option wording. The exact crates.io archive's own Cargo VCS metadata and complete source crosswalk are not yet verified. Record the unsigned tag status accurately; do not upgrade it to a signed-commit claim. Preserve raw `MIT/Apache-2.0` and keep both P1 rows OPEN pending evidence and human review.

### Current checkpoint
- Last completed task: P0.91, PR #113, merge commit `93266476202f6c712fab5e3a8f98c02b22c1a4b0`.
- Latest verified main: `93266476202f6c712fab5e3a8f98c02b22c1a4b0`.
- Current documentation branch: `docs/p0-91-post-merge-reconciliation`.
- Next implementation task: P0.92, shared `version_check 0.9.5` archive and pinned-source evidence. The upstream v0.9.5 tag resolves to unsigned commit `d77ef9f27cc336719b2d839d09ee6635dd22f758`.
- All 839 package-review rows remain OPEN. P0.83 owner decision remains blocked. Physical Windows UI P0.2 and two-client voice P0.3 acceptance remain unverified; P0.4 is gated on them.


## 17. P0.92 push evidence and PR validation checkpoint (2026-12-19)

PR [#115](https://github.com/armanpreet-singh/meowCord/pull/115) implements exact archive and pinned-source evidence for shared `version_check 0.9.5`. Feature branch `audit/p0-92-version-check-0-9-5-archive-source-evidence` is synchronized with main commit `c2c7c700811952c6e25635695e89196c90c24e88` through a two-parent merge commit. The current branch head is `4c31025d8ba9c3417858b96e5144768a899286a8`.

The dedicated Windows push workflow [50491258719](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719) passed all 10 steps. Artifact [17310568518](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719/artifacts/17310568518), 77,068 bytes, SHA-256 `fd92be73180f459328fc74f4fa6eea58dff927c761c2f593a8fcd4510c9e08a7`, was downloaded, matched GitHub's digest and passed ZIP integrity. The 15,554-byte crate matches both Cargo.lock records. Cargo VCS metadata pins unsigned commit `d77ef9f27cc336719b2d839d09ee6635dd22f758` at repository root. All 11 original published files crosswalk by byte size, SHA-256 and Git blob SHA-1; two generated metadata files are classified separately. Both package-local license files match the inventory; all 19 evidence-manifest entries matched recorded sizes and hashes.

P0.92 branch and documentation changes were added to the Dependency License Inventory and LiveKit Windows workflow branch/path filters so PR #115 receives these full checks in addition to the dedicated evidence workflow. The exact-head PR workflows and MergeGuard still need to complete before merge.

Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT rows remain OPEN; preserve raw `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`. The unsigned upstream commit status is explicitly recorded. Evidence does not select a license or approve distribution.

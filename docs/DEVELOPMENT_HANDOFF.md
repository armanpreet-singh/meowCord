# meowCord Development Handoff

**Last reviewed:** 2026-12-18
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current task:** P0.89, capture exact archive, signed release source and license evidence for LiveKit dependency `jni 0.21.1` (Cargo.lock SHA-256 `1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97`). Require Cargo VCS to corroborate the signed v0.21.1 commit, preserve both package-local license texts, and crosswalk every non-generated published member. P0.83 remains blocked on the project-owner rights and distribution decision.
**Active branch:** `audit/p0-89-jni-0-21-1-archive-source-license-evidence`.
**Branch base:** P0.88 merge commit `1ff814cd6a6703460908b761d9364a2f04310cb5`.
**Last completed evidence task:** P0.88, `ident_case 1.0.1`, merged through PR #107 as `1ff814cd6a6703460908b761d9364a2f04310cb5`.
**Latest verified mainline commit:** `1ff814cd6a6703460908b761d9364a2f04310cb5`.
**P0.82 exact-head CI:** Dependency License Inventory [49948661960](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960), LiveKit Windows [49948662043](https://github.com/armanpreet-singh/meowCord/actions/runs/49948662043), and MergeGuard [49948661975](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661975) all passed.
**P0.82 artifact:** [17068541970](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960/artifacts/17068541970), 18,211,781 bytes, SHA-256 `1538249e6cad8ea98152b5203dc3e0dcbba10f3edb150f9c9a720f90577afa5a`; independently digest, ZIP, archive/source manifest and source-crosswalk checks passed.

## 1. Verified repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: main.
- Latest main: `e492baec919533b6542e5ef26ae53a907bf53a8a`.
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

PR [#107](https://github.com/armanpreet-singh/meowCord/pull/107) merged on 2026-12-18 as \`1ff814cd6a6703460908b761d9364a2f04310cb5\`.

- Exact-head Dependency License Inventory [50287515397](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515397) passed 294/294; LiveKit Windows MSVC [50287515391](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515391) passed 31/31; dedicated P0.88 archive/source workflow [50287515486](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515486) passed 9/9; MergeGuard [50287515393](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515393) succeeded.
- The exact 3,492-byte archive matches Cargo.lock. It contains nine members, including \`.cargo_vcs_info.json\` pinning \`bf0d863e3006b40a0d923a81d7b2dd2db1136c2c\`; all seven original files crosswalk to the immutable source commit by byte size, SHA-256 and Git blob SHA-1.
- Dedicated artifact [17222831584](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515486/artifacts/17222831584), 23,809 bytes, SHA-256 \`6810460a1b37503ac6225e30aee122577c7a9c116672982649d717896c53453f\`, was downloaded and independently digest/ZIP verified with hidden extracted members included.
- Inventory artifact [17222543429](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515397/artifacts/17222543429), 18,444,582 bytes, SHA-256 \`74df089b297af15c3fcfe38005ae5c9674f56adaccebeb7d58bc94bcded5d3e4\`, was independently digest/ZIP verified and contains 839 review rows.
- Post-merge main Dependency License Inventory [50289189360](https://github.com/armanpreet-singh/meowCord/actions/runs/50289189360) passed all 294 steps. Artifact [17221844302](https://github.com/armanpreet-singh/meowCord/actions/runs/50289189360/artifacts/17221844302), 18,444,578 bytes, SHA-256 \`1f68a1a2ff4f5da66a4a7480d10815782e0436a5bb52743636572f4e4d48f688\`, was downloaded; its digest matched GitHub and ZIP integrity passed. Queue retains \`jni 0.21.1\` as P1/OPEN with both package-local license texts.

## 11. Current task: P0.89 in progress

P0.89 targets LiveKit Windows \`jni 0.21.1\`, Cargo.lock SHA-256 \`1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97\`. The queue classifies it as \`P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN\`. Existing package-local candidates are \`LICENSE-APACHE\` (SHA-256 \`a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2\`) and \`LICENSE-MIT\` (SHA-256 \`fea1d5bf3dd71605ce5d7d2ff695c1837e914c77195e523a86b5391716477960\`).

The pinned upstream is \`jni-rs/jni-rs\`, v0.21.1, signed/verified commit \`09a5911358ffa846b5c85451c050a0e64669e863\` (tree \`7c6f930d18fc412776527d013016cdd8973d3548\`). The manifest preserves \`MIT/Apache-2.0\`; README explicitly says the package is licensed under either Apache 2.0 or MIT at the recipient's option. Both package-local texts exist at the same release commit. The source exporter requires Cargo VCS to pin this commit at the repository root and requires every non-generated published member to match by byte size, SHA-256 and Git blob SHA-1.

P0.89 adds archive/source exporters, orchestration, fixtures for VCS-present and VCS-absent archives, a parser/fixture runner, a dedicated Windows workflow with hidden-file artifact retention and this evidence note. The dedicated workflow and PR have not yet been run. Exact archive capture, Cargo VCS verification, full source crosswalk, exact-head standard Inventory/LiveKit checks and final artifact review remain pending.

Keep the original Cargo value \`MIT/Apache-2.0\` unchanged and \`UNRESOLVED_LEGACY_SLASH\`. The README's at-your-option wording is evidence only; it does not itself close the P1 row or approve distribution. P0.83 remains blocked on the project-owner rights/distribution decision. Physical Windows UI P0.2 and two-client voice P0.3 acceptance remain outstanding.

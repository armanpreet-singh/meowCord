# P1 Human License Review Index

**Snapshot date:** 2026-12-27  
**Inventory source commit:** `76f4c0afad6be5133fa0f55b2c9737e34df7f261` (PR #159 mainline merge)  
**Inventory:** [Post-PR #159 Dependency License Inventory run 52056248976](https://github.com/armanpreet-singh/meowCord/actions/runs/52056248976), passed 295/295  
**Artifact:** [17954049767](https://github.com/armanpreet-singh/meowCord/actions/runs/52056248976/artifacts/17954049767), 18,687,688 bytes, SHA-256 `7baf725da7c1ef95fdb6357192ef9c5f71a0a6cd6b2850a5c18334760917d208`. Independently downloaded on 2026-12-28; the local SHA-256 matched GitHub's digest and ZIP integrity verification passed.  
**Queue reconciliation:** Compared with the preceding main inventory artifact [17906353315](https://github.com/armanpreet-singh/meowCord/actions/runs/51934028705/artifacts/17906353315), all 839 inventory rows and all 839 package-review queue rows are identical. Counts remain 45 P1, 88 P2 and 706 P3; all 839 review rows remain OPEN. No review disposition changed.

## Current review state

The refreshed queue contains 839 OPEN rows. All 45 P1 rows remain OPEN:

| P1 review category | Rows | State |
|---|---:|---|
| `LEGACY_SEPARATOR_SOURCE_TEXT` | 28 | OPEN |
| `LEGACY_SEPARATOR_MISSING_EVIDENCE` | 4 | OPEN |
| `CUSTOM_REFERENCE_TEXT_MATCH` | 13 | OPEN |
| **Total** | **45** | **OPEN** |

The queue records 88 P2 and 706 P3 rows, also OPEN. The P0 archive/source evidence sequence has coverage for all current P1 rows. P1 status remains OPEN because automated provenance is not a human license/notice determination. Do not create a duplicate P0 evidence task merely because a reviewed row is still OPEN.

## Evidence index

The exact queue rows, raw Cargo expressions, candidate file paths and hashes, validation status, diagnostics and native-build signals are preserved in the main Inventory artifact linked above.

The merged evidence records covering the P1 set are:

| Evidence scope | Evidence record |
|---|---|
| `from_variants 1.0.2` and `from_variants_impl 1.0.2` | `docs/P0-84_FROM_VARIANTS_1_0_2_PAIR_EVIDENCE.md` |
| LiveKit `fnv`, `cesu8`, `fs2`, `ident_case`, `jni`, `same-file`, `walkdir`, `version_check`, `serde_urlencoded` | `docs/P0-85` through `docs/P0-94` package evidence records |
| `winapi 0.3.9` and both Windows GNU helper packages | `docs/P0-95_WINAPI_0_3_9_FAMILY_LICENSE_SOURCE_BUILD_EVIDENCE.md` |
| Slint 1.19.1 application package group and 13 custom-reference rows | `docs/P0-96_SLINT_1_19_1_LICENSE_SOURCE_EVIDENCE.md` (package/source provenance only); owner-selected Royalty-free 2.0 integration route is recorded in P0.83. All thirteen package rows remain P1 / OPEN. Reviewer worksheet: `docs/P0-113_SLINT_1_19_1_HUMAN_REVIEW_WORKSHEET.md`. |
| Slint/Tokio P1 dependency archive/source sequence | `docs/P0-97` through `docs/P0-109` package-specific evidence records |
| Recent exact package records | `docs/P0-107_RUSTC_HASH_1_1_0_LICENSE_SOURCE_EVIDENCE.md`, `docs/P0-108_SCOPED_TLS_1_0_1_LICENSE_SOURCE_EVIDENCE.md`, and `docs/P0-109_SCOPED_TLS_HKT_0_1_5_LICENSE_SOURCE_EVIDENCE.md` |

## Slint package-review worksheet

P0.113 provides one reviewer record for each of the thirteen Slint 1.19.1 custom-reference package rows: [P0.113 human review worksheet](P0-113_SLINT_1_19_1_HUMAN_REVIEW_WORKSHEET.md). It captures the per-package Cargo.lock/archive checksum and pinned source subdirectory, distinguishes the ten rows in the target-specific Windows normal/build graph from the three absent from that graph, and separately identifies six `custom-build` signals.

Use the worksheet to record reviewer authority, exact files and hashes inspected, the applicable grant, compatibility with the owner-selected Royalty-free 2.0 desktop integration route, license/notice material required for distribution, attribution evidence, rationale, and follow-up. Map all 43 license/notice evidence entries in the refreshed inventory to exact package paths; do not infer that every candidate applies to all packages.

The worksheet does not change the queue. All thirteen Slint rows remain `P1 / OPEN` until an authorized human disposition is recorded in the official review system with evidence and rationale.

The current queue identifies four P1 rows with zero package-local license/notice candidates: `from_variants 1.0.2`, `from_variants_impl 1.0.2`, `winapi-i686-pc-windows-gnu 0.4.0`, and `winapi-x86_64-pc-windows-gnu 0.4.0`. P0.84 captures archive/source evidence for the `from_variants` pair. P0.95 documents that the two GNU helper crates have zero package-local candidates in their published archives; their separately captured upstream subdirectory license files are source-context evidence and are not silently promoted into package-local archive evidence. P0.96 captures the Slint package-local license symlinks and published files as provenance evidence. The owner-selected Royalty-free 2.0 integration route is recorded separately in P0.83; all thirteen Slint rows remain P1 / OPEN pending human review. P0.111 adds an unvalidated AboutSlint surface to the PoC, but that does not satisfy the production-client binary-distribution gate.

## Priority review tranche: four zero-package-candidate records

All four records are P1 / `LEGACY_SEPARATOR_MISSING_EVIDENCE` / OPEN with `CandidateEvidenceCount=0`. The evidence below separates the contents of each published crate from material captured only from its pinned upstream source. None of these facts selects an SPDX operator, supplies legal clearance, or closes a queue row.

### `from_variants` pair, version 1.0.2

| Package | Cargo.lock and published-archive SHA-256 | Archive size | Raw Cargo expression | Pinned source |
|---|---|---:|---|---|
| `from_variants` | `4e859c8f2057687618905dbe99fc76e836e0a69738865ef90e46fc214a41bbf2` | 4,357 bytes | `MIT/Apache-2.0` | `TedDriggs/from_variants@5ced1950ed3f5bc01b10cf8c036588ac4b02558a`, repository root |
| `from_variants_impl` | `55a5e644a80e6d96b2b4910fa7993301d7b7926c045b475b62202b20a36ce69e` | 3,745 bytes | `MIT/Apache-2.0` | Same commit, package path `from_variants_impl` |

The exact crates.io archive hashes match the LiveKit Cargo.lock entries. The two published archives contain zero package-local license/notice filename candidates. The original Cargo manifests preserve `MIT/Apache-2.0`. The `from_variants` README present in its crate is project documentation and does not include a full license text or explicit license-choice statement; the `from_variants_impl` archive does not include a README.

The pinned source crosswalk contains 21 rows: 16 published source members and five generated Cargo metadata records. Every published source member matches the immutable Git tree by size, SHA-256 and Git blob SHA-1. The 33 source license/context probes found five non-license context files (README and Cargo manifests) and no `LICENSE`, `COPYING`, `NOTICE` or `AUTHORS` file at the probed repository root or package paths. Both records have no P0.17 native-build signal.

- Evidence record: [P0.84](https://github.com/armanpreet-singh/meowCord/blob/main/docs/P0-84_FROM_VARIANTS_1_0_2_PAIR_EVIDENCE.md).
- Independently downloaded and verified evidence artifact: [17071501810](https://github.com/armanpreet-singh/meowCord/actions/runs/49954835950/artifacts/17071501810), 18,266,080 bytes, SHA-256 `1ec1b45de747dcb7635b4f7558d7bb962e3223df609a5a61aec3ecb20cc3c746`; ZIP integrity passed.
- Post-merge main Inventory: [49956080804](https://github.com/armanpreet-singh/meowCord/actions/runs/49956080804), 288/288; artifact [17073050008](https://github.com/armanpreet-singh/meowCord/actions/runs/49956080804/artifacts/17073050008), 18,266,073 bytes, SHA-256 `530d96f1b38cc76f525d4228faab9d15ca07fde14d04a2e05bdd502c53a300f4`.

### GNU `winapi` helpers, version 0.4.0

| Package | Cargo.lock and published-archive SHA-256 | Raw Cargo expression | Pinned source location |
|---|---|---|---|
| `winapi-i686-pc-windows-gnu` | `ac3b87c63620426dd9b991e5ce0329eff545bccbbb34f3be09ff6fb6ab51b7b6` | `MIT/Apache-2.0` | `winapi-rs@b76bbbf40dbfe5bec35a566caa70fd852824213a/i686` |
| `winapi-x86_64-pc-windows-gnu` | `712e227841d057c1ee1cd2fb22fa7e5a5461ae8e48fa2ca79ec42cfc1931183f` | `MIT/Apache-2.0` | `winapi-rs@b76bbbf40dbfe5bec35a566caa70fd852824213a/x86_64` |

Both exact published archive hashes match Cargo.lock. The helper archives contain zero filename-based package-local license/notice candidates and omit `.cargo_vcs_info.json`; P0.95 crosswalks their published files to the separate architecture subtrees at the pinned source commit. Each published `build.rs` contains a copyright/license header stating Apache-2.0 or MIT at the recipient's option and references `LICENSE-APACHE` and `LICENSE-MIT`. The full helper-source-root license texts were separately captured outside the crate archives: `LICENSE-APACHE` SHA-256 `b40930bbcf80744c86c46a12bc9da056641d722716c378f5659b9e555ef833e1`; `LICENSE-MIT` SHA-256 `5b19674a1db628a475850a131956ed49521b744e3dda8f5a94141f9aba681219`. Do not describe those upstream files as package-local archive contents.

Both helper build scripts add a package-local native library search path only when the build target exactly matches that helper's GNU architecture and `WINAPI_NO_BUNDLED_LIBRARIES` is absent; neither helper build script itself emits `cargo:rustc-link-lib`. The published crates contain architecture-specific `.a` import-library payloads. Their presence does not establish that these helper libraries are active in the project's current `x86_64-pc-windows-msvc` application link. P0.95 records the three `winapi` family rows as having custom-build signals, but does not assert that the GNU helper payloads are linked into the MSVC binary.

- Evidence record: [P0.95](https://github.com/armanpreet-singh/meowCord/blob/main/docs/P0-95_WINAPI_0_3_9_FAMILY_LICENSE_SOURCE_BUILD_EVIDENCE.md).
- Independently downloaded and verified evidence artifact: [17450146130](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777949/artifacts/17450146130), 17,725,823 bytes, SHA-256 `2837d27679a7af365bc64c4aeb19f4a23d1b4c387c6d30ebdd85952d8ea2ad86`; ZIP integrity passed.

### Human disposition record, intentionally pending

For each of the four rows, the reviewer must record the reviewer identity, date, exact package/archive and source evidence inspected, conclusion on the applicable license grant, whether a full license text or notice must accompany redistribution, any build/distribution scope assumptions, rationale, and follow-up action. In particular:

1. Determine whether the `from_variants` maintainers' applicable license grant can be established from the published metadata and pinned source despite the absence of an explicit license text or source-file notice in the captured crate/source paths. Do not infer a dual-license choice from the slash alone.
2. For each GNU helper, evaluate the scope of the published `build.rs` license header separately from the absent package-local license files and the separately captured upstream helper-source-root license texts. Decide what full-text notice obligations apply before any redistribution.
3. Keep each queue row OPEN until an authorized human reviewer records a supported disposition. The evidence-only work in P0.84 and P0.95 is not itself that disposition.

## Human review procedure

For each P1 row, a reviewer must inspect the exact published package evidence and the immutable source evidence linked by its P0 record, then record a supported disposition and rationale. At minimum:

1. Preserve the exact Cargo `license` string. A slash is not SPDX `AND` or `OR`; do not normalize it automatically.
2. Inspect every package-local `LICENSE`, `COPYING`, `NOTICE` or other candidate captured in the archive. Compare candidate hashes with the evidence manifest.
3. Where the package archive has zero candidates, distinguish the published package boundary from repository-root, workspace or subdirectory source context. Do not assume an upstream root license is shipped with the crate.
4. Review package README and pinned upstream wording as supporting evidence, not as a substitute for inspecting the license texts and applicable license grant.
5. Review native-build signals, build scripts, static/dynamic link behavior and third-party notices separately. A Cargo build signal alone does not prove a binary is shipped.
6. For Slint custom-reference rows, review the applicable Slint 1.19.1 license terms and the actual integration/distribution route. The owner-selected route is Royalty-free 2.0 for Slint integrated into the desktop application (P0.83), but that project-level decision is not a package-by-package legal disposition. The AboutSlint widget or public download-page attribution badge must be present before binary distribution; P0.111's unvalidated PoC surface does not establish production-client compliance.
7. Record the human reviewer, review date, evidence inspected, conclusion, rationale, and any notice/attribution actions. Keep the queue row OPEN until an authorized human decision is recorded.

No license expression, SPDX result, package queue state, project license, or redistribution decision is changed by this index. It is a review workflow aid, not legal advice or legal clearance.

## Next engineering gate

There is no uncovered P1 archive/source task identified in the refreshed queue. The next dependency-license action is human review of the 45 P1 rows, not another automatic P1 evidence capture. P2/P3 technical work should be selected only after the P1 review gate is explicitly triaged.

Separately, Phase 0 voice acceptance is not complete: real two-client LiveKit room join, microphone publication, audible bidirectional playback, mute propagation and disconnect/device lifecycle checks remain outstanding. P0.4 combined acceptance remains blocked by those physical Windows checks.

# P1 Human License Review Index

**Snapshot date:** 2026-12-26  
**Inventory source commit:** `9d71aee071ca012d13f88a7f3291ed176d9ffb33` (mainline merge commit for PR #158)  
**Inventory:** [Post-merge Dependency License Inventory run 51932800461](https://github.com/armanpreet-singh/meowCord/actions/runs/51932800461), passed 295/295  
**Artifact:** [17906453107](https://github.com/armanpreet-singh/meowCord/actions/runs/51932800461/artifacts/17906453107), 18,687,687 bytes, SHA-256 `12e988893bdd45e518905d1f164b392e14b03c0f2049c3a9866b014497258267`. The artifact was independently downloaded; its SHA-256 matched GitHub's digest and ZIP integrity verification passed.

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
| Slint 1.19.1 application package group and 13 custom-reference rows | `docs/P0-96_SLINT_1_19_1_LICENSE_SOURCE_EVIDENCE.md` |
| Slint/Tokio P1 dependency archive/source sequence | `docs/P0-97` through `docs/P0-109` package-specific evidence records |
| Recent exact package records | `docs/P0-107_RUSTC_HASH_1_1_0_LICENSE_SOURCE_EVIDENCE.md`, `docs/P0-108_SCOPED_TLS_1_0_1_LICENSE_SOURCE_EVIDENCE.md`, and `docs/P0-109_SCOPED_TLS_HKT_0_1_5_LICENSE_SOURCE_EVIDENCE.md` |

The current queue identifies four P1 rows with zero package-local license/notice candidates: `from_variants 1.0.2`, `from_variants_impl 1.0.2`, `winapi-i686-pc-windows-gnu 0.4.0`, and `winapi-x86_64-pc-windows-gnu 0.4.0`. P0.84 captures archive/source evidence for the `from_variants` pair. P0.95 documents that the two GNU helper crates have zero package-local candidates in their published archives; their separately captured upstream subdirectory license files are source-context evidence and are not silently promoted into package-local archive evidence. P0.96 separately captures the Slint package-local license symlinks and published files; it does not select a Slint distribution route.

## Human review procedure

For each P1 row, a reviewer must inspect the exact published package evidence and the immutable source evidence linked by its P0 record, then record a supported disposition and rationale. At minimum:

1. Preserve the exact Cargo `license` string. A slash is not SPDX `AND` or `OR`; do not normalize it automatically.
2. Inspect every package-local `LICENSE`, `COPYING`, `NOTICE` or other candidate captured in the archive. Compare candidate hashes with the evidence manifest.
3. Where the package archive has zero candidates, distinguish the published package boundary from repository-root, workspace or subdirectory source context. Do not assume an upstream root license is shipped with the crate.
4. Review package README and pinned upstream wording as supporting evidence, not as a substitute for inspecting the license texts and applicable license grant.
5. Review native-build signals, build scripts, static/dynamic link behavior and third-party notices separately. A Cargo build signal alone does not prove a binary is shipped.
6. For Slint custom-reference rows, review the applicable Slint 1.19.1 license terms and the actual integration/distribution route. The AboutSlint widget or attribution badge remains required before binary distribution.
7. Record the human reviewer, review date, evidence inspected, conclusion, rationale, and any notice/attribution actions. Keep the queue row OPEN until an authorized human decision is recorded.

No license expression, SPDX result, package queue state, project license, or redistribution decision is changed by this index. It is a review workflow aid, not legal advice or legal clearance.

## Next engineering gate

There is no uncovered P1 archive/source task identified in the refreshed queue. The next dependency-license action is human review of the 45 P1 rows, not another automatic P1 evidence capture. P2/P3 technical work should be selected only after the P1 review gate is explicitly triaged.

Separately, Phase 0 voice acceptance is not complete: real two-client LiveKit room join, microphone publication, audible bidirectional playback, mute propagation and disconnect/device lifecycle checks remain outstanding. P0.4 combined acceptance remains blocked by those physical Windows checks.

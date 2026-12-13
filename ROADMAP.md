# meowCord Roadmap

**Last reviewed:** 2026-12-13
**Last completed merged implementation task:** P0.77 `slint-tokio / taffy 0.15.1`, merged through PR [#94](https://github.com/armanpreet-singh/meowCord/pull/94) as `2068ee636acd3964a9957a8190d34acd3b108b6f`.
**Latest verified main:** `2068ee636acd3964a9957a8190d34acd3b108b6f`.
**Current task:** P0.78 paired `vtable 0.5.1` and `vtable-macro 0.5.1` archive/source evidence on branch `audit/p0-78-vtable-pair-0-5-1-evidence-mainline`; workflow integration is committed and Windows validation is pending.
**P0.77 exact final-head CI:** Inventory [49025499143](https://github.com/armanpreet-singh/meowCord/actions/runs/49025499143) passed 279/279; LiveKit Windows [49025499151](https://github.com/armanpreet-singh/meowCord/actions/runs/49025499151) passed 31/31; MergeGuard [49084477801](https://github.com/armanpreet-singh/meowCord/actions/runs/49084477801) passed. PR #94 merged as `2068ee636acd3964a9957a8190d34acd3b108b6f`.
**P0.77 final inventory artifact:** [16638443350](https://github.com/armanpreet-singh/meowCord/actions/runs/49025499143/artifacts/16638443350), 14,486,039 bytes, SHA-256 `e16fbc389c49a7bb7017becb31d33070c3ceacf31ef4a744bc3b6789c3dac155`. ZIP integrity and digest verified; the 64/64 taffy source crosswalk and both internal SHA-256 manifests passed. The 839 package-review rows remain all OPEN; aggregate dependency evidence file records: 1,336.
**P0.77 evidence:** `taffy 0.15.1`, archive SHA-256 `31f7bd2d97198df05186f93a3a3c306845f40e8b3c22bf9279cdd7e5cf5fea7d`, 270,945 bytes; 67 archive files, 64/64 source crosswalks; zero package-local license/notice candidates; upstream root MIT LICENSE out-of-crate. The row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.
**P0.76 evidence:** `rspolib 0.1.2` merged through PR #92; archive and source evidence complete, but the row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.
**P0.78 selection:** `vtable 0.5.1` with lock checksum `b61cfbcacfc3669ee9afb88566e2b5eb7de86ebcf7b81409c3f8a767e0e0e7ce` and `vtable-macro 0.5.1` with lock checksum `66a8daeaea1a2d710306a00be752bda09b11011e4aa0e816ad768348491a1ab6`. Both are in the Slint PoC and declare `MIT OR Apache-2.0`. Both published `.crate` archives embed Slint source commit `e436f546f71481d786cbc2a74316b1be1ef678c1` (tag v1.19.0) with package paths `helper_crates/vtable` and `helper_crates/vtable/macro`. The first inventory run failed closed on the incorrect v1.19.1 expectation; the failed-run artifact confirms v1.19.0 in both archives. Manual inspection then identified generated Cargo.lock files and package-local LICENSES symlinks; exporters now classify the lockfiles as generated context, verify each symlink Git blob, and crosswalk archive license bytes to root target files. Independent local blob checks matched 10/10 vtable and 4/4 vtable-macro source files; Windows rerun remains pending.
**Evidence boundary:** all 839 package-review rows remain OPEN. Source manifests and package-level provenance are not legal clearance or redistribution approval. Physical Windows GUI/audio acceptance, full WebRTC/native third-party notice review, Slint distribution-license decision and P0.4 combined validation remain open/blocked.

## Product direction

meowCord is a Rust-first, lightweight, audio-only voice communication application. The current target is Windows 10/11. Slint, Tokio and the LiveKit Rust SDK are being evaluated as the native client stack. Axum and `livekit-api` remain the proposed server-side components.

The repository currently contains isolated proof-of-concepts, not a complete end-user application. Production architecture approval remains conditional on the Phase 0 acceptance gates below.

## Status key

- **Done:** implementation and stated validation are complete.
- **In progress:** implementation or CI validation is underway.
- **Blocked:** depends on a missing environment, decision, or prior acceptance gate.
- **Planned:** not implemented yet.

## Phase 0: Technical validation

**Goal:** prove that the proposed UI/runtime and voice SDK can build and operate on Windows before creating the production application workspace.

| ID | Work item | Status | Acceptance evidence / next step |
|---|---|---|---|
| P0.1 | Inspect repository baseline and document technology, platform and licensing risks | Done | Baseline preserved; see `docs/architecture/TECHNOLOGY_EVALUATION.md` |
| P0.2 | Build isolated Slint + Tokio Windows UI/runtime PoC | In progress | CI and lifecycle guards are complete, but physical Windows launch/rendering, responsiveness, start/cancel/restart and close-during-work acceptance remain outstanding. Use the PoC README checklist and record host results. |
| P0.2.1 | Prevent stale Slint + Tokio task completions after cancel/restart | Done | PR #10 merged. CI passed; physical GUI acceptance remains part of P0.2. |
| P0.3 | Build isolated LiveKit Windows audio PoC | In progress | Device enumeration, microphone publication, remote subscription and PlatformAudio speaker playout path are implemented and CI-validated. Physical device enumeration, audible two-client audio, mute behavior and resource cleanup remain unverified. |
| P0.3.1-P0.3.8 | LiveKit observability, voice-processing configuration, mute controls, disconnect cleanup, publish-failure cleanup and environment preflight | Done (CI) | PRs #2 through #9 merged; physical Windows/two-client acceptance remains outstanding. |
| P0.4 | Verify combined UI, runtime and voice lifecycle on Windows | Blocked | Start only after P0.2 manual checks and P0.3 physical device/two-client checks pass. |
| P0.5 | Add local Windows Phase 0 acceptance evidence collector | Done (tool/CI) | PR #12 merged; host execution and physical acceptance remain pending. |
| P0.6-P0.13 | Dependency inventory, lockfiles, source evidence, native footprint and Windows import validation | Done (automation/evidence); human review open | PRs #13-#20 merged. Legal compatibility and distribution decisions remain open. |
| P0.14-P0.19 | Package review queue, SPDX/source review and native payload provenance | Done (tooling/evidence); review open | PRs #22, #26-#30 provide the review framework and initial evidence. Rows remain open until package-specific artifact/source and human legal review are complete. |
| P0.20-P0.25 | WebRTC archive/member/source/linker provenance | Done (evidence tooling); human notice review open | PRs #31 onward established reproducible provenance capture. This does not prove complete third-party notice scope or legal compliance. |
| P0.26-P0.75 | Incremental archive/source provenance for selected dependencies | Done for merged selections | Merged through P0.75 / PR #91. Every selected P0.17 queue record remains open pending package/license/notice review. |
| P0.76 | Capture exact `rspolib 0.1.2` published archive and immutable source provenance | Merged; evidence complete, human review open | PR #92 merged as `13163ca1a2049b31d8c2f86a7499313360cd926f`; exact PR-head inventory 278/278 and LiveKit 31/31 passed. Keep the row P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN because the published package has no package-local license/notice file; upstream root LICENSE is out-of-package context only. |
| P0.77 | Capture `taffy 0.15.1` published archive and pinned upstream source evidence | Merged; evidence complete, human review open | PR #94 merged as `2068ee636acd3964a9957a8190d34acd3b108b6f`. Final-head inventory 279/279, LiveKit Windows 31/31 and MergeGuard passed. Artifact 16638443350 was ZIP/hash-verified; 67 package files, 64/64 source crosswalks, zero package-local license/notice candidates; root MIT LICENSE is outside the crate. Keep P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. |

| P0.78 | Capture `vtable 0.5.1` and `vtable-macro 0.5.1` paired published archive/source evidence | In progress; commit/symlink model corrected, Windows rerun pending | Draft PR #95. Both archives embed v1.19.0 commit `e436f546...`; archive SHA-256 checksums matched the two Slint lock rows. Exporters now classify Cargo.lock as generated, resolve package LICENSES symlink targets, and verify both pointer and target identities. Independent local source blob checks matched 10/10 vtable and 4/4 vtable-macro files. Inventory run 49091240912 and LiveKit run 49091240908 are in progress on head `fb47cb6ee228256dd6a4c60e451f57ec9bb99d8c`; MergeGuard 49091240913 passed. The P0.17 rows remain OPEN. |

## Phase 0 acceptance gates

1. **Physical UI acceptance (P0.2):** Windows 10/11 host launch, rendering, responsiveness, async start/cancel/restart and close-during-work behavior.
2. **Physical voice acceptance (P0.3):** actual device enumeration, microphone publish, remote two-client playback, mute propagation and clean resource teardown.
3. **Combined acceptance (P0.4):** only after gates 1 and 2 pass.
4. **License and notice review:** inspect every remaining package and native/WebRTC component, choose the project's distribution license route, and obtain human review. Evidence tooling is not approval.
5. **Merge governance:** exact-head required checks and repository-owner authorization must pass before merge.


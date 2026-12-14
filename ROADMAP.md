# meowCord Roadmap

**Last reviewed:** 2026-12-14
**Last completed merged implementation task:** P0.78, paired `vtable 0.5.1` and `vtable-macro 0.5.1`, merged through PR [#95](https://github.com/armanpreet-singh/meowCord/pull/95) as `056ce0b3db3cc4bfdaa9acd13e1eccfbe5f1487e`.
**Latest verified main:** `056ce0b3db3cc4bfdaa9acd13e1eccfbe5f1487e`.
**Current task:** P0.79, capture published archive and immutable source evidence for `const-field-offset 0.2.1` and `const-field-offset-macro 0.2.1` on branch `audit/p0-79-const-field-offset-pair-0-2-1-evidence`. Evidence implementation `f71cd55ce146f4b659ec851e882dbe06c13ddb9b`; MergeGuard policy alignment `616b83e40b649b680082a37dd7e2c321734c0f77`.
**P0.78 final-head CI:** Inventory [49092038204](https://github.com/armanpreet-singh/meowCord/actions/runs/49092038204), LiveKit Windows [49092038231](https://github.com/armanpreet-singh/meowCord/actions/runs/49092038231), and MergeGuard [49092038224](https://github.com/armanpreet-singh/meowCord/actions/runs/49092038224) passed. Post-merge inventory [49094386494](https://github.com/armanpreet-singh/meowCord/actions/runs/49094386494) passed; artifact [16668018101](https://github.com/armanpreet-singh/meowCord/actions/runs/49094386494/artifacts/16668018101) ZIP and SHA-256 verified.
**P0.79 evidence checkpoint:** Archive hashes match both Slint Cargo.lock rows. Both archives embed Slint commit `b0fc6a7287a062fefb30133e6aecf0303f76357d`; local Git-blob checks matched 7/7 parent-package and 4/4 macro-package members. Each archive contains package-local MIT and Apache-2.0 license texts. P0.30's earlier zero-candidate record is preserved as a historical discrepancy, not overwritten.
**P0.79 CI:** First push run [49224816338](https://github.com/armanpreet-singh/meowCord/actions/runs/49224816338) had no jobs because a workflow path-filter line was malformed; PR #96 fixes push and pull_request path filters. The inherited archive-test version assertion was corrected from 0.5.1 to 0.2.1. MergeGuard no longer requires an owner comment: same-repository, non-draft PRs targeting default branch auto-merge after successful exact-head checks and clean mergeability, using the verified FunctionFox-star bot. Current-head Windows checks remain pending.
**Evidence boundary:** All 839 package-review rows remain OPEN. Source and archive evidence is not legal clearance or redistribution approval. Physical Windows GUI/audio acceptance, full WebRTC/native third-party notice review, Slint distribution-license decision, and P0.4 combined validation remain open or blocked.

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

| P0.78 | Capture `vtable 0.5.1` and `vtable-macro 0.5.1` paired published archive/source evidence | Merged; evidence and exact-head validation complete, human review open | PR #95 merged as `056ce0b3db3cc4bfdaa9acd13e1eccfbe5f1487e`. Inventory 49092038204, LiveKit Windows 49092038231 and MergeGuard 49092038224 passed. Post-merge artifact 16668018101 was ZIP/hash verified. The archive-derived v1.19.0 commit, generated Cargo.lock classification, and package LICENSES symlink identities were verified. P0.17 rows remain OPEN. |
| P0.79 | Capture `const-field-offset 0.2.1` and `const-field-offset-macro 0.2.1` archive/source evidence and correct the historical P0.30 member inventory discrepancy | In progress; exact-head Windows validation pending | Branch `audit/p0-79-const-field-offset-pair-0-2-1-evidence`, implementation commit `f71cd55ce146f4b659ec851e882dbe06c13ddb9b`. Both archive hashes and immutable source identities verified; local source checks matched 7/7 parent and 4/4 macro members. The old P0.30 zero-candidate record is retained. Push run 49224816338 failed without jobs/check runs; obtain real PR-head Windows checks before merge. Package rows remain OPEN. |

## Phase 0 acceptance gates

1. **Physical UI acceptance (P0.2):** Windows 10/11 host launch, rendering, responsiveness, async start/cancel/restart and close-during-work behavior.
2. **Physical voice acceptance (P0.3):** actual device enumeration, microphone publish, remote two-client playback, mute propagation and clean resource teardown.
3. **Combined acceptance (P0.4):** only after gates 1 and 2 pass.
4. **License and notice review:** inspect every remaining package and native/WebRTC component, choose the project's distribution license route, and obtain human review. Evidence tooling is not approval.
5. **Merge governance:** MergeGuard must verify the dedicated bot identity, same-repository PR, open/non-draft state, default-branch target, completed successful exact-head checks, and clean mergeability. No separate repository-owner comment is required. Pending or failed checks, forks, stale heads, and conflicts block merge.


# meowCord Roadmap

**Last reviewed:** 2026-12-13
**Last completed merged implementation task:** P0.76 `slint-tokio / rspolib 0.1.2`, merged through PR [#92](https://github.com/armanpreet-singh/meowCord/pull/92) as `13163ca1a2049b31d8c2f86a7499313360cd926f`.
**Latest verified main:** `13163ca1a2049b31d8c2f86a7499313360cd926f`.
**Current review PR:** [#94](https://github.com/armanpreet-singh/meowCord/pull/94), draft P0.77 `taffy 0.15.1`, based directly on `main`.
**P0.76 exact PR-head CI:** Dependency License Inventory [49022660313](https://github.com/armanpreet-singh/meowCord/actions/runs/49022660313) passed; push inventory [49022653817](https://github.com/armanpreet-singh/meowCord/actions/runs/49022653817) passed; LiveKit Windows [49022660300](https://github.com/armanpreet-singh/meowCord/actions/runs/49022660300) passed; MergeGuard [49022660260](https://github.com/armanpreet-singh/meowCord/actions/runs/49022660260) passed. PR #92 merged as `13163ca1a2049b31d8c2f86a7499313360cd926f`.
**P0.76 post-merge artifact:** [16637953244](https://github.com/armanpreet-singh/meowCord/actions/runs/49024223959/artifacts/16637953244), SHA-256 `0251bbac6a2815adf8549b3a21cff66aa18cdba3105b0fca75c64fc8e3a109e7`; 839 package-review rows all OPEN and 1,336 evidence-file rows.
**P0.76 source identity:** `mondeja/rspolib@8170d99ebad29d894712ccb3dc6d0be2198d3055`, package path `rust`, 65/65 source crosswalk matches. The root MIT LICENSE is outside the published package; archive package-local license candidates: 0.
**P0.76 build classification:** `PURE_RUST_CODE_GENERATION`, custom build yes, native link signal no.
**P0.77 current task:** `taffy 0.15.1` published archive and pinned-source evidence are complete on branch `audit/p0-77-taffy-0-15-1-evidence-mainline-rebased`, draft PR [#94](https://github.com/armanpreet-singh/meowCord/pull/94). Inventory run [49024522831](https://github.com/armanpreet-singh/meowCord/actions/runs/49024522831) passed 279/279. Artifact [16638107770](https://github.com/armanpreet-singh/meowCord/actions/runs/49024522831/artifacts/16638107770) SHA-256 is `c740339765f3331823e2e3eabf4c00644e05e9fada051bebfe36d55665f6593d`. The archive matches its 270,945-byte lockfile checksum, has 67 files and zero package-local LICENSE/NOTICE candidates; all 64 published source files match `DioxusLabs/taffy@0064bd54cbe38bf1d8bcd6ec6ab0704d45fb048a`. Upstream root MIT LICENSE is outside the crate. LiveKit run [49024523300](https://github.com/armanpreet-singh/meowCord/actions/runs/49024523300) is still at Release link; MergeGuard [49024522852](https://github.com/armanpreet-singh/meowCord/actions/runs/49024522852) passed by skipping the draft. The P0.17 row stays P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN; all 839 rows remain OPEN. P0.56 `profiling 1.0.18` is already covered and must not be duplicated.
**Evidence boundary:** P0.76 remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN pending human license/notice review. All 839 package-review rows remain OPEN. Evidence is not legal clearance or redistribution approval. Physical Windows GUI/audio acceptance, full WebRTC/native third-party notice review, Slint distribution-license decision and P0.4 combined validation remain open/blocked.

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
| P0.77 | Capture `taffy 0.15.1` published archive and pinned upstream source evidence | Evidence complete; LiveKit validation pending | Draft PR #94 is based on `main`. Inventory run 49024522831 passed 279/279 and artifact 16638107770 was verified. Archive checksum matches the lock; 67 package files, 64/64 source crosswalk matches, zero package-local license/notice candidates, root MIT LICENSE out-of-crate. LiveKit run 49024523300 remains at Release link. Keep P0.17 status P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN. |

| P0.78 | Select and capture the next untouched P0.17 dependency row | Planned | Reconcile existing branches and artifacts after P0.77; do not duplicate completed evidence. |

## Phase 0 acceptance gates

1. **Physical UI acceptance (P0.2):** Windows 10/11 host launch, rendering, responsiveness, async start/cancel/restart and close-during-work behavior.
2. **Physical voice acceptance (P0.3):** actual device enumeration, microphone publish, remote two-client playback, mute propagation and clean resource teardown.
3. **Combined acceptance (P0.4):** only after gates 1 and 2 pass.
4. **License and notice review:** inspect every remaining package and native/WebRTC component, choose the project's distribution license route, and obtain human review. Evidence tooling is not approval.
5. **Merge governance:** exact-head required checks and repository-owner authorization must pass before merge.


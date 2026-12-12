# meowCord Roadmap

**Last reviewed:** 2026-12-13
**Last completed merged implementation task:** P0.75 paired `slint-tokio / libseat 0.2.4` and `libseat-sys 0.2.0`, merged through PR [#91](https://github.com/armanpreet-singh/meowCord/pull/91) as `a6a32f1a7f6cd5d2016489fb5f28e68ca6116509`.
**Latest verified main:** `a6a32f1a7f6cd5d2016489fb5f28e68ca6116509`.
**Current review PR:** [#92](https://github.com/armanpreet-singh/meowCord/pull/92), P0.76 `rspolib 0.1.2`, open and unmerged.
**P0.76 refreshed PR-head CI on `0cf8a15563a2d67d4b2c8b30fc1f0f7e562ba897`:** Dependency License Inventory [49022660313](https://github.com/armanpreet-singh/meowCord/actions/runs/49022660313) passed; matching push run [49022653817](https://github.com/armanpreet-singh/meowCord/actions/runs/49022653817) passed; LiveKit Windows [49022660300](https://github.com/armanpreet-singh/meowCord/actions/runs/49022660300) was still running its Release link/provenance stage at last check; MergeGuard [49022660260](https://github.com/armanpreet-singh/meowCord/actions/runs/49022660260) passed and correctly withheld merge because the exact owner authorization comment is absent.
**P0.76 artifact:** [16610888118](https://github.com/armanpreet-singh/meowCord/actions/runs/48961172222/artifacts/16610888118), SHA-256 `f803ae8916078e3516faa0931b596e6738057babe6431e9a7d99588239253667`, downloaded and verified in the previous checkpoint; the 839 review rows remain OPEN.
**P0.76 source identity:** `mondeja/rspolib@8170d99ebad29d894712ccb3dc6d0be2198d3055`, package path `rust`, 65/65 source crosswalk matches. The root MIT LICENSE is outside the published package; archive package-local license candidates: 0.
**P0.76 build classification:** `PURE_RUST_CODE_GENERATION`, custom build yes, native link signal no.
**P0.77 staged task:** `taffy 0.15.1` archive/source evidence is implemented on branch `audit/p0-77-taffy-0-15-1-evidence-mainline`, stacked on P0.76 head `0cf8a15563a2d67d4b2c8b30fc1f0f7e562ba897`. Windows workflow integration and the exact archive/source validation are staged; the run will trigger after this workflow change. No PR #93 is opened until P0.76 is integrated. P0.56 `profiling 1.0.18` is already covered and must not be duplicated.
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
| P0.76 | Capture exact `rspolib 0.1.2` published archive and immutable source provenance | Evidence complete; PR review open | PR #92 is open/unmerged. Exact PR-head inventory 278/278, LiveKit Windows 31/31 and MergeGuard successful. Keep the row P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN because the published package has no package-local license/notice file; upstream root LICENSE is out-of-package context only. |
| P0.77 | Capture `taffy 0.15.1` published archive and pinned upstream source evidence | In progress; CI pending | Branch `audit/p0-77-taffy-0-15-1-evidence-mainline` is stacked on PR #92. Exporters verify the exact lock checksum, archive-derived VCS commit/path, all published file bytes, root MIT LICENSE membership and build-script probes. Do not open a PR until P0.76 is integrated. |

| P0.78 | Select and capture the next untouched P0.17 dependency row | Planned | Reconcile existing branches and artifacts after P0.77; do not duplicate completed evidence. |

## Phase 0 acceptance gates

1. **Physical UI acceptance (P0.2):** Windows 10/11 host launch, rendering, responsiveness, async start/cancel/restart and close-during-work behavior.
2. **Physical voice acceptance (P0.3):** actual device enumeration, microphone publish, remote two-client playback, mute propagation and clean resource teardown.
3. **Combined acceptance (P0.4):** only after gates 1 and 2 pass.
4. **License and notice review:** inspect every remaining package and native/WebRTC component, choose the project's distribution license route, and obtain human review. Evidence tooling is not approval.
5. **Merge governance:** exact-head required checks and repository-owner authorization must pass before merge.


# meowCord Roadmap

**Last reviewed:** 2026-12-15
**Last completed merged implementation task:** P0.80, objc-sys 0.3.5 archive/source evidence, merged through PR [#97](https://github.com/armanpreet-singh/meowCord/pull/97) as 346c56ba6f59534064c3ec3cf3e3442da4b10c6a.
**Latest verified main:** 346c56ba6f59534064c3ec3cf3e3442da4b10c6a.
**Current task:** P0.81, slint-tokio / spirv 0.4.0+sdk-1.4.341.0 archive and generated-source provenance evidence, on branch audit/p0-81-spirv-0-4-0-sdk-1-4-341-0-evidence.
**P0.80 final PR-head CI:** Dependency License Inventory [49574572303](https://github.com/armanpreet-singh/meowCord/actions/runs/49574572303) passed 282/282; LiveKit Windows MSVC [49574571956](https://github.com/armanpreet-singh/meowCord/actions/runs/49574571956) passed; MergeGuard [49574571901](https://github.com/armanpreet-singh/meowCord/actions/runs/49574571901) passed. PR #97 was merged on 2026-12-15.
**P0.80 post-merge CI:** Dependency License Inventory [49577205690](https://github.com/armanpreet-singh/meowCord/actions/runs/49577205690) passed 282/282 and LiveKit Windows [49577205755](https://github.com/armanpreet-singh/meowCord/actions/runs/49577205755) passed. Post-merge MergeGuard [49580286067](https://github.com/armanpreet-singh/meowCord/actions/runs/49580286067) succeeded.
**P0.80 artifact:** Inventory artifact [16898853319](https://github.com/armanpreet-singh/meowCord/actions/runs/49577205690/artifacts/16898853319), 14,805,294 bytes, digest sha256:3a7d398afcacbdf8b74076b56463e6f0ae90e15d710d20b9f1cc4e3762d2b432, is available for independent artifact inspection if needed. All 839 package-review rows remain OPEN.
**P0.81 identity:** spirv 0.4.0+sdk-1.4.341.0, Slint Cargo.lock SHA-256 d9571ea910ebd84c86af4b3ed27f9dbdc6ad06f17c5f96146b2b671e2976744f, upstream gfx-rs/rspirv tag rspirv-0.13.0 resolves to commit 8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4, package path spirv. The package manifest directly declares Apache-2.0. RSPIRV pins KhronosGroup/SPIRV-Headers submodule commit 04f10f650d514df88b76d25e83db360142c7b174.
**P0.81 implementation:** Archive/source capture scripts, positive/negative archive fixture, syntax guards, orchestrator, evidence note and dependency-inventory workflow integration are committed on the feature branch. Exact archive capture, GitHub source fetches, archive/source crosswalk and Windows CI remain pending. The package-review row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN.
**Evidence boundary:** All 839 package-review rows remain OPEN. Source/archive evidence is not legal clearance or redistribution approval. Physical Windows GUI/audio acceptance, native/WebRTC notice review, Slint distribution-license decision, and P0.4 combined validation remain open or blocked.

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
| P0.79 | Capture `const-field-offset 0.2.1` and `const-field-offset-macro 0.2.1` archive/source evidence and reconcile the P0.30 package-license candidate discrepancy | Merged; exact-head and post-merge evidence complete, human review open | PR #96 merged as `ed11ec1893e6343889b7639e42d44eb5f2d68003`. Inventory [49226182370](https://github.com/armanpreet-singh/meowCord/actions/runs/49226182370) passed 281/281, including the P0.79 capture step; LiveKit Windows [49226182266](https://github.com/armanpreet-singh/meowCord/actions/runs/49226182266) passed 31/31; MergeGuard passed. Post-merge inventory [49228697435](https://github.com/armanpreet-singh/meowCord/actions/runs/49228697435) passed 281/281; artifact 16724318920 was downloaded, digest-verified and ZIP-tested. Both P0.17 review rows remain OPEN. |
| P0.80 | Capture exact objc-sys 0.3.5 published archive, pinned source, MIT scope and Objective-C native build/link provenance | Merged; archive/source evidence and final-head validation complete, human review open | PR #97 merged as 346c56ba6f59534064c3ec3cf3e3442da4b10c6a. Exact-head Inventory 49574572303 passed 282/282, LiveKit Windows 49574571956 passed and MergeGuard 49574571901 passed. Post-merge main Inventory 49577205690 passed 282/282 and LiveKit 49577205755 passed. The package source declares MIT, but has zero package-local license/notice candidates and retains the repository-root license only as out-of-package context. Its build.rs, links metadata and optional Objective-C exception source are evidence only. Keep the P0.17 row P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN. |
| P0.81 | Capture exact spirv 0.4.0+sdk-1.4.341.0 archive, pinned RSPIRV source and Khronos SPIR-V grammar/license provenance | In progress; implementation committed, exact-head CI pending | Slint Cargo.lock checksum d9571ea910ebd84c86af4b3ed27f9dbdc6ad06f17c5f96146b2b671e2976744f. The exact package manifest at gfx-rs/rspirv commit 8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4 declares Apache-2.0. The release pins KhronosGroup/SPIRV-Headers commit 04f10f650d514df88b76d25e83db360142c7b174. PowerShell archive/source exporters, fixtures, gitlink verification, syntax validation and inventory workflow gates are committed to audit/p0-81-spirv-0-4-0-sdk-1-4-341-0-evidence. Run the exact-head Windows inventory; verify archive checksum, published file crosswalk, Khronos license/grammar captures and manifests. Keep the package-review row OPEN. |

## Phase 0 acceptance gates

1. **Physical UI acceptance (P0.2):** Windows 10/11 host launch, rendering, responsiveness, async start/cancel/restart and close-during-work behavior.
2. **Physical voice acceptance (P0.3):** actual device enumeration, microphone publish, remote two-client playback, mute propagation and clean resource teardown.
3. **Combined acceptance (P0.4):** only after gates 1 and 2 pass.
4. **License and notice review:** inspect every remaining package and native/WebRTC component, choose the project's distribution license route, and obtain human review. Evidence tooling is not approval.
5. **Merge governance:** MergeGuard must verify the dedicated bot identity, same-repository PR, open/non-draft state, default-branch target, completed successful exact-head checks, and clean mergeability. No separate repository-owner comment is required. Pending or failed checks, forks, stale heads, and conflicts block merge.


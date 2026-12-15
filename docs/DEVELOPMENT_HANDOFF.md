# meowCord Development Handoff

**Last reviewed:** 2026-12-15
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current task:** P0.81, slint-tokio / spirv 0.4.0+sdk-1.4.341.0 published archive and generated-source provenance.
**Active branch:** audit/p0-81-spirv-0-4-0-sdk-1-4-341-0-evidence.
**Latest implementation checkpoint before this handoff refresh:** 46fc010841af2ffe6feddaa5e6f0aec2733378de.
**Last completed task:** P0.80, objc-sys 0.3.5 archive/source and native build/link evidence, merged through PR #97 as 346c56ba6f59534064c3ec3cf3e3442da4b10c6a on 2026-12-15 at 15:32:21 UTC.
**Latest verified mainline commit:** 346c56ba6f59534064c3ec3cf3e3442da4b10c6a.

## 1. Verified repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: main.
- Latest main: 346c56ba6f59534064c3ec3cf3e3442da4b10c6a.
- PR #97 merged P0.80. Its final PR-head Dependency License Inventory [49574572303](https://github.com/armanpreet-singh/meowCord/actions/runs/49574572303) passed 282/282, LiveKit Windows MSVC [49574571956](https://github.com/armanpreet-singh/meowCord/actions/runs/49574571956) passed, and MergeGuard [49574571901](https://github.com/armanpreet-singh/meowCord/actions/runs/49574571901) passed.
- Post-merge main Dependency License Inventory [49577205690](https://github.com/armanpreet-singh/meowCord/actions/runs/49577205690) passed 282/282; post-merge LiveKit Windows [49577205755](https://github.com/armanpreet-singh/meowCord/actions/runs/49577205755) passed; MergeGuard [49580286067](https://github.com/armanpreet-singh/meowCord/actions/runs/49580286067) succeeded.
- Post-merge inventory artifact [16898853319](https://github.com/armanpreet-singh/meowCord/actions/runs/49577205690/artifacts/16898853319) is 14,805,294 bytes with GitHub digest sha256:3a7d398afcacbdf8b74076b56463e6f0ae90e15d710d20b9f1cc4e3762d2b432.
- The repository contains no uncommitted working-tree state accessible through this GitHub-backed session. No local-only patch was available or required for the verified P0.80 merge.

## 2. P0.80 completed checkpoint

P0.80 captured the exact objc-sys 0.3.5 registry archive, Slint Cargo.lock checksum, Cargo VCS commit/package path, direct MIT manifest and Objective-C native build/link source signals. The archive had zero package-local license/notice filename candidates; repository-root LICENSE.txt was retained separately as context. The orchestration CSV-schema failure was fixed on the PR branch and the exact final-head Inventory, LiveKit Windows and MergeGuard workflows passed. PR #97 merged as 346c56ba6f59534064c3ec3cf3e3442da4b10c6a.

P0.80 is complete as an engineering evidence task only. Its P0.17 package-review row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN. No legal or redistribution conclusion follows from the archive/source evidence.

## 3. P0.81 exact target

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

The exact package manifest directly declares Apache-2.0. The crate provides SPIR-V Rust header definitions. The RSPIRV release's AutoGen pipeline reads the unified1 core grammar and extended-instruction grammar JSON files from the pinned Khronos submodule and modifies grammar class metadata. P0.81 captures the RSPIRV repository LICENSE, generator sources, submodule declaration, Khronos LICENSE and grammar inputs separately from the published crate files.

## 4. P0.81 implementation state

Committed on the active feature branch:

- scripts/windows/Export-Spirv040ArchiveEvidence.ps1
- scripts/windows/Test-Spirv040ArchiveEvidence.ps1
- scripts/windows/Export-Spirv040UpstreamSourceEvidence.ps1
- scripts/windows/Test-Spirv040UpstreamSourceEvidence.ps1
- scripts/windows/Invoke-Spirv040Evidence.ps1
- scripts/windows/Test-Spirv040EvidenceScripts.ps1
- docs/P0-81_SPIRV_0_4_0_SDK_1_4_341_0_LICENSE_EVIDENCE.md
- docs/P0-17_STANDARD_SPDX_SOURCE_REVIEW.md updated with the resolved release/source/submodule provenance.
- .github/workflows/dependency-license-inventory.yml updated with P0.81 branch/path filters, script syntax checks in both inventory validation blocks, and the capture step.
- ROADMAP.md and CHANGELOG.md updated for P0.80 merge and P0.81 continuation.

The archive exporter checks the single Slint Cargo.lock row, registry archive SHA-256, archive member paths/types, package manifests, VCS metadata, package member hashes and license/notice candidate paths. The source exporter checks each published source file against immutable RSPIRV Git by size, SHA-256 and Git blob SHA-1, validates the exact SPIRV-Headers gitlink in the RSPIRV release commit, and captures the Khronos license and complete unified1 grammar input set as separate provenance context. The orchestrator validates both output manifests.

The archive/source capture has not yet passed Windows CI. Do not claim the live archive checksum/VCS crosswalk, full source fetch, PowerShell parser, or fixtures passed until the workflow result confirms them.

## 5. Current GitHub Actions state

- Push-triggered Dependency License Inventory run [49594173645](https://github.com/armanpreet-singh/meowCord/actions/runs/49594173645) was observed in progress on branch head 46fc010841af2ffe6feddaa5e6f0aec2733378de.
- At the last inspection, the inventory job had started but was still in its setup step. No pass or failure is verified yet.
- No P0.81 pull request has been opened yet. Create it only after the working branch records and first exact-head CI state have been reconciled.
- No P0.81 LiveKit Windows workflow is required by this change: spirv is a Slint-only package and the exact dependency inventory workflow is the relevant acceptance gate. MergeGuard will run for the PR.

## 6. Package review and product acceptance boundaries

- The latest package-review queue contains 839 rows. All 839 remain OPEN.
- The P0.81 spirv row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN.
- P0.81 is evidence tooling only. No runtime source, Cargo manifest, Cargo.lock or application dependency configuration is changed.
- No performance measurement is applicable to this evidence-only task.
- Physical Windows UI acceptance (P0.2), physical device/two-client voice acceptance (P0.3), combined validation (P0.4), native/WebRTC notice review and the Slint distribution-license decision remain open or blocked.
- Source/archive evidence is not legal clearance, a license choice, compatibility advice or redistribution approval.

## 7. Testing constraints

This session environment does not provide a PowerShell executable, so PowerShell execution was not claimed locally. Syntax guards, positive/negative archive fixtures, immutable Git crosswalks and manifest verification are wired to the Windows Dependency License Inventory workflow. The Windows workflow is the authoritative execution environment for these checks.

## 8. Continuity requirements

- Preserve the active feature branch and commit history. Do not reset or force-push it.
- Do not modify main directly.
- Do not duplicate completed P0.80 evidence.
- Do not close a package-review row from evidence capture alone.
- Keep the handoff, roadmap and changelog consistent after each completed task.
- MergeGuard automatically merges eligible same-repository non-draft PRs targeting main only after all published exact-head checks pass and GitHub reports clean mergeability. It verifies the dedicated FunctionFox-star bot identity and blocks stale heads, failed/pending checks, forks and conflicts. No separate owner-comment gate is required.

## 9. Exact next action

Inspect push Inventory run 49594173645 and its job steps. If it fails, fix the first actual failing P0.81 step without bypassing it. If it passes, verify the archive/source artifacts and all manifest rows, refresh this handoff with the final head and CI result, open the non-draft PR to main, then inspect its exact-head Inventory and MergeGuard runs. Do not claim P0.81 complete until the PR is merged and post-merge main inventory succeeds.

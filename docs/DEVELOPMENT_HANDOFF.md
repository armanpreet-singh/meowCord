# meowCord Development Handoff

**Last reviewed:** 2026-12-20
**Repository:** https://github.com/armanpreet-singh/meowCord
**Default branch:** `main`
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current task:** P0.83 remains blocked pending the project-owner licensing and distribution decision for the two repository-owned PoC workspace packages.

## Verified checkpoint

- **Latest verified main commit:** `842d63016c092ee47446a40b3e7cdb74abf50e50`.
- **Commit:** Merge PR [#117](https://github.com/armanpreet-singh/meowCord/pull/117), "docs: reconcile P0.93 completion and merge checkpoint".
- **Commit date:** 2026-12-20 12:01:35 UTC.
- **Merge author:** GitHub merge actor `FunctionFox-star`; committer `web-flow`.
- **Parents:** application checkpoint `fabfc83ab81b79e800c5744bccdb9dfb2155df49`; documentation branch head `08981d7db13f24b0c813d7d6d7d1c009b7239a22`.
- **Last completed evidence task:** P0.93, `serde_urlencoded 0.7.1`, PR #116 merged.
- **Active integration branch:** `main`. The P0.93 feature branch `audit/p0-93-serde-urlencoded-0-7-1-archive-source-evidence` was merged through PR #116.
- **Current blocked priority:** P0.83, the repository-owned PoC licensing/distribution decision; it requires an explicit project-owner decision. Do not invent or add license metadata.
**Current independent evidence task:** P0.94, `ident_case 1.0.1` archive/source provenance on branch `audit/p0-94-ident-case-1-0-1-archive-source-evidence`.

## P0.93 completed evidence

## P0.94 selected evidence task

- Selected from mainline Dependency License Inventory run [50622411234](https://github.com/armanpreet-singh/meowCord/actions/runs/50622411234), artifact [17364921688](https://github.com/armanpreet-singh/meowCord/actions/runs/50622411234/artifacts/17364921688), 18,444,604 bytes, SHA-256 `1b847e5c5a099de32f6719e6cc11a765445c4dadefa39c3ea12e5fa7229729a3`; inventory contains 839 OPEN review rows.
- Target: `livekit-windows / ident_case 1.0.1`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN.
- Cargo.lock SHA-256: `b9e0384b61958566e926dc50660321d12159025e767c18e043daf26b70104c39`; raw license expression `MIT/Apache-2.0`.
- One package candidate: `LICENSE`, SHA-256 `508a77d2e7b51d98adeed32648ad124b7b30241a8e70b2e72c99f92d8e5874d1`; captured text begins with MIT License terms. No native-build signal.
- Branch: `audit/p0-94-ident-case-1-0-1-archive-source-evidence`. Dedicated Windows archive/source validation and exact-head Inventory/LiveKit checks are pending.
- Preserve the raw separator, keep the queue row OPEN and do not infer a license choice from the single LICENSE file.


- Target: `livekit-windows / serde_urlencoded 0.7.1`; Cargo.lock and crate archive SHA-256 `d3491c14715ca2294c4d6a88f15e84739788c1d030eed8c110436aafdaa2f3fd`; archive size 12,822 bytes.
- Cargo VCS metadata pins `nox/serde_urlencoded` at commit `d8bc15d16adf6b3ba6ae46d199d7109cf5079efa`, repository root.
- All 16 non-generated published files crosswalk by size, SHA-256 and Git blob SHA-1; two generated Cargo metadata records are classified separately; both license candidates match inventory hashes; all 24 source manifest entries verify.
- Dedicated P0.93 Windows workflow [50620061496](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061496) passed 9/9.
- Exact PR-head Dependency License Inventory [50620061484](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061484) passed 294/294.
- Exact PR-head LiveKit Windows Audio PoC [50620061494](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061494) passed 31/31.
- PR artifact [17363742213](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061496/artifacts/17363742213), 71,580 bytes, SHA-256 `95b41e92c431bf2aa5ff77833e3c684fd547d1bd7e6e200abc70108f24d0c797`, was independently downloaded, digest-verified and ZIP-tested.
- Inventory artifact [17362939723](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061484/artifacts/17362939723), 18,444,605 bytes, SHA-256 `da17ad68fa43afe60faa55374f24987530b2940caa54c827f30a0aeb4a5a9580`, was independently downloaded and checked; it contains 839 OPEN records.

## P0.92 merged evidence

- Dedicated P0.92 push workflow [50491258719](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719) passed 10/10.
- Exact PR-head dedicated workflow [50492901867](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901867) passed.
- Exact PR-head Dependency License Inventory [50492901842](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901842) passed 294/294.
- Exact PR-head LiveKit Windows Audio PoC [50492901821](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901821) passed 31/31.
- Exact PR-head MergeGuard [50492901814](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901814) succeeded.
- Post-merge main Dependency License Inventory [50494018118](https://github.com/armanpreet-singh/meowCord/actions/runs/50494018118) passed.
- Post-merge main LiveKit Windows Audio PoC [50494018102](https://github.com/armanpreet-singh/meowCord/actions/runs/50494018102) passed 31/31, including format, check, tests, smoke test, Clippy, release link, DLL import validation and WebRTC provenance export.
- Post-merge MergeGuard [50495246584](https://github.com/armanpreet-singh/meowCord/actions/runs/50495246584) succeeded.
- The P0.92 push artifact [17310568518](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719/artifacts/17310568518), 77,068 bytes, SHA-256 `fd92be73180f459328fc74f4fa6eea58dff927c761c2f593a8fcd4510c9e08a7`, was independently digest-verified and ZIP-tested. Its 15,554-byte crate matches both Cargo.lock checksums; 11 original source files crosswalk to the pinned unsigned commit; two generated metadata files are classified separately; both license candidates match queue hashes; all 19 source manifest entries verify.

## Implementation status

The repository contains isolated proof-of-concepts, not a complete end-user app:

- `poc/livekit-windows`: LiveKit room join, microphone publication, device selection, remote audio subscription/playout path, mute/speaker controls and shutdown cleanup are implemented and CI-validated. Physical device enumeration, actual audible two-client communication, mute behavior and acoustic quality remain unverified on Windows hardware.
- `poc/slint-tokio-windows`: native Slint window and one-worker Tokio runtime PoC, cancellable task, event-loop result delivery and stale-result guards are implemented and CI-validated. Physical Windows launch/rendering, responsiveness, start/cancel/restart and close-during-work acceptance remain unverified.
- No integrated production app, Axum backend or production token service is established by the inspected root/source tree. Existing docs describe Axum/livekit-api as proposed server-side components.

## Open work and blockers

- **P0.83:** two P0 / WORKSPACE_LICENSE_DECISION / OPEN rows for `meowcord-livekit-windows-poc` and `meowcord-slint-tokio-poc`. Both package manifests omit license metadata and package-local license text; the repository lacks a root LICENSE and root Cargo.toml. Blocked on owner decision about rights, copyright holder and source/binary distribution scope.
- **P0.2:** physical Windows UI acceptance outstanding.
- **P0.3:** physical device/two-client voice acceptance outstanding.
- **P0.4:** combined acceptance blocked until P0.2 and P0.3 pass.
- **Dependency review:** P0.92's two P1 / LEGACY_SEPARATOR_SOURCE_TEXT rows remain OPEN with original raw `MIT/Apache-2.0`. The handoff and audit report 839 total package-review rows, all OPEN. Engineering evidence is not license selection or redistribution approval.
- **Native/WebRTC third-party notice and human license review:** outstanding.

## Testing and performance

- CI results above are verified GitHub Actions results on exact PR head and merge commit.
- Physical Windows acceptance has not been performed or demonstrated by those CI runs.
- No performance measurements apply to the P0.93 evidence-only task. Do not infer runtime performance from CI build times.

## Documentation status

- P0.92 evidence: `docs/P0-92_VERSION_CHECK_0_9_5_LICENSE_SOURCE_EVIDENCE.md`.
- P0.93 evidence: `docs/P0-93_SERDE_URLENCODED_0_7_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.94 evidence: `docs/P0-94_IDENT_CASE_1_0_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.83 decision gate: `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md`.
- Windows acceptance: `docs/WINDOWS_PHASE0_ACCEPTANCE.md`.
- Architecture evaluation: `docs/architecture/TECHNOLOGY_EVALUATION.md`.
- The previous handoff incorrectly showed P0.92 as open and cited pre-merge commit `c2c7c700811952c6e25635695e89196c90c24e88`; this update corrects that discrepancy from the PR, merge commit, source records and workflow runs.

## Exact next action

Complete the independent P0.94 `ident_case 1.0.1` archive and pinned-source evidence task, run its dedicated Windows validation plus the exact-head Dependency License Inventory and LiveKit Windows workflows, and record the resulting artifact/checkpoint in this handoff. P0.83 remains blocked until the project owner explicitly decides the repository-owned PoC licensing and distribution model; until then, do not edit those packages' license metadata or add a LICENSE file. Physical P0.2/P0.3 acceptance still requires a real Windows host and two configured LiveKit clients; do not mark those gates done from CI.

# meowCord Development Handoff

**Last reviewed:** 2026-12-20
**Repository:** https://github.com/armanpreet-singh/meowCord
**Default branch:** `main`
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current task:** P0.93, exact archive and pinned-source evidence for serde_urlencoded 0.7.1, on branch `audit/p0-93-serde-urlencoded-0-7-1-archive-source-evidence`. This independent evidence task proceeds while P0.83 remains blocked on the project-owner licensing decision.

## Verified checkpoint

- **Latest verified main commit:** `8168950bdcba07973e0b949084a3aa6c928b4a5f`.
- **Commit:** Merge PR [#115](https://github.com/armanpreet-singh/meowCord/pull/115), "audit: capture version_check 0.9.5 archive and source evidence".
- **Commit date:** 2026-12-19 13:37:38 UTC.
- **Commit author:** GitHub merge actor `FunctionFox-star`; committer `web-flow`.
- **Parents:** previous main `c2c7c700811952c6e25635695e89196c90c24e88`; feature head `4399a46f46062e74ad8e27abce851530a58836e6`.
- **Last completed evidence task:** P0.92, shared `version_check 0.9.5` archive/source evidence, PR #115 merged.
- **Blocked owner task:** P0.83, repository-owned licensing/distribution decision for the two Windows PoC workspace packages. This remains blocked pending an explicit project-owner decision; do not choose or invent a license.
- **Active integration branch:** `main`. **Active feature branch:** `audit/p0-93-serde-urlencoded-0-7-1-archive-source-evidence`, based on `eb7a3e3bf472bfd0f9659d4d9c4e70d85b02e5ca`. P0.92's feature branch was merged by PR #115.
- **Latest relevant PR:** [#115](https://github.com/armanpreet-singh/meowCord/pull/115), merged.

## P0.93 current task

- Selected from mainline inventory artifact [17312715390](https://github.com/armanpreet-singh/meowCord/actions/runs/50494018118/artifacts/17312715390), SHA-256 `b6f03ee924b899a86db86986601c162cae1777c3a83c688681d89e5d554e19a3`.
- Exact target: `livekit-windows / serde_urlencoded 0.7.1`, Cargo.lock SHA-256 `d3491c14715ca2294c4d6a88f15e84739788c1d030eed8c110436aafdaa2f3fd`.
- Raw Cargo license value: `MIT/Apache-2.0`; candidates: `LICENSE-APACHE` and `LICENSE-MIT`; native build signal: false.
- Dedicated P0.93 archive/source workflow, exact-head inventory and LiveKit validation are being added. Results remain pending until GitHub Actions verifies them.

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
- No performance measurements apply to the P0.92 evidence-only task. Do not infer runtime performance from CI build times.

## Documentation status

- P0.92 evidence: `docs/P0-92_VERSION_CHECK_0_9_5_LICENSE_SOURCE_EVIDENCE.md`.
- P0.83 decision gate: `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md`.
- Windows acceptance: `docs/WINDOWS_PHASE0_ACCEPTANCE.md`.
- Architecture evaluation: `docs/architecture/TECHNOLOGY_EVALUATION.md`.
- The previous handoff incorrectly showed P0.92 as open and cited pre-merge commit `c2c7c700811952c6e25635695e89196c90c24e88`; this update corrects that discrepancy from the PR, merge commit, source records and workflow runs.

## Exact next action

Obtain and record the project owner's explicit licensing and distribution decision for both repository-owned PoC packages. Until that decision exists, do not edit Cargo license metadata or add a LICENSE file. After the decision, implement only the corresponding root/package notice and manifest updates, regenerate the dependency inventory, verify that both P0.83 queue rows contain the correct evidence, then run the Windows inventory and LiveKit workflows. In parallel, physical P0.2/P0.3 acceptance requires a real Windows host and two configured LiveKit clients; do not mark those gates done from CI.

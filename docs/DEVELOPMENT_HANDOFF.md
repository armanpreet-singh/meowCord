# meowCord Development Handoff

**Last reviewed:** 2026-12-22
**Repository:** https://github.com/armanpreet-singh/meowCord
**Default branch:** `main`
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current status:** P0.95 is complete and merged. No subsequent dependency-evidence package has been selected. P0.83 remains blocked pending the project-owner licensing and distribution decision for the two repository-owned PoC workspace packages; physical Windows acceptance for P0.2 and P0.3 is still outstanding.

## Verified checkpoint

- **Latest completed implementation/evidence task:** P0.95, `winapi 0.3.9` and both Windows GNU helper packages, PR [#120](https://github.com/armanpreet-singh/meowCord/pull/120), merge commit `12c90997faea6cccdd99ba42ba8719e0b7302304`, feature head `65c414ed86d07c09d1e4947b7e20be3322523984`.
- **Documentation reconciliation lineage:** PR [#121](https://github.com/armanpreet-singh/meowCord/pull/121) merged as `1968b204286d10e09b8661f75aec35034989c892`; PR [#122](https://github.com/armanpreet-singh/meowCord/pull/122) then merged as `2e315e49ea767d421470ded8b7fa95edf910a521` on 2026-12-22 08:30:34 UTC. Both were documentation-only updates; neither changed source code, manifests, dependencies, lockfiles or runtime behavior.
- The current `main` branch tip is live GitHub state. Because a documentation commit cannot include its own resulting merge SHA, read the `main` branch ref when resuming rather than treating a SHA copied into this file as current.
- **Active integration branch:** `main`. The P0.95 evidence branch remains retained at its merged feature head `65c414ed86d07c09d1e4947b7e20be3322523984`; no historical branch was force-pushed or deleted.
- **Current blocked priority:** P0.83, the repository-owned PoC licensing/distribution decision; it requires an explicit project-owner decision. Do not invent or add license metadata.


## PR #121 post-merge verification

- PR [#121](https://github.com/armanpreet-singh/meowCord/pull/121) merged as `1968b204286d10e09b8661f75aec35034989c892` on 2026-12-22 07:43:07 UTC.
- Exact-head P0.95 Windows evidence [51000461712](https://github.com/armanpreet-singh/meowCord/actions/runs/51000461712), Dependency License Inventory [51000461436](https://github.com/armanpreet-singh/meowCord/actions/runs/51000461436), and LiveKit Windows [51000461365](https://github.com/armanpreet-singh/meowCord/actions/runs/51000461365) all passed on `45a5fcd9d5d51d1a1fa42d162429ea9a2a7c0a27`.
- Post-merge main Dependency License Inventory [51002949847](https://github.com/armanpreet-singh/meowCord/actions/runs/51002949847) and LiveKit Windows [51002949916](https://github.com/armanpreet-singh/meowCord/actions/runs/51002949916) passed on merge commit `1968b204286d10e09b8661f75aec35034989c892`. MergeGuard post-merge runs [51004035015](https://github.com/armanpreet-singh/meowCord/actions/runs/51004035015) and [51005044337](https://github.com/armanpreet-singh/meowCord/actions/runs/51005044337) succeeded.
- At the PR #121 reconciliation checkpoint, no open PRs remained. The historical P0.95 feature branch remains retained; no branch was force-pushed or deleted.

## PR #122 documentation checkpoint verification

- PR [#122](https://github.com/armanpreet-singh/meowCord/pull/122) merged as `2e315e49ea767d421470ded8b7fa95edf910a521` on 2026-12-22 08:30:34 UTC. It updates only this handoff and `ROADMAP.md`.
- Exact-head Dependency License Inventory [51009362865](https://github.com/armanpreet-singh/meowCord/actions/runs/51009362865), LiveKit Windows [51009362756](https://github.com/armanpreet-singh/meowCord/actions/runs/51009362756), and MergeGuard [51009362835](https://github.com/armanpreet-singh/meowCord/actions/runs/51009362835) all succeeded on PR head `6f45dedc7facc48aa6f744708fffb788d1e0cb4d`.
- Post-merge main Dependency License Inventory [51011283664](https://github.com/armanpreet-singh/meowCord/actions/runs/51011283664) and MergeGuard [51013146587](https://github.com/armanpreet-singh/meowCord/actions/runs/51013146587) succeeded on merge commit `2e315e49ea767d421470ded8b7fa95edf910a521`. No post-merge LiveKit Windows run was observed for this documentation-only merge.
- Fresh repository inspection found no open PRs or issues. The next resume must still read the live `main` ref.

## P0.95 selected evidence task

- Selected from post-merge mainline Inventory artifact [17368093368](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832841/artifacts/17368093368), 18,444,599 bytes, SHA-256 acb758dcbf35b3380c7eb8888c83418cf982b8d13673a814b8033d586033b7ff; the generated queue has 839 rows, all OPEN.
- Root package: livekit-windows / winapi 0.3.9, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN; Cargo.lock SHA-256 5c839a674fcd7a98952e593242ea400abe93992746761e38641405d28b00f419; raw MIT/Apache-2.0; candidates LICENSE-APACHE SHA-256 b40930bbcf80744c86c46a12bc9da056641d722716c378f5659b9e555ef833e1 and LICENSE-MIT SHA-256 ce7bc3499fee93d5022ef430d5e4201e79a6d9154f3974e42f41349f0569e09b.
- GNU helpers: winapi-i686-pc-windows-gnu 0.4.0, checksum ac3b87c63620426dd9b991e5ce0329eff545bccbbb34f3be09ff6fb6ab51b7b6; winapi-x86_64-pc-windows-gnu 0.4.0, checksum 712e227841d057c1ee1cd2fb22fa7e5a5461ae8e48fa2ca79ec42cfc1931183f. Both are P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN and have zero package-local candidates in inventory.
- Upstream tag 0.3.9 resolves to signature-verified commit retep998/winapi-rs@796a8e6c2971dc2ff1bcff166e6671284f9b5b6b; Cargo VCS paths are root, i686 and x86_64.
- All three queue rows show custom-build. The build audit separates root MSVC system-library link metadata from GNU helper import-archive package payloads. The helpers target GNU architectures and are not asserted as part of the current x86_64 MSVC app link.
- Dedicated Windows archive/source/build validation and exact-head Inventory, LiveKit Windows and MergeGuard checks passed on the final feature head. Post-merge Inventory, LiveKit Windows and MergeGuard also passed on main. The verified runs are recorded in the P0.95 completion section below.

## P0.95 completed evidence

- PR [#120](https://github.com/armanpreet-singh/meowCord/pull/120) merged as `12c90997faea6cccdd99ba42ba8719e0b7302304`; final feature head `65c414ed86d07c09d1e4947b7e20be3322523984`.
- Dedicated Windows workflow passed on push [50828764545](https://github.com/armanpreet-singh/meowCord/actions/runs/50828764545) and exact PR head [50828777949](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777949). Exact-head Inventory [50828777999](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777999), LiveKit Windows [50828777917](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777917), and MergeGuard [50828777901](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777901) passed.
- Post-merge on main SHA `12c90997faea6cccdd99ba42ba8719e0b7302304`, Inventory [50831695852](https://github.com/armanpreet-singh/meowCord/actions/runs/50831695852), LiveKit Windows [50831695827](https://github.com/armanpreet-singh/meowCord/actions/runs/50831695827), and MergeGuard [50833771304](https://github.com/armanpreet-singh/meowCord/actions/runs/50833771304) passed.
- Exact-head evidence artifact [17450146130](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777949/artifacts/17450146130), 17,725,823 bytes, GitHub-reported SHA-256 `2837d27679a7af365bc64c4aeb19f4a23d1b4c387c6d30ebdd85952d8ea2ad86`. It was not independently downloaded and digest-verified during this session.
- All three archive checksums, source identities, non-generated package-file Git crosswalks, and build/link behavior were validated by the passing dedicated workflow. Keep all three P1 package rows OPEN and raw `MIT/Apache-2.0` unresolved; this is not legal clearance or redistribution approval.

## P0.94 completed evidence

- PR [#119](https://github.com/armanpreet-singh/meowCord/pull/119) merged as c5589ec6675bf16e117c4bd01b6c3fb550c154d2. Dedicated evidence [50629412778](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412778) passed, Inventory [50629412761](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412761) passed 294/294, LiveKit Windows [50629412759](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412759) passed 31/31 and MergeGuard [50629412738](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412738) succeeded.
- The 8,084-byte crate matches its lock checksum; all seven non-generated files crosswalk to RazrFalcon/unicode-vo commit f163f6cc40436cf793742607048273fbb8834fbd; two generated Cargo metadata records are separate.
- Dedicated artifact [17367615261](https://github.com/armanpreet-singh/meowCord/actions/runs/50628799206/artifacts/17367615261), 47,493 bytes, SHA-256 8325cabdaf594bfb3e3b2284c89f6808b18c67b264af62c18d3bf18eaab5b272.
- Post-merge Inventory [50630832841](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832841) passed 294/294 and LiveKit Windows [50630832875](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832875) passed 31/31. The P1 review row remains OPEN.

## P0.93 completed evidence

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
- No performance measurements apply to P0.95, which is dependency provenance/build-behavior evidence only. Do not infer runtime performance from CI build times.

## Documentation status

- P0.92 evidence: `docs/P0-92_VERSION_CHECK_0_9_5_LICENSE_SOURCE_EVIDENCE.md`.
- P0.93 evidence: `docs/P0-93_SERDE_URLENCODED_0_7_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.94 evidence: `docs/P0-94_UNICODE_VO_0_1_0_LICENSE_SOURCE_EVIDENCE.md`.
- P0.95 evidence: `docs/P0-95_WINAPI_0_3_9_FAMILY_LICENSE_SOURCE_BUILD_EVIDENCE.md`.
- P0.83 decision gate: `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md`.
- Windows acceptance: `docs/WINDOWS_PHASE0_ACCEPTANCE.md`.
- Architecture evaluation: `docs/architecture/TECHNOLOGY_EVALUATION.md`.
- The previous handoff incorrectly showed P0.92 as open and cited pre-merge commit `c2c7c700811952c6e25635695e89196c90c24e88`; this update corrects that discrepancy from the PR, merge commit, source records and workflow runs.

## Exact next action

P0.95 is complete; do not repeat it. The next executable acceptance work is on a physical Windows 10/11 host: run `pwsh -NoProfile -File scripts/windows/Invoke-Phase0Acceptance.ps1`, complete the Slint UI lifecycle checks (P0.2), enumerate actual audio devices and perform the two-client LiveKit tests (P0.3), then record the host report without secrets or unnecessary device identifiers. P0.4 remains blocked until P0.2 and P0.3 pass. P0.83 cannot proceed until the project owner records the rights, copyright-holder and source/binary distribution decision; do not add license metadata or LICENSE files before that decision. No P0.96 package has been selected in the current roadmap/inventory evidence, so do not invent one. All dependency review rows and human native/WebRTC notice review remain open.

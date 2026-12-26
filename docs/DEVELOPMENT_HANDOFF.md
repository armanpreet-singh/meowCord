# meowCord Development Handoff

**Last reviewed:** 2026-12-26
**Repository:** https://github.com/armanpreet-singh/meowCord
**Default branch:** `main`
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current status:** P0.107 `rustc-hash 1.1.0` merged in PR [#153](https://github.com/armanpreet-singh/meowCord/pull/153) as `3e5548949b088dbcdb7c5054759a9e25b091a5f1`. Exact-head P0.107 evidence, Dependency License Inventory (295/295), LiveKit Windows, workflow YAML/actionlint and MergeGuard passed. Post-merge main inventory [51921033060](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060) passed 295/295; artifact [17901497279](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060/artifacts/17901497279) was independently digest- and ZIP-verified. P0.108 `scoped-tls 1.0.1` is the active P1 archive/source evidence task on `audit/p0-108-scoped-tls-1-0-1-archive-source-evidence`. Its initial dedicated Windows capture passed; after correcting the source-identity tag label from the inherited `V2_0_1` marker to `V1_0_1`, corrected-head validation is running. Preserve raw `MIT/Apache-2.0` and keep the P1 human review OPEN. P0.3 two-client voice/lifecycle acceptance remains outstanding; P0.4 is blocked. Slint attribution remains a binary-distribution gate.

## Verified checkpoint
## Mainline dependency-inventory failure resolved

- **Root cause:** Main Dependency License Inventory run [51727096870](https://github.com/armanpreet-singh/meowCord/actions/runs/51727096870) failed at the Skia 0.157.0 release metadata lookup. `Export-Skia157UpstreamSourceEvidence.ps1` called the unauthenticated GitHub REST API for the separate `rust-skia/skia-binaries` repository and hit the API rate limit. This was a CI evidence-fetch failure, not a Rust application build failure.
- **Fix:** PR [#141](https://github.com/armanpreet-singh/meowCord/pull/141) merged on 2026-12-25 08:02:29 UTC as `21a3663ca30a28973b902609c3f2db88413c3d1e`. It removed the cross-repository REST API call, committed a pinned snapshot for Skia release `0.157.0` (152 total assets and the complete 15-entry Windows x64 MSVC subset), validated the snapshot and candidate metadata, and rebuilt `Test-Skia157EvidenceScripts.ps1` after fixing an unterminated regex assertion.
- **Proof on PR head:** Dependency License Inventory run [51751170681](https://github.com/armanpreet-singh/meowCord/actions/runs/51751170681) and workflow-YAML validation [51751170768](https://github.com/armanpreet-singh/meowCord/actions/runs/51751170768) passed on final PR head `526f2fc416ffcaded201a74c9466d62f810b9a56`. The Skia step 283 passed; no failure remained.
- **Proof on main:** Post-merge push run [51751939933](https://github.com/armanpreet-singh/meowCord/actions/runs/51751939933) passed **294/294 steps** on merge commit `21a3663ca30a28973b902609c3f2db88413c3d1e`. Skia step 283 passed on main, followed by SPDX validation, source-license verification, native-build footprint, queue generation and regression test.
- **Verified main artifact:** [17835721142](https://github.com/armanpreet-singh/meowCord/actions/runs/51751939933/artifacts/17835721142), 18,687,688 bytes, SHA-256 `ec52ddb0816520e7b8e9bea6d47290ab3a7a0f225db3db4f874e8e42c8d99f3f`; independent download matched GitHub's digest and ZIP integrity passed. Queue: 839 OPEN rows, 45 P1 / 88 P2 / 706 P3. No package-review disposition was changed.
- Skia metadata scope: the snapshot records all 15 Windows x64 MSVC assets from the 152-asset release, the selected candidate's exact size/digest, and zero static-key entries in that Windows subset. It is release metadata only; no Skia binary bytes were downloaded and no runtime renderer setting changed.

- **Latest completed dependency-evidence task:** P0.102 `downcast-rs 1.2.1`, PR [#146](https://github.com/armanpreet-singh/meowCord/pull/146), merged as `8934fa934fd6f55ac1bf4dd8efbae458e88fb95d` on 2026-12-25. Exact-head archive/source evidence, inventory, LiveKit Windows, workflow syntax and MergeGuard passed; dedicated evidence artifact [17841964987](https://github.com/armanpreet-singh/meowCord/actions/runs/51771387246/artifacts/17841964987), 66,460 bytes, SHA-256 `14df13246f99fa1b85ee48b3f59586c8758bb91c978972964a842488d6b22550`.
- **Documentation reconciliation lineage:** PR [#121](https://github.com/armanpreet-singh/meowCord/pull/121) merged as `1968b204286d10e09b8661f75aec35034989c892`; PR [#122](https://github.com/armanpreet-singh/meowCord/pull/122) then merged as `2e315e49ea767d421470ded8b7fa95edf910a521` on 2026-12-22 08:30:34 UTC. Both were documentation-only updates; neither changed source code, manifests, dependencies, lockfiles or runtime behavior. PR [#123](https://github.com/armanpreet-singh/meowCord/pull/123) then corrected the stale checkpoint lineage and merged as `677f82522d109d6aae103e1d2c00637abd6dd025`.
- Current verified `main` tip: `21a3663ca30a28973b902609c3f2db88413c3d1e` (PR #141 merge). The post-merge Dependency License Inventory [51751939933](https://github.com/armanpreet-singh/meowCord/actions/runs/51751939933) completed successfully; read the live ref when resuming.
- **Active integration branch:** `main`. The P0.95 evidence branch remains retained at its merged feature head `65c414ed86d07c09d1e4947b7e20be3322523984`; no historical branch was force-pushed or deleted.
- **Current licensing status:** P0.83 project-owned MIT decision is complete. P0.97 through P0.107 archive/source evidence tasks are merged; corresponding P1 human review rows remain OPEN. P0.107 preserves raw `Apache-2.0/MIT` and a mirror-backed seven-file crosswalk; its P1 row stays OPEN. P0.108 targets `scoped-tls 1.0.1`, raw `MIT/Apache-2.0`, with two package-local candidates and an upstream README that explicitly describes Apache-2.0 or MIT at the recipient's option. Do not infer a license operator or close its P1 review based on evidence capture. Slint AboutSlint/badge attribution remains required before binary distribution.


## PR #121 post-merge verification

- PR [#121](https://github.com/armanpreet-singh/meowCord/pull/121) merged as `1968b204286d10e09b8661f75aec35034989c892` on 2026-12-22 07:43:07 UTC.
- Exact-head P0.95 Windows evidence [51000461712](https://github.com/armanpreet-singh/meowCord/actions/runs/51000461712), Dependency License Inventory [51000461436](https://github.com/armanpreet-singh/meowCord/actions/runs/51000461436), and LiveKit Windows [51000461365](https://github.com/armanpreet-singh/meowCord/actions/runs/51000461365) all passed on `45a5fcd9d5d51d1a1fa42d162429ea9a2a7c0a27`.
- Post-merge main Dependency License Inventory [51002949847](https://github.com/armanpreet-singh/meowCord/actions/runs/51002949847) and LiveKit Windows [51002949916](https://github.com/armanpreet-singh/meowCord/actions/runs/51002949916) passed on merge commit `1968b204286d10e09b8661f75aec35034989c892`. MergeGuard post-merge runs [51004035015](https://github.com/armanpreet-singh/meowCord/actions/runs/51004035015) and [51005044337](https://github.com/armanpreet-singh/meowCord/actions/runs/51005044337) succeeded.
- At the PR #121 reconciliation checkpoint, no open PRs remained. The historical P0.95 feature branch remains retained; no branch was force-pushed or deleted.

## PR #123 handoff correction

- PR [#123](https://github.com/armanpreet-singh/meowCord/pull/123) merged as `677f82522d109d6aae103e1d2c00637abd6dd025` on 2026-12-22 09:03:30 UTC. It records PR #122's merge and removes the self-referential assumption that a handoff file can contain its own future merge SHA.
- When resuming, read the live `main` ref rather than trusting a SHA copied into this file.

## P0.96 completed evidence

- PR [#124](https://github.com/armanpreet-singh/meowCord/pull/124) merged as `2bb7ab0f2149f8e7c9d1294f92328a8eb573fc5c`. Final exact-head push [51021087078](https://github.com/armanpreet-singh/meowCord/actions/runs/51021087078), PR [51021096301](https://github.com/armanpreet-singh/meowCord/actions/runs/51021096301), and MergeGuard [51021115523](https://github.com/armanpreet-singh/meowCord/actions/runs/51021115523) passed on `f1bb048072ae9d1d9f21d3826d834076bc491204`.
- Final exact-head P0.96 artifact [17531561898](https://github.com/armanpreet-singh/meowCord/actions/runs/51021096301/artifacts/17531561898), 7,049,854 bytes, GitHub SHA-256 `8964b991e3bcccc03b4860f41ea43afa4a255ed06a7beef898bd335e6837adfd`, was independently downloaded, digest-verified and ZIP-tested. Its archive comparison CSV has 39 `EXACT_ROOT_LICENSE_TEXT` rows and zero pending placeholders.
- All thirteen locked Slint 1.19.1 crate archives matched Cargo.lock; all thirteen original manifests matched the pinned upstream release; all 39 package-local source license symlinks resolved; and all 39 archive copies were byte-identical to the pinned root license texts. The upstream commit `5d235f5fbf237c74d18c1c6af4dd1821fe46acd0` is unsigned according to GitHub. No signature authenticity or legal clearance is claimed.
- The target-specific `x86_64-pc-windows-msvc` normal/build Cargo tree includes ten of the thirteen Slint lockfile packages. `i-slint-backend-linuxkms`, `i-slint-backend-testing`, and `i-slint-renderer-skia` were not in that closure; lockfile presence is not treated as link/shipping evidence.
- Keep all thirteen P1 custom-reference rows OPEN pending human licensing review and the intended distribution decision. See `docs/P0-96_SLINT_1_19_1_LICENSE_SOURCE_EVIDENCE.md`.

## Nested package LICENSES inventory correction

- PR [#126](https://github.com/armanpreet-singh/meowCord/pull/126) merged as `30ef10e5dfe2dbb66f86989c7719e6359bb221eb`. The inventory exporter now captures regular files below package `LICENSES/` directories in addition to package-root license/notice files and declared `license_file` paths.
- PR [#127](https://github.com/armanpreet-singh/meowCord/pull/127) merged as `73b083ba87357dc9291c9bbee199baae949e3ebe`, aligning the main inventory workflow guard with additional package notices. PR [#128](https://github.com/armanpreet-singh/meowCord/pull/128) merged as `798d91573989f0661f60fec00c4fedf9586f2a82`, enabling the dedicated regression and actionlint checks on `main` pushes.
- The post-merge main regression [51025538810](https://github.com/armanpreet-singh/meowCord/actions/runs/51025538810) and main actionlint validation [51025538896](https://github.com/armanpreet-singh/meowCord/actions/runs/51025538896) passed. Artifact [17531908681](https://github.com/armanpreet-singh/meowCord/actions/runs/51025538810/artifacts/17531908681), 3,367,795 bytes, SHA-256 `e6ae443fe9d56c5b1cf648672410f4feaee6a5691dcd04b6555f8e6f85b913ca`, was independently downloaded, digest-verified and ZIP-tested.
- The refreshed queue still contains 839 rows. All thirteen Slint 1.19.1 rows now have `P1 / CUSTOM_REFERENCE_TEXT_MATCH / OPEN`; the inventory captured 43 Slint license/notice files across those packages. Individual package evidence counts range from three to six because additional upstream notices are preserved. This is evidence availability, not license selection or compatibility approval.
- The legacy `dependency-license-inventory.yml` push check has continued to emit a no-job failure on main, so it is not treated as a collector run. The dedicated `dependency-inventory-license-regression.yml` is the verified full inventory/queue run on main.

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

- `poc/livekit-windows`: LiveKit room join, microphone publication, device selection, remote audio subscription/playout path, mute/speaker controls and shutdown cleanup are implemented and CI-validated. On 2026-12-23 the project owner's Windows 10 Enterprise laptop successfully enumerated its microphone and speaker and passed all twelve environment preflight cases. Actual room join, remote microphone publication, audible two-client playback, mute propagation, disconnect lifecycle and acoustic quality remain unverified.
- `poc/slint-tokio-windows`: native Slint window and one-worker Tokio runtime PoC, cancellable task, event-loop result delivery and stale-result guards are implemented and CI-validated. On 2026-12-23 the project owner reported successful physical Windows launch, responsiveness, task completion, start/cancel, task replacement/restart and close-during-work checks. This is a manual tester report; the scripted Phase 0 collector report was not supplied.
- No integrated production app, Axum backend or production token service is established by the inspected root/source tree. Existing docs describe Axum/livekit-api as proposed server-side components.

## Completed owner decision and package license validation

- **P0.83 complete:** original MeowCord-authored code and both PoC packages use MIT with Copyright © 2027 Armanpreet Singh; Slint 1.19.1 uses the separately selected Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0 when integrated into the app.
- PR [#131](https://github.com/armanpreet-singh/meowCord/pull/131) merged as `b55e2ed5f179709de88f7409f8aaf3c81be69cf9` and applied the root/package MIT texts and Cargo declarations. PR [#132](https://github.com/armanpreet-singh/meowCord/pull/132) merged as `f41eaaa50aab15ab6c93ce5a95373ecfe765483d` and corrected the dedicated inventory regression triggers, added first-party MIT/SPDX/license-evidence assertions, and connected it to MergeGuard.
- Exact-head inventory [51544350783](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350783) and post-merge main inventory [51544788270](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270) both passed. Workflow syntax validation passed on the exact PR head [51544350779](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350779) and on main [51544788512](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788512). The exact-head and post-merge inventory artifacts are [17751480895](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350783/artifacts/17751480895) and [17751267237](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270/artifacts/17751267237).
- The regression asserts exactly one workspace inventory row for each PoC package, the `MIT` license expression, one package-local `LICENSE` evidence record, and an SPDX `VALID` result using `MIT`. The root and two package-local license files also have identical content and SHA-1 blob `dc7e2ee6c0d2018604c89d6286bf98858fc8d556`.
- The Slint attribution requirement remains a separate binary-distribution gate. P0.83 completion does not clear third-party dependency reviews, native/WebRTC notices, or legal compatibility questions.

## P0.97 bitflags 1.3.2 evidence complete; human review open

## P0.98 filetime 0.2.30 archive/source evidence merged; human review open
- Selected from post-merge Dependency License Inventory run [51544788270](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270), artifact [17751267237](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270/artifacts/17751267237). The 3,369,716-byte ZIP was inspected; its 839-row review queue is all OPEN (45 P1, 88 P2, 706 P3).
- Target row: `slint-tokio / filetime 0.2.30`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. It contains two inventory-captured license candidates: `LICENSE-APACHE` SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` and `LICENSE-MIT` SHA-256 `378f5840b258e2779c39418f3f2d7b2ba96f1c7917dd6be0713f88305dbda397`.
- Current main and the inventory-checkpoint commit have the same Slint/Tokio Cargo.lock blob `516bcf2eace9e3a4c008f18154aa97d11b03534b`. The single lock row is version `0.2.30`, registry source crates.io, checksum `e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7`.
- The inventory marks a custom-build signal and the package is present in the `x86_64-pc-windows-msvc` footprint. The pinned upstream release tag `0.2.30` resolves to `alexcrichton/filetime@13bf4e976d2488444a9c0245fe05bf177126cb28`; GitHub reports that commit unsigned. At that commit, `Cargo.toml` keeps the raw `MIT/Apache-2.0` expression, `README.md` states the project is licensed under either license at the user's option, and `build.rs` checks the rustc minor version and emits a cfg for rustc 1.99+. This is a source-evidence lead, not a license conclusion. The build-script signal alone is not proof of a linked native payload.
- P0.98 acceptance scope completed: exact archive checksum verification, package identity and VCS corroboration, license-file preservation, complete published-file crosswalk, custom-build source inspection, positive/negative PowerShell fixtures, and dedicated Windows evidence workflow. No Cargo manifest, lockfile, dependency declaration or runtime source changed.
- Branch-push Windows run [51550793832](https://github.com/armanpreet-singh/meowCord/actions/runs/51550793832) passed all fixtures and evidence steps. Artifact [17752444550](https://github.com/armanpreet-singh/meowCord/actions/runs/51550793832/artifacts/17752444550), 78,816 bytes, SHA-256 `33d7613fac29c886fa8ade79ef60739e5b9389ea8c276df4407658a9e3b2febd`, was independently downloaded, checksum-verified and ZIP-tested.
- Exact archive SHA-256 is `e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7`, equal to the Slint/Tokio Cargo.lock checksum. The 17,688-byte published crate contains 20 archive members.
- Complete source crosswalk: 17/17 original published members match the immutable release tree by byte size, SHA-256 and Git blob SHA-1; three generated Cargo metadata files are separately classified. Cargo VCS metadata and pinned tag identify `alexcrichton/filetime@13bf4e976d2488444a9c0245fe05bf177126cb28`.
- Both published license candidates match the pinned source: LICENSE-APACHE SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`; LICENSE-MIT SHA-256 `378f5840b258e2779c39418f3f2d7b2ba96f1c7917dd6be0713f88305dbda397`.
- The published/pinned build.rs SHA-256 is `05d8ed648915ea7705859e95bd692d0083b80163e3c89cd24e5f69b1a30955ff`. It probes the Rust compiler version and emits the rust_199 cfg. No native link directive, cc::Build or cmake::Config usage was observed in this file. This is a static build-script finding only, not a complete native-link audit.
- PR [#136](https://github.com/armanpreet-singh/meowCord/pull/136) merged to `main` as `011b1fd6f6fc3631fac3ea4d1eccecb9a1ed4dc1`. Its feature branch `audit/p0-98-filetime-0-2-30-archive-source-evidence` is retained at merged head `218c2b6f741bc6e2a01f64aff813e20b6a793c0a`.


- PR [#134](https://github.com/armanpreet-singh/meowCord/pull/134) merged as `18e041f34dd6509ba82bacc59164f82c5a311180`.
- Exact PR-head Windows workflow [51547541298](https://github.com/armanpreet-singh/meowCord/actions/runs/51547541298) passed and uploaded artifact [17752241847](https://github.com/armanpreet-singh/meowCord/actions/runs/51547541298/artifacts/17752241847). The archive SHA-256 matches the single Slint/Tokio Cargo.lock package checksum; Cargo VCS metadata pins `bitflags/bitflags@ed185cfb1c447c1b4bd6ac021c9ec3bb02c9e2f2`; 36 original archive files match the immutable Git tree by size/SHA-256/Git blob SHA-1, with two generated metadata rows classified separately. Both package-local license files match the pinned tree.
- Keep the package's raw Cargo expression `MIT/Apache-2.0` unchanged and the P1 / LEGACY_SEPARATOR_SOURCE_TEXT review row OPEN. Evidence capture is not license interpretation, compatibility approval or redistribution clearance. See `docs/P0-97_BITFLAGS_1_3_2_LICENSE_SOURCE_EVIDENCE.md`.

## P0.99 minimal-lexical 0.2.1 archive/source evidence merged; human review open

- Selected from verified Dependency License Inventory run [51722439166](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166), artifact [17824196328](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166/artifacts/17824196328). The 18,701,966-byte inventory ZIP SHA-256 `106e6446118ccc528e85251796a3e838d38bcec8624b959756620f0f0f83ceb7` matched GitHub's digest and ZIP integrity passed. Queue: 839 OPEN rows (45 P1, 88 P2, 706 P3).
- Target: `slint-tokio / minimal-lexical 0.2.1`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN, raw `MIT/Apache-2.0`; Cargo.lock checksum `68354c5c6bd36d73ff3feceb05efa59b6acb7626617f4962be322a825e61f79a`.
- Upstream tag `v0.2.1` and archive `.cargo_vcs_info.json` both identify `Alexhuszagh/minimal-lexical@e997c46656ebe83e696b866bd954da1fa3f64eef`, repository root.
- Published archive size 94,841 bytes and SHA-256 exactly match Cargo.lock. It contains 57 members: 55 original published files match the immutable upstream tree by byte size, SHA-256 and Git blob SHA-1; two generated Cargo metadata files are classified separately.
- Three package-local candidates were captured and match the upstream tree: `LICENSE-APACHE` SHA-256 `8173d5c29b4f956d532781d2b86e4e30f83e6b7878dce18c919451d6ba707c90`; `LICENSE-MIT` SHA-256 `23f18e03dc49df91622fe2a76176497404e46ced8a715d9d2b67a7446571cca3`; `LICENSE.md` SHA-256 `dbe1fff0fb1314b6af94f161511406275cf01c5a32441fbf24528a57a051d599`.
- `LICENSE.md` records BSD 3-Clause notice text for Go-derived `src/bellerophon.rs`, sourced from `golang/go@b10849fbb97a2244c086991b4623ae9f32c212d0/src/strconv/extfloat.go`, used if the `compact` feature is enabled. It is recorded as scoped third-party notice provenance, not a package-wide license conclusion.
- No `build.rs` is present in the published archive, and the refreshed queue has no native-build signal. This does not establish full transitive runtime/native-link absence.
- Exact PR-head Windows workflow [51724528628](https://github.com/armanpreet-singh/meowCord/actions/runs/51724528628) passed all steps. Exact-head artifact [17824652115](https://github.com/armanpreet-singh/meowCord/actions/runs/51724528628/artifacts/17824652115), 365,244 bytes, SHA-256 `1154ac906e747b5bff248f8af78ec5cfe810545d096e46dbc25f9db978d699b4`, was independently downloaded and ZIP-tested. PR #139 merged to `main` as `5e399006821bfe62b30db1c678ab6bbeb9bbc1ed`.
- Preserve raw `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`; the P1 human review remains OPEN. Evidence is not license approval, SPDX normalization or redistribution clearance. See `docs/P0-99_MINIMAL_LEXICAL_0_2_1_LICENSE_SOURCE_EVIDENCE.md`.

## P0.103 verified evidence result

- **Active task:** P0.103, `slint-tokio / foreign-types 0.5.0`, PR [#147](https://github.com/armanpreet-singh/meowCord/pull/147), branch `audit/p0-103-foreign-types-0-5-0-license-source-evidence`.
- **Latest code head at verification:** `59131aeff043cfa947e7188e6626f4c13704acdb`; parent `efebda0776ac64e7feadb3184585ee2888dcd9eb`. The latest code commit expands the offline fixture to all six original published files and all three upstream symlinks. The subsequent handoff/roadmap/evidence-note commit is documentation-only.
- **Windows CI:** exact PR run [51784212820](https://github.com/armanpreet-singh/meowCord/actions/runs/51784212820) passed all steps, including the script/fixture tests, production archive/source capture and artifact upload. Push run [51784205972](https://github.com/armanpreet-singh/meowCord/actions/runs/51784205972) also passed.
- **Artifact:** [17847384207](https://github.com/armanpreet-singh/meowCord/actions/runs/51784212820/artifacts/17847384207), 47,489 bytes, independently downloaded and ZIP-tested; SHA-256 `86521ef06dd208f3676e091a26b2a81ec556e519e0ea91c1644f44c07d6479fa`.
- **Archive:** `foreign-types-0.5.0.crate`, 7,824 bytes; SHA-256 equals Cargo.lock checksum `d737d9aa519fb7b749cbc3b962edcf310a8dd1f4b67c91c4f83975dbdd17d965`.
- **Crosswalk:** 8 archive members; 6 original members match the immutable upstream commit `c5a90ed3f39dd5fe8b5af6e9cee1bc446746272c` and 2 generated Cargo metadata members are separated. The Apache license, MIT license and README package entries are symlinks; the link blobs and resolved root-file targets are retained.
- **Source-path correction:** `.cargo_vcs_info.json` gives the pinned commit but omits optional `path_in_vcs`; exporter preserves `foreign-types/` and rejects a conflicting explicit path. Symlink resolution is restricted to the same pinned repository tree and rejects repository-root traversal.
- **Review boundary:** raw Cargo license expression remains `MIT/Apache-2.0`, classified `UNRESOLVED_LEGACY_SLASH`. Both candidates are preserved separately. The P1 human review row remains OPEN; no SPDX operator or legal approval is inferred.
- **Current PR check snapshot on code head `59131ae`:** 15 successful, 0 failed, 4 pending, 1 skipped (CodeRabbit). MergeGuard job succeeded, but PR #147 was still open and not merged. The documentation-only follow-up below triggers fresh exact-head checks.
- **Changed implementation files across the P0.103 work:** `scripts/windows/Export-ForeignTypes050SourceEvidence.ps1`, `scripts/windows/PinnedGitSourceEvidence.psm1`, `scripts/windows/Test-ForeignTypes050SourceEvidence.ps1`, `scripts/windows/Invoke-ForeignTypes050Evidence.ps1`, `scripts/windows/Test-ForeignTypes050EvidenceScripts.ps1`, `docs/P0-103_FOREIGN_TYPES_0_5_0_LICENSE_SOURCE_EVIDENCE.md`. No Rust runtime, Cargo manifest, Cargo.lock or dependency version changed.
- **Performance:** no performance or acoustic measurements were performed; the work is dependency provenance capture only.


## P0.104 merged evidence result

- **Status:** PR [#148](https://github.com/armanpreet-singh/meowCord/pull/148) merged to \`main\` as \`35f536a3ec361d4aff30d6ddd08b85973a627dfc\`.
- **Scope:** \`slint-tokio / foreign-types-macros 0.2.4\` and \`foreign-types-shared 0.3.1\`.
- **Exact-head checks:** P0.104 Windows evidence [51791346071](https://github.com/armanpreet-singh/meowCord/actions/runs/51791346071), Dependency License Inventory [51791346032](https://github.com/armanpreet-singh/meowCord/actions/runs/51791346032), LiveKit Windows [51791346003](https://github.com/armanpreet-singh/meowCord/actions/runs/51791346003), workflow syntax/actionlint [51791345985](https://github.com/armanpreet-singh/meowCord/actions/runs/51791345985), and MergeGuard [51791346022](https://github.com/armanpreet-singh/meowCord/actions/runs/51791346022) passed.
- **Post-merge checks:** main Dependency License Inventory [51793066866](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866), LiveKit Windows [51793066927](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066927), workflow syntax/actionlint [51793067021](https://github.com/armanpreet-singh/meowCord/actions/runs/51793067021), and MergeGuard [51794018663](https://github.com/armanpreet-singh/meowCord/actions/runs/51794018663) passed.
- **Main inventory artifact:** [17851682321](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866/artifacts/17851682321), 18,687,688 bytes, SHA-256 \`d3ee901f711691ed96fafbd901ff1842b4857b11e46537a7d0983c63ec6bb87e\`; independent download, digest and ZIP checks passed. Queue remains 839 OPEN rows (45 P1, 88 P2, 706 P3).
- **Archive/source result:** macros archive 8,161 bytes and shared archive 6,006 bytes both match their independent Cargo.lock checksums. Six macros source files match \`2d5077646c441fb089662e9ac439bec45c0d84b5\`; four shared source files match \`bdce800c23ce73b33a337833611e0e5fdf83ce9f\`. Generated package metadata is separately classified. Both packages retain distinct Apache/MIT license candidates, with package symlink blobs and resolved root targets recorded.
- **Review boundary:** both P1 / LEGACY_SEPARATOR_SOURCE_TEXT rows remain OPEN. Preserve raw \`MIT/Apache-2.0\`; do not infer an SPDX operator or legal approval.
- **Evidence note:** \`docs/P0-104_FOREIGN_TYPES_INTERNAL_CRATES_LICENSE_SOURCE_EVIDENCE.md\`.

## P0.105 plain 0.2.3 evidence result

- **Target:** \`slint-tokio / plain 0.2.3\`, selected as the next uncovered P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN row from post-merge Dependency License Inventory [51793066866](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866), artifact [17851682321](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866/artifacts/17851682321). The queue has 839 OPEN rows: 45 P1, 88 P2 and 706 P3.
- **Branch and validation:** \`audit/p0-105-plain-0-2-3-archive-source-evidence\`, final code head \`182f1f51dd8baae3a15c7b7e727d3758b81aa4b5\`. Dedicated Windows run [51794686904](https://github.com/armanpreet-singh/meowCord/actions/runs/51794686904) passed every step: locked Cargo fetch, PowerShell syntax and positive/negative fixtures, production archive/source evidence, final assertions and artifact upload.
- **Evidence artifact:** [17852440635](https://github.com/armanpreet-singh/meowCord/actions/runs/51794686904/artifacts/17852440635), 61,926 bytes, SHA-256 \`7c4856f4351744ec6cc93d9a65b2f0de4c80d2bfa5a7983c2cc50d8c944ba9df\`. It was independently downloaded, its SHA-256 matched GitHub's artifact digest and ZIP integrity passed.
- **Archive:** \`plain-0.2.3.crate\`, 10,664 bytes; SHA-256 equals the unique Slint/Tokio Cargo.lock checksum \`b4596b6d070b27117e987119b4dac604f3c58cfb0b191112e24771b2faeac1a6\`. There are 12 archive members, including 11 original files and one generated \`Cargo.toml\` package manifest row.
- **License candidates:** \`LICENSE-APACHE\` SHA-256 \`a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2\`; \`LICENSE-MIT\` SHA-256 \`bc12b75fd81829814d843a03fa52aad0e53355b1f13665e309ff7fa33c66e5b5\`. Both match the refreshed inventory candidates.
- **Source identity:** the published crate has no \`.cargo_vcs_info.json\`. The upstream [randomites/plain](https://github.com/randomites/plain) \`v0.2.3\` tag resolves to immutable commit \`af19e083bf302343f3801afff35da660593ba504\`. All 11 original published files crosswalk to this Git tree by byte size, SHA-256 and Git blob SHA-1. Published \`Cargo.toml.orig\` maps to upstream \`Cargo.toml\`; generated Cargo metadata is separately classified. GitHub reports the release-tag commit unsigned.
- **Build context:** no \`build.rs\` is present in the published archive, and the inventory row has no native-build signal. This is not a complete transitive native-link or runtime payload audit.
- **Review boundary:** preserve raw \`MIT/Apache-2.0\` as \`UNRESOLVED_LEGACY_SLASH\`; keep the P1 human review row OPEN. Evidence is not SPDX normalization, license approval, compatibility approval or redistribution clearance.
- **PR status:** PR [#149](https://github.com/armanpreet-singh/meowCord/pull/149) merged to `main` as `4a41913969584d650ccfe1bed72e9aa94eb9e06a`. Exact-head dedicated evidence, Dependency License Inventory, LiveKit Windows and workflow syntax passed; MergeGuard merged the PR. The archive/source task did not change the P1 human review state.
- **Evidence note:** \`docs/P0-105_PLAIN_0_2_3_LICENSE_SOURCE_EVIDENCE.md\`.

## P0.106 quick-error 2.0.1 archive/source evidence result

- **Target:** \`slint-tokio / quick-error 2.0.1\`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. It was selected as the next uncovered P1 row from the refreshed main Dependency License Inventory [51801601723](https://github.com/armanpreet-singh/meowCord/actions/runs/51801601723), artifact [17854628133](https://github.com/armanpreet-singh/meowCord/actions/runs/51801601723/artifacts/17854628133), after the completed P0.105 row. The queue has 839 OPEN rows, including 45 P1.
- **Branch and validation:** \`audit/p0-106-quick-error-2-0-1-archive-source-evidence\`, current code head \`730d08209ac8835839db351eb5113f353b17512e\` before documentation commits. Dedicated Windows run [51805824614](https://github.com/armanpreet-singh/meowCord/actions/runs/51805824614) passed locked Cargo fetch, PowerShell parser, positive/negative fixtures, production archive/source capture, final assertions and artifact upload.
- **Evidence artifact:** [17856127154](https://github.com/armanpreet-singh/meowCord/actions/runs/51805824614/artifacts/17856127154), 68,999 bytes, SHA-256 \`7bebfd662805365567d23ad6bdf20dbee4a38dcb773e03a83bef7e95bf862a60\`. It was independently downloaded, its digest matched GitHub's digest and ZIP integrity passed.
- **Archive:** \`quick-error-2.0.1.crate\`, 14,265 bytes; SHA-256 equals the unique Slint/Tokio Cargo.lock checksum \`a993555f31e5a609f617c12db6250dedcac1b0a85076912c436e6fc9b2c8e6a3\`. Thirteen archive members include ten original package files and three generated Cargo metadata files.
- **License candidates:** \`LICENSE-APACHE\`, 11,358 bytes, SHA-256 \`c6596eb7be8581c18be736c846fb9173b69eccf6ef94c5135893ec56bd92ba08\`; \`LICENSE-MIT\`, 1,070 bytes, SHA-256 \`058f01fe181608d027fcde7e528fc03ea3cf90f30903c407644b0a9bbc54f500\`.
- **Source identity:** Published \`.cargo_vcs_info.json\` pins \`tailhook/quick-error@25ab982bb0c43130ae48485151f4a232eeab7d0c\`; the annotated upstream \`v2.0.1\` tag dereferences to the same commit. All ten original files crosswalk to that Git tree by size, SHA-256 and Git blob SHA-1; three generated metadata rows are separate. GitHub reports the commit/tag unsigned.
- **License wording:** the pinned README at that commit says “Licensed under either of” Apache 2.0 and MIT “at your option.” This updates the prior dependency-audit note that had not found explicit either-at-option wording. Preserve the raw Cargo expression \`MIT/Apache-2.0\`; keep the P1 row OPEN pending the separate human review.
- **Build context:** no \`build.rs\` is present in the published archive, and the refreshed inventory row has no native-build signal. This is not a full transitive native-code audit.
- **PR status:** PR [#152](https://github.com/armanpreet-singh/meowCord/pull/152) merged to `main` as `653ab15ba8dc629df3b6f790694d6d8a461e1c40`. Exact-head evidence, inventory, LiveKit Windows, workflow syntax/actionlint and MergeGuard passed. This evidence capture does not close the P1 human review row.
- **Evidence note:** \`docs/P0-106_QUICK_ERROR_2_0_1_LICENSE_SOURCE_EVIDENCE.md\`.


## P0.107 rustc-hash 1.1.0 archive/source evidence result

- **Target:** `slint-tokio / rustc-hash 1.1.0`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. Selected after P0.106 from the prior post-merge main inventory; the P1 human review remains OPEN.
- **Exact-head PR validation:** PR [#153](https://github.com/armanpreet-singh/meowCord/pull/153) merged into `main` as `3e5548949b088dbcdb7c5054759a9e25b091a5f1`. Final head `c5d65bd3f1626de88551e0c50d0aae6160d9c3c9`; P0.107 evidence [51919583941](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583941), Dependency License Inventory [51919583961](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583961) (295/295), LiveKit Windows [51919583951](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583951), workflow YAML/actionlint [51919583952](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583952), and MergeGuard [51919583930](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583930) passed.
- **Evidence artifact:** [17901150929](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583941/artifacts/17901150929), 54,182 bytes, SHA-256 `08c071da0b66ab7a4c330ee8fe77c3ccddf01c8e1091cd961a71f3ce1b1139ce`. It was independently downloaded; the digest matched GitHub and ZIP integrity passed.
- **Archive:** `rustc-hash-1.1.0.crate`, 9,331 bytes; archive SHA-256 equals Cargo.lock checksum `08d43f7aa6b08d49f382cde6a7982047c3426db949b1424bc4b7ec9ae12c6ce2`. Nine archive members include seven original published files and two generated metadata files.
- **Source identity:** published `.cargo_vcs_info.json` embeds `6fc9a706a9312ee801c7e77ca06c0782fa9eadef`. Android Gitiles ref `refs/tags/aml_sdk_311710000` repeats that commit in its own Cargo VCS metadata; all seven original published files match the snapshot by size, SHA-256 and Git blob SHA-1. This is expressly a mirror-backed snapshot crosswalk, not a direct fetch of the original GitHub commit.
- **License/build boundary:** candidates `LICENSE-APACHE` and `LICENSE-MIT` are captured. Pinned README has no explicit either-at-option statement. Preserve raw `Apache-2.0/MIT`; interpretation remains `UNRESOLVED_LEGACY_SLASH`. No `build.rs` was present, which is not a transitive native-code audit.
- **Post-merge verification:** main inventory [51921033060](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060) passed 295/295 on merge commit `3e5548949b088dbcdb7c5054759a9e25b091a5f1`. Artifact [17901497279](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060/artifacts/17901497279), 18,687,687 bytes, SHA-256 `a7040e1b04e4a2872b1e5594fdd31852fa1a68f7d61cce3e63129df08d032692`, was independently digest-verified and passed ZIP integrity. Queue: 839 OPEN rows (45 P1, 88 P2, 706 P3).
- **Evidence note:** `docs/P0-107_RUSTC_HASH_1_1_0_LICENSE_SOURCE_EVIDENCE.md`.

## P0.108 scoped-tls 1.0.1 archive/source evidence result

- **Target and selection:** `slint-tokio / scoped-tls 1.0.1`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. Selected as the next uncovered Slint/Tokio P1 row from post-merge main Dependency License Inventory [51921033060](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060), artifact [17901497279](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060/artifacts/17901497279). Queue: 839 OPEN rows, including 45 P1. `scoped-tls-hkt 0.1.5` is a separate subsequent row and is not in this task.
- **Archive identity:** Cargo.lock checksum `e1cf6437eb19a8f4a6cc0f7dca544973b0b78843adbfeb3683d1a94a0024a294`. Initial dedicated run [51922107129](https://github.com/armanpreet-singh/meowCord/actions/runs/51922107129) passed locked Cargo fetch, PowerShell parser/fixtures, archive and pinned source capture, and artifact upload. Its artifact [17902017515](https://github.com/armanpreet-singh/meowCord/actions/runs/51922107129/artifacts/17902017515), 48,033 bytes, SHA-256 `9271e55eb449f447cbbdc4da09a3be5876b2a196aefdb1c6253a31e6ad3a5578`, was independently digest-verified and passed ZIP integrity. It contains the 8,202-byte crate, whose SHA-256 equals the Cargo.lock checksum.
- **Pinned source:** upstream `alexcrichton/scoped-tls`, tag `1.0.1`, immutable commit `c0ff7bf6d33e568353ed863d90f893e7e80a0ed1` (GitHub reports unsigned). Seven original published package files crosswalk to the Git tree by byte size, SHA-256 and Git blob SHA-1; two generated Cargo metadata rows are separate. The two package-local candidates are `LICENSE-APACHE` and `LICENSE-MIT`.
- **License wording:** published and pinned README state that the project is licensed under either Apache License 2.0 or MIT at the recipient's option. Preserve Cargo's raw expression `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`; this source wording is evidence, not legal approval or an automatic queue disposition.
- **Correction and current validation:** review of the first artifact found an inherited metadata label `V2_0_1` in the identity-basis field. The source exporter now labels the immutable 1.0.1 tag correctly and the final assertions require the exact `1.0.1` identity basis. Corrected dedicated Windows run [51922519613](https://github.com/armanpreet-singh/meowCord/actions/runs/51922519613) is currently in progress on branch head `e101ec5eda343b5be51bd3da090bf4846b2b0e65`; the earlier artifact is preliminary and must not be substituted for the corrected artifact.
- **Workflow validation:** workflow YAML/actionlint [51922359077](https://github.com/armanpreet-singh/meowCord/actions/runs/51922359077) passed 10/10 on branch head `c22d5e3f2bd0f211f3342eaeac74512ccb276714`. The P0.108 workflow is registered with syntax validation, dependency inventory triggers and MergeGuard. Recheck exact latest branch head and required PR checks before merge.
- **Evidence note:** `docs/P0-108_SCOPED_TLS_1_0_1_LICENSE_SOURCE_EVIDENCE.md`.


## Open work and blockers

- **P0.2:** manual Slint/Tokio UI acceptance passed on the project owner's Windows 10 Enterprise laptop on 2026-12-23. See `docs/WINDOWS_PHASE0_ACCEPTANCE.md`. The scripted Phase 0 collector report was not supplied.
- **P0.3:** device enumeration and twelve-case environment preflight passed on the same laptop. Actual two-client room join, microphone publication, audible bidirectional playback, mute propagation and disconnect/device lifecycle acceptance remain outstanding.
- **P0.4:** combined acceptance remains blocked until the remaining P0.3 physical voice checks pass.
- **Dependency review:** P0.97 through P0.107 archive/source evidence tasks are merged; their corresponding P1 human review rows remain OPEN. P0.108 `scoped-tls 1.0.1` is active on `audit/p0-108-scoped-tls-1-0-1-archive-source-evidence`; initial archive/source capture and artifact integrity verification passed, and corrected source-identity metadata is being revalidated. Do not close the `MIT/Apache-2.0` P1 review based on automated evidence. After the corrected P0.108 run passes, open a non-draft PR and require exact-head P0.108 evidence, Dependency License Inventory, LiveKit Windows, workflow YAML/actionlint and MergeGuard checks; then verify post-merge main inventory before selecting the next uncovered P1 row.
- **Native/WebRTC third-party notice and human license review:** outstanding. The project license decision does not clear third-party packages or native/WebRTC notices.
- **Slint binary attribution:** implement the AboutSlint widget in an About dialog accessible from the top-level menu, or display the Slint attribution badge clearly on the public binary-download webpage, before distributing binaries.

## Testing and performance

- CI results above are verified GitHub Actions results on exact PR head and merge commit.
- Manual physical Windows acceptance was performed on 2026-12-23 and is recorded separately in `docs/WINDOWS_PHASE0_ACCEPTANCE.md`. P0.2 passed by tester report; P0.3 passed device enumeration and environment preflight only. The remaining two-client voice checks are not covered by CI or this manual result.
- No acoustic-quality or performance measurements were made. Do not infer runtime performance or voice quality from build times, configuration flags or device enumeration.

## Documentation status

- P0.92 evidence: `docs/P0-92_VERSION_CHECK_0_9_5_LICENSE_SOURCE_EVIDENCE.md`.
- P0.93 evidence: `docs/P0-93_SERDE_URLENCODED_0_7_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.94 evidence: `docs/P0-94_UNICODE_VO_0_1_0_LICENSE_SOURCE_EVIDENCE.md`.
- P0.95 evidence: `docs/P0-95_WINAPI_0_3_9_FAMILY_LICENSE_SOURCE_BUILD_EVIDENCE.md`.
- P0.97 evidence: `docs/P0-97_BITFLAGS_1_3_2_LICENSE_SOURCE_EVIDENCE.md`.
- P0.99 evidence: `docs/P0-99_MINIMAL_LEXICAL_0_2_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.100 evidence: `docs/P0-100_CEXPR_0_6_0_LICENSE_SOURCE_EVIDENCE.md`.
- P0.101 evidence: `docs/P0-101_CGL_0_3_2_LICENSE_SOURCE_EVIDENCE.md`.
- P0.102 evidence: `docs/P0-102_DOWNCAST_RS_1_2_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.103 evidence: `docs/P0-103_FOREIGN_TYPES_0_5_0_LICENSE_SOURCE_EVIDENCE.md`.
- P0.104 evidence: `docs/P0-104_FOREIGN_TYPES_INTERNAL_CRATES_LICENSE_SOURCE_EVIDENCE.md`.
- P0.105 evidence: `docs/P0-105_PLAIN_0_2_3_LICENSE_SOURCE_EVIDENCE.md`.
- P0.106 evidence: `docs/P0-106_QUICK_ERROR_2_0_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.107 evidence: `docs/P0-107_RUSTC_HASH_1_1_0_LICENSE_SOURCE_EVIDENCE.md`.
- P0.108 evidence: `docs/P0-108_SCOPED_TLS_1_0_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.28 LiveKit workspace provenance and current transport fix: `docs/P0-28_LIVEKIT_WORKSPACE_LICENSE_PROVENANCE.md`.
- P0.83 implementation/decision record: `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md`.
- Product and beta distribution decisions: `docs/PRODUCT_AND_DISTRIBUTION_DECISIONS.md`.
- Windows acceptance procedure and 2026-12-23 laptop result: `docs/WINDOWS_PHASE0_ACCEPTANCE.md`.
- Architecture evaluation: `docs/architecture/TECHNOLOGY_EVALUATION.md`.
- The previous handoff incorrectly showed P0.92 as open and cited pre-merge commit `c2c7c700811952c6e25635695e89196c90c24e88`; this update corrects that discrepancy from the PR, merge commit, source records and workflow runs.

## Exact next action

Open a non-draft PR from `audit/p0-108-scoped-tls-1-0-1-archive-source-evidence` to `main` after the corrected dedicated Windows capture passes. Require exact-current-head P0.108 evidence, Dependency License Inventory, LiveKit Windows MSVC, workflow YAML/actionlint and MergeGuard checks. Let MergeGuard merge only after the exact current head is fully green. After merge, verify the post-merge main Dependency License Inventory artifact, refresh the queue and select the next uncovered P1 row. Preserve raw `MIT/Apache-2.0` and keep both the P0.107 `Apache-2.0/MIT` and P0.108 human review rows OPEN.
# meowCord Roadmap

**Last reviewed:** 2026-12-07  
**Current active task:** P0.28, capture pinned LiveKit Rust SDK workspace license and notice provenance
**Status:** Working roadmap. Items marked planned are targets, not claims of implementation.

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
| P0.2 | Build isolated Slint + Tokio Windows UI/runtime PoC | In progress | Base Windows CI passed on PR #1. P0.2.1 lifecycle guards are complete and merged in PR #10. Physical Windows launch/rendering, responsiveness, start/cancel/restart and close-during-work checks remain outstanding; use the PoC README checklist and record host results. |
| P0.2.1 | Prevent stale Slint + Tokio task completions after cancel/restart | Done | PR [#10](https://github.com/armanpreet-singh/meowCord/pull/10) merged as `749606e6b41dfae9adbee4b14fe3093d081ccf21`. Final PR-head Windows runs [47522851548](https://github.com/armanpreet-singh/meowCord/actions/runs/47522851548) (Slint: Format, Check, 6 tests, Clippy, Release build) and [47522851528](https://github.com/armanpreet-singh/meowCord/actions/runs/47522851528) (LiveKit: all checks including 12 smoke cases) passed. Physical GUI acceptance remains part of P0.2. |
| P0.3 | Build isolated LiveKit Windows audio PoC | In progress | Device enumeration, microphone publication, explicit remote auto-subscription and PlatformAudio speaker playout path are implemented. The final P0.2.1 PR-head LiveKit run [47522851528](https://github.com/armanpreet-singh/meowCord/actions/runs/47522851528) also passed Windows Format, Check, Test, build, 12-case smoke test, Clippy and Release link. Physical device enumeration, audible two-client audio, mute behavior and resource cleanup remain unverified. |
| P0.3.1 | Make remote audio subscription and room lifecycle observable | Done | PR [#2](https://github.com/armanpreet-singh/meowCord/pull/2) merged as `73e030cd0541f0622d1c03307a81a37f85afd167`. Final Windows run [47505203409](https://github.com/armanpreet-singh/meowCord/actions/runs/47505203409) passed Format, Check, Test, Clippy and Release link. Physical speaker output and two-client acceptance remain part of P0.3. |
| P0.3.2 | Configure Windows voice processing and report capabilities | Done | PR [#3](https://github.com/armanpreet-singh/meowCord/pull/3) merged as `e51d328882af5a0ad1e42d4f35aa0c37ddcd662c`. Final Windows run [47506461183](https://github.com/armanpreet-singh/meowCord/actions/runs/47506461183) passed Format, Check, Test, Clippy and Release link. Real acoustic AEC/NS/AGC testing remains a manual Phase 0 acceptance item. |
| P0.3.3 | Add interactive local microphone mute/unmute controls | Done | PR [#4](https://github.com/armanpreet-singh/meowCord/pull/4) merged as `a38e7318db1c338f9f44819fc218832d7bbd2a71`. Final Windows run [47508047432](https://github.com/armanpreet-singh/meowCord/actions/runs/47508047432) passed Format, Check, Test, Clippy and Release link. Two-client mute propagation remains a physical acceptance test. |
| P0.3.4 | Add local remote-speaker mute/unmute controls | Done | PR [#5](https://github.com/armanpreet-singh/meowCord/pull/5) merged as `a7c9b9dae935c96bbe29c3cc253cc14dbc38627c`. Final PR-head Windows run [47510454573](https://github.com/armanpreet-singh/meowCord/actions/runs/47510454573) passed Format, Check, Test, Clippy and Release link. Two-client speaker output and remote publisher mute preservation remain physical acceptance tests. |
| P0.3.5 | Exit cleanly on terminal LiveKit room disconnect | Done | PR [#6](https://github.com/armanpreet-singh/meowCord/pull/6) merged as `0d2bb689aff6e5af1078c219f4dacbec131554fe`. Final PR-head Windows run [47511986906](https://github.com/armanpreet-singh/meowCord/actions/runs/47511986906) passed Format, Check, Test, Clippy and Release link. Physical remote-disconnect and audio-handle release testing remains outstanding. |
| P0.3.6 | Clean up the room when microphone publication fails | Done | PR [#7](https://github.com/armanpreet-singh/meowCord/pull/7) merged as `0c4abd5b9a0856d22f0ec18c01c92c1ee7edc6d3`. Final PR-head Windows run [47513379696](https://github.com/armanpreet-singh/meowCord/actions/runs/47513379696) passed Format, Check, Test, Clippy and Release link. Manual testing with a publish-rejected token remains outstanding. |
| P0.3.7 | Validate required LiveKit environment before audio initialization | Done | PR [#8](https://github.com/armanpreet-singh/meowCord/pull/8) merged as `a256958be12a16e234c2fb1afacf4f79799df20a`. Windows run [47515921347](https://github.com/armanpreet-singh/meowCord/actions/runs/47515921347) passed Format, Check, Test, Clippy and Release link on the final PR head. Empty and whitespace-only URL/token values fail before `PlatformAudio` initialization; non-empty values are preserved unchanged. Process-level CLI smoke coverage is being added in P0.3.8. Physical Windows device acceptance remains outstanding. |
| P0.3.8 | Add Windows CLI smoke coverage for LiveKit environment preflight | Done | PR [#9](https://github.com/armanpreet-singh/meowCord/pull/9) merged as `2de9eccf6916493e20e33bc72940bd5df0e30ed4`. Final PR-head Windows run [47520171582](https://github.com/armanpreet-singh/meowCord/actions/runs/47520171582) passed Format, Check, Test, debug executable build, all 12 process-level smoke cases, Clippy and Release link. The script uses dummy configuration only and does not connect to LiveKit; physical Windows audio acceptance remains outstanding. |
| P0.4 | Verify combined UI, runtime and voice lifecycle on Windows | Blocked | Start only after P0.2 manual checks and P0.3 physical device/two-client checks pass. The native ADM playout path must be confirmed audibly on real Windows devices. |
| P0.5 | Add a local Windows Phase 0 acceptance evidence collector | Done (tool/CI) | PR [#12](https://github.com/armanpreet-singh/meowCord/pull/12) merged as `b2581e64668f1250ddd95285b20553e66d15337b`. Final-head Slint run [47526017561](https://github.com/armanpreet-singh/meowCord/actions/runs/47526017561) and LiveKit run [47526017559](https://github.com/armanpreet-singh/meowCord/actions/runs/47526017559) passed all steps, including PowerShell syntax validation. The collector is ready for host use; physical GUI/audio results remain pending under P0.2/P0.3. |
| P0.6 | Generate a complete Cargo dependency license inventory for both Windows PoCs | Inventory complete; legal review open | PR #13 merged as `2e11654c6a66bbb5deb5a3710f19a4a5bfe50d7b`. The final-head inventory [47528342768](https://github.com/armanpreet-singh/meowCord/actions/runs/47528342768) resolved 527 Slint and 312 LiveKit package entries; all 837 third-party entries declare Cargo license metadata. The two undeclared entries are the repo-owned PoC roots. SPDX syntax/source-text checks, bundled native notices, compatibility review and the Slint license route remain human review gates. |
| P0.7 | Commit exact PoC dependency lockfiles and enforce locked builds | Done | PR [#14](https://github.com/armanpreet-singh/meowCord/pull/14) merged as `53ba705673d3a45d9984edf9594a3f8d7612bf45`. Final-head Windows Slint run [47530328950](https://github.com/armanpreet-singh/meowCord/actions/runs/47530328950), LiveKit run [47530328880](https://github.com/armanpreet-singh/meowCord/actions/runs/47530328880), and dependency inventory run [47530328859](https://github.com/armanpreet-singh/meowCord/actions/runs/47530328859) all passed with `--locked`. |
| P0.8 | Preserve package license and notice source-file evidence for human review | Done (source artifacts captured; human review open) | PR [#15](https://github.com/armanpreet-singh/meowCord/pull/15) merged as `93f3064d256035097e4f02f1675e1979f5a67277`. Exact-head Windows inventory run [47532241505](https://github.com/armanpreet-singh/meowCord/actions/runs/47532241505) and LiveKit run [47532241436](https://github.com/armanpreet-singh/meowCord/actions/runs/47532241436) passed. The artifact contains 1,336 candidate license/notice files: 825 Slint + Tokio and 511 LiveKit. Source completeness, SPDX validity/compatibility, native/WebRTC redistribution review and Slint licensing remain human review gates. |
| P0.9 | Inventory native build and link dependency signals | Done (metadata and CI) | PR [#16](https://github.com/armanpreet-singh/meowCord/pull/16) merged as `b3aadd271f90ad74d9f1f09b80bae5c58aa431c9`. Final-head dependency inventory [47536281808](https://github.com/armanpreet-singh/meowCord/actions/runs/47536281808) and LiveKit Windows run [47536281802](https://github.com/armanpreet-singh/meowCord/actions/runs/47536281802) passed. Cargo metadata signals are recorded; actual executable imports are handled by P0.10. |
| P0.10 | Capture direct DLL imports from built Windows PoC executables | Done (Windows CI evidence) | PR [#17](https://github.com/armanpreet-singh/meowCord/pull/17) merged as `32326e0dd7bcb03974612120a1812257f7011b5d`. Final-head Slint [47542598876](https://github.com/armanpreet-singh/meowCord/actions/runs/47542598876), LiveKit [47542598913](https://github.com/armanpreet-singh/meowCord/actions/runs/47542598913), and dependency inventory [47542599096](https://github.com/armanpreet-singh/meowCord/actions/runs/47542599096) passed; post-merge reruns [47543998442](https://github.com/armanpreet-singh/meowCord/actions/runs/47543998442), [47543998430](https://github.com/armanpreet-singh/meowCord/actions/runs/47543998430) and [47543998449](https://github.com/armanpreet-singh/meowCord/actions/runs/47543998449) passed. Release artifacts report 18 direct imports for Slint + Tokio and 12 for LiveKit, with zero sibling DLL files in both release directories. |
| P0.11 | Classify direct Windows DLL import resolution | Done (Windows CI evidence) | PR [#18](https://github.com/armanpreet-singh/meowCord/pull/18) merged as `786325803ed0bfd38df7cc7144dd111684d6773f`. Final-head Slint [47609040886](https://github.com/armanpreet-singh/meowCord/actions/runs/47609040886), LiveKit [47609040923](https://github.com/armanpreet-singh/meowCord/actions/runs/47609040923) and dependency inventory [47609040840](https://github.com/armanpreet-singh/meowCord/actions/runs/47609040840) passed. Artifact inspection confirmed 18 Slint and 12 LiveKit direct imports; all physical DLLs resolve from System32, API-set contracts are separately identified, and there are no unresolved imports or sibling DLLs. This does not establish transitive dependency closure or minimum-OS compatibility. |
| P0.12 | Enforce the reviewed Windows direct-import baseline | Done (Windows CI guard) | PR [#19](https://github.com/armanpreet-singh/meowCord/pull/19) merged as `d26ed406ce6e3b300f63c970fcf11735eacc4bfe`. Final-head Slint [47611879482](https://github.com/armanpreet-singh/meowCord/actions/runs/47611879482), LiveKit [47611879466](https://github.com/armanpreet-singh/meowCord/actions/runs/47611879466) and dependency inventory [47611879512](https://github.com/armanpreet-singh/meowCord/actions/runs/47611879512) passed. CI now pins and enforces 18 Slint and 12 LiveKit imports, their OS resolution classes, and absence of sibling DLL files. |
| P0.13 | Validate Cargo SPDX license-expression syntax and identifiers | Done (Windows CI and artifact evidence) | PR [#20](https://github.com/armanpreet-singh/meowCord/pull/20) merged as `553f789b5e02e4ca0b98440a02a5ec20d4eab24f`. Exact-head dependency inventory [47613428072](https://github.com/armanpreet-singh/meowCord/actions/runs/47613428072) and LiveKit Windows [47613428077](https://github.com/armanpreet-singh/meowCord/actions/runs/47613428077) passed; post-merge dependency inventory [47614188035](https://github.com/armanpreet-singh/meowCord/actions/runs/47614188035) passed parser smoke tests and all 839 package rows. Results: 792 VALID, 13 custom-reference, 32 legacy slash-separator, 2 missing root declarations; zero deprecated, unknown or malformed identifiers. Human evidence/source-text review remains open. |
| P0.14 | Build a package-level license source review queue | Done (Windows CI and artifact inspection) | PR [#22](https://github.com/armanpreet-singh/meowCord/pull/22) merged as `618ec71f30e6f1bb67ad76284ec42bc70fb05c5e`. Dependency inventory push run [47631035552](https://github.com/armanpreet-singh/meowCord/actions/runs/47631035552) passed every step; the exact-head LiveKit Windows run [47626962359](https://github.com/armanpreet-singh/meowCord/actions/runs/47626962359) also passed. Artifact [15977987405](https://github.com/armanpreet-singh/meowCord/actions/runs/47626554409/artifacts/15977987405) was inspected: 839 unique rows, all OPEN; P0=2, P1=45, P2=92, P3=700; 111 rows without candidate evidence; 167 native build/link rows. |
| P0.15 | Review Slint 1.19.1 custom license references against authoritative upstream terms | Done (source provenance and terms documented; license route unresolved) | The 13 custom-reference queue rows all use `GPL-3.0-only OR LicenseRef-Slint-Royalty-free-2.0 OR LicenseRef-Slint-Software-3.0` and have zero captured candidate package evidence files. Official Slint tag `v1.19.1` resolves to `5d235f5fbf237c74d18c1c6af4dd1821fe46acd0`; its workspace manifest and all 13 crate manifests were checked. `docs/DEPENDENCY_LICENSE_AUDIT.md` records the exact versioned license texts, obligations, package paths and unresolved project choice. No distribution license is selected. |
| P0.16 | Review 32 legacy slash-separated Cargo license expressions | Done (source evidence and ambiguity mapped; no metadata rewritten) | The P0.14 artifact has 32 rows: 14 LiveKit and 18 Slint/Tokio. Version-specific source review found 17 explicit either-at-option statements, 2 ambiguous dual-license statements, 9 cases with license text/metadata but insufficient choice wording, and 4 without package-captured candidate files. All 32 rows remain OPEN and raw Cargo values are unchanged. See `docs/DEPENDENCY_LICENSE_AUDIT.md`. |
| P0.17 | Review 92 standard-SPDX packages with no captured candidate license/notice files | Done (source-provenance survey; package-evidence capture and queue closure remain open) | Reviewed 92 records across 34 LiveKit and 58 Slint/Tokio rows (79 package/version identities) from merged-main artifact [15981074521](https://github.com/armanpreet-singh/meowCord/actions/runs/47635013786/artifacts/15981074521). The full source map, limitations and row appendix are in `docs/P0-17_STANDARD_SPDX_SOURCE_REVIEW.md`. All 92 rows remain OPEN pending package/archive evidence, paths and SHA-256 hashes. No Cargo metadata or lockfile was changed. |
| P0.18 | Audit native build/link dependencies and bundled native payloads | Done (source/build-path and Windows direct-import audit; complete payload closure remains open) | Reviewed 167 broad all-features/all-target metadata signals (62 LiveKit, 105 Slint/Tokio); traced LiveKit's prebuilt WebRTC ZIP and static link, documented its published SHA-256 versus the build helper's missing checksum enforcement, distinguished the Slint software-renderer PoC from optional Skia, and verified direct PE import artifacts (12 LiveKit, 18 Slint; zero unresolved imports and sibling DLLs). Full details: `docs/P0-18_NATIVE_BUILD_LINK_AUDIT.md`. |
| P0.19 | Verify native archive integrity and create a target-filtered Windows native payload manifest | Done (Windows CI and artifact evidence; legal review open) | PR [#30](https://github.com/armanpreet-singh/meowCord/pull/30) merged as `ea17300512ca9b01c2ff1902773691a9d252a188`. The pinned 114,348,165-byte `webrtc-a545de4` ZIP passed pre-extraction SHA-256 verification (`862403fcb248c7d8803487e4c22b8821c6130e89100cb9c69be95ef45ff46146`); all 38,755 extracted file members matched their recorded hashes after the MSVC build. The target-filtered Windows inventory contains 92 native metadata signal rows (56 Slint/Tokio, 36 LiveKit). PR-head LiveKit [47655892298](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892298), dependency inventory [47655892289](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892289), and post-merge LiveKit [47657133345](https://github.com/armanpreet-singh/meowCord/actions/runs/47657133345) passed. Native payload artifact [15991255211](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892298/artifacts/15991255211), SHA-256 `eaf066469e3485ded6dbfce76d62c27203435b2c77c7f0aaab3f8b5091b78975`. Complete notices, static archive object provenance and legal compatibility remain open. |
| P0.20 | Inventory WebRTC archive license/notice candidates and inspect static-library members | Done (automated evidence; legal review remains open) | PR #32 exact-head LiveKit run [47669733641](https://github.com/armanpreet-singh/meowCord/actions/runs/47669733641) verified `lib.exe /nologo /LIST`, 3,156 `.obj` members, member-count reconciliation and exact `lib/webrtc.lib` size/SHA-256 against P0.19. The notice collector found one filename/directory-based candidate; completeness and redistribution approval remain open. |
| P0.21 | Correlate WebRTC static archive members with the pinned Ninja build graphs | Done (Windows CI and artifact inspection; source provenance remains open) | PR [#32](https://github.com/armanpreet-singh/meowCord/pull/32) merged as `e952a4a2af40e66fa96970fa8edcb1872847cec4`. Exact-head LiveKit [47669733641](https://github.com/armanpreet-singh/meowCord/actions/runs/47669733641) passed. Artifact [15996936339](https://github.com/armanpreet-singh/meowCord/actions/runs/47669733641/artifacts/15996936339) reconciles 3,156/3,156 exact archive input paths and records 54 desktop_capture explicit source-path candidates; all 16 hash-manifest file rows verified. This is graph evidence, not final-link selection or license closure. |
| P0.22 | Capture MSVC linker-map evidence for WebRTC archive members contributing symbols to the LiveKit executable | Done (Windows CI and artifact inspection; source closure remains open) | PR [#33](https://github.com/armanpreet-singh/meowCord/pull/33) merged as `4f488af0baf4a1c947ffecdab7f3eea678f54278`. Exact-head LiveKit run [47676768405](https://github.com/armanpreet-singh/meowCord/actions/runs/47676768405) passed all steps. Artifact [15999860894](https://github.com/armanpreet-singh/meowCord/actions/runs/47676768405/artifacts/15999860894) has 24/24 manifest hashes verified; 52,441 symbol rows parsed, 47,506 uniquely mapped, 4,935 ambiguous and zero unknown references. The map exposes object basenames only; absent rows are not proof of non-extraction. See `docs/P0-22_WEBRTC_LINKER_MAP_AUDIT.md`. |
| P0.23 | Join final-link WebRTC map attribution with explicit Ninja source-edge candidates | Done (corrected artifact verified) | PRs #34 and #35 are merged. Exact-head LiveKit run [47681607573](https://github.com/armanpreet-singh/meowCord/actions/runs/47681607573) passed all steps. Artifact [16001587030](https://github.com/armanpreet-singh/meowCord/actions/runs/47681607573/artifacts/16001587030) has 28/28 hash/size matches: 3,156 member rows, 54 exact source-edge candidates, 0 basename-only candidates, 5 uniquely map-attributed candidates and 7 symbol rows. Exact source matches take precedence over the overlapping basename-signal count. See `docs/P0-23_WEBRTC_SELECTED_SOURCE_EDGE_CROSSWALK.md`. |
| P0.24 | Pin and hash selected WebRTC source files and their root license/attribution references | Done (Windows CI and artifact inspection) | PR [#36](https://github.com/armanpreet-singh/meowCord/pull/36) merged as `aaa6d3c4fdd36b49ebe0f80b6e18be6ba2eb26e7`. Exact-head LiveKit run [47690936619](https://github.com/armanpreet-singh/meowCord/actions/runs/47690936619) passed all 26 steps. Artifact [16005611505](https://github.com/armanpreet-singh/meowCord/actions/runs/47690936619/artifacts/16005611505) contains five selected source files plus LICENSE/PATENTS/AUTHORS, with matching immutable Git blob IDs and 30/30 compact-package hashes verified. See `docs/P0-24_WEBRTC_SELECTED_SOURCE_EVIDENCE.md`. |
| P0.25 | Capture compiler settings, target dependency groups and archive-edge context for five selected WebRTC objects | Complete | PR [#37](https://github.com/armanpreet-singh/meowCord/pull/37) merged as `d0b0cc0cb3739c8579d89ad1d81bd8d5e3e6b23d`. Exact-head Windows run [47694454723](https://github.com/armanpreet-singh/meowCord/actions/runs/47694454723) passed all 29 steps. Artifact [16007042796](https://github.com/armanpreet-singh/meowCord/actions/runs/47694454723/artifacts/16007042796): 5 object edges, 23 settings, 76 dependency records, 5 archive-membership rows, 7 reconciled symbol rows and 35/35 manifest hashes verified. Root cxx command template and per-file depfiles are absent. See `docs/P0-25_WEBRTC_SELECTED_OBJECT_BUILD_CONTEXT.md`. |
| P0.26 | Capture direct textual include directives from the five selected WebRTC source files | Done (exact-head Windows CI and artifact independently verified) | PR [#41](https://github.com/armanpreet-singh/meowCord/pull/41) merged as `5b6db826d0edce82723e06613050d7b7869aafc7`. Integrated-head Windows run [47775363601](https://github.com/armanpreet-singh/meowCord/actions/runs/47775363601) passed all 29 steps, including the new include-inventory fixture and production export. Post-merge main run [47778834412](https://github.com/armanpreet-singh/meowCord/actions/runs/47778834412) also passed all steps. Artifact [16040432925](https://github.com/armanpreet-singh/meowCord/actions/runs/47775363601/artifacts/16040432925) contains 93 textual include records across five pinned sources; all 38 manifest file sizes and SHA-256 values independently verified. The result is lexical only, with all include resolution left `NOT_RESOLVED`; no macro expansion, active preprocessor evaluation, include closure or depfile evidence is claimed. See `docs/P0-26_WEBRTC_SELECTED_SOURCE_INCLUDE_INVENTORY.md`. |
| P0.27 | Capture exact registry archive evidence for the 12 LiveKit SDK crates missing package-level license/notice files | Done (exact-head Windows CI and production artifact independently verified) | Exact-head dependency inventory push run [47788387883](https://github.com/armanpreet-singh/meowCord/actions/runs/47788387883) and PR run [47788400516](https://github.com/armanpreet-singh/meowCord/actions/runs/47788400516) passed all steps. Artifact [16044788721](https://github.com/armanpreet-singh/meowCord/actions/runs/47788387883/artifacts/16044788721), digest `sha256:3d475134a4f3e6009ec32e50b685461f83d6fa66d155fad0075850596f393345`, contains 12 exact `.crate` archives, 38 evidence files and a 41-entry manifest. All 12 archive hashes match Cargo.lock; all 12 normalized manifests match Apache-2.0; all manifest sizes/hashes independently verified. Eleven published archives contain no candidate license/notice file; `livekit-protocol 0.10.0` contains LICENSE and NOTICE. All 12 records remain OPEN. See `docs/P0-27_LIVEKIT_CRATE_ARCHIVE_EVIDENCE.md`. |
| P0.28 | Capture pinned LiveKit Rust SDK workspace LICENSE, NOTICE and member manifest provenance for the 12 P0.27 crates | In progress | Resolve tag `livekit/v0.12.2` to immutable commit `2a6809013a85f75f3bc3e8767213059e7634f59e`; capture root Cargo.toml, LICENSE, NOTICE and 12 member Cargo.toml files. Verify Git blob SHA-1, byte sizes, package identities and workspace license inheritance; preserve workspace files separately from published crate archive contents. Keep all P0.17 rows OPEN. See `docs/P0-28_LIVEKIT_WORKSPACE_LICENSE_PROVENANCE.md`. |

### Phase 0 exit criteria

- [ ] Slint PoC launches on Windows and renders correctly.
- [ ] UI stays responsive while asynchronous work runs.
- [ ] Start, cancel, restart and shutdown behavior are verified manually.
- [ ] LiveKit PoC completes Windows MSVC release linking.
- [ ] Microphone and speaker device enumeration work on a real Windows machine.
- [ ] Microphone publishing and remote audio playback work.
- [ ] Two independent clients communicate in the same room.
- [ ] Disconnect and reconnect release audio resources cleanly.
- [ ] Slint licensing route is selected and recorded before binary distribution.
- [ ] Dependency license review is performed against the actual Cargo lockfile before release.

Do not call Phase 0 complete based only on `cargo check` or CI success. Compile/link validation and physical audio validation are separate gates.

## Cross-cutting automation

- MergeGuard workflow event filtering was corrected in PR [#21](https://github.com/armanpreet-singh/meowCord/pull/21), merged as `e35cfe7923567d316706d71a05a5bf155997ffc3`. Final-head LiveKit Windows run [47615948569](https://github.com/armanpreet-singh/meowCord/actions/runs/47615948569) passed. The trigger now scopes to the three project CI workflows and treats non-PR completions as successful no-ops. A post-merge invocation has not yet been observed; the dedicated `MERGEGUARD_BOT_TOKEN` configuration is not verified.

## Phase 1: Native desktop foundation

**Goal:** create the production Windows desktop application only after Phase 0 is accepted.

| ID | Work item | Status | Notes |
|---|---|---|---|
| P1.1 | Create the production Cargo workspace and application crate | Planned | Keep isolated PoCs available until the production implementation replaces them with equivalent verified behavior. |
| P1.2 | Establish app startup, configuration, logging and typed error boundaries | Planned | Do not place credentials in client-side configuration. |
| P1.3 | Define application state and UI navigation | Planned | Keep UI callbacks short and move blocking/network work off the UI thread. |
| P1.4 | Integrate a managed Tokio runtime with orderly task cancellation | Planned | Reuse the lifecycle lessons from P0.2. |
| P1.5 | Add Windows packaging and repeatable local developer instructions | Planned | Validate clean build on supported Windows environments. |

## Phase 2: Voice client

**Goal:** integrate voice functionality behind a small, testable client service.

| ID | Work item | Status | Notes |
|---|---|---|---|
| P2.1 | Wrap LiveKit room lifecycle behind an application service | Planned | Connect, disconnect, reconnect and event ownership. |
| P2.2 | Implement microphone and speaker device selection | Planned | Preserve device IDs and handle unavailable devices. |
| P2.3 | Implement publish/subscribe, mute and output routing | Planned | Verify with two real clients. |
| P2.4 | Add connection state, failure and recovery UX | Planned | Avoid presenting a connected state before the room is actually connected. |
| P2.5 | Validate repeated calls and resource cleanup | Planned | Test device changes and abnormal disconnects. |

## Phase 3: Backend and room access

**Goal:** add a secure server-side path for room creation and access.

| ID | Work item | Status | Notes |
|---|---|---|---|
| P3.1 | Confirm backend scope and API contract | Planned | Axum + Tokio is proposed, not yet implemented. |
| P3.2 | Implement server-side LiveKit token generation | Planned | Use `livekit-api`; keep API keys and secrets on the server only. |
| P3.3 | Define invitation, room and token expiry behavior | Planned | Use short-lived, room-scoped credentials. |
| P3.4 | Add input validation, rate limits and operational logging | Planned | Avoid logging tokens or secrets. |
| P3.5 | Decide whether persistence is needed | Planned | Defer database selection until product requirements justify it. |

## Phase 4: Reliability, security and release readiness

**Goal:** turn validated functionality into a distributable Windows application.

- [ ] Audit dependency licenses and bundled native components.
- [ ] Define supported OS versions and build matrix.
- [ ] Add automated tests for state transitions, error handling and lifecycle.
- [ ] Test network loss, reconnect, device removal and permission denial.
- [ ] Measure idle, connected and active-call RAM/CPU on named hardware.
- [ ] Review logging, credential handling, update and packaging strategy.
- [ ] Document user setup, troubleshooting and release process.

No performance or low-resource claim is accepted until measurements and test conditions are recorded.

## Phase 5: Additional platforms

**Goal:** evaluate mobile and other desktop platforms after the Windows client is reliable.

- [ ] Reassess Slint and LiveKit support for each target platform at implementation time.
- [ ] Validate mobile permissions, audio routing, background behavior and lifecycle independently.
- [ ] Add Android/iOS only with platform-specific acceptance tests.
- [ ] Evaluate Linux/macOS build and packaging separately.

Cross-platform support is a future target, not a current implementation claim.

## Development sequencing rules

1. Work from the latest verified checkpoint in `docs/DEVELOPMENT_HANDOFF.md`.
2. Complete the smallest logical task on a feature branch.
3. Update this roadmap when scope, task status, sequencing or acceptance criteria change.
4. Record completed repository changes in `CHANGELOG.md`.
5. Update the handoff at the end of every development session or checkpoint.
6. Open or update a pull request targeting `main`; do not commit directly to `main` by default.
7. Merge only after the PR's required checks have completed successfully and the merge is confirmed on GitHub.
8. Keep planned work distinct from implemented work and automated checks distinct from manual acceptance.

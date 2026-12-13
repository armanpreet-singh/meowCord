# meowCord Development Handoff

**Last reviewed:** 2026-12-13
**Current phase:** Phase 0, Windows technical validation, dependency evidence and merge-governance hardening.
**Current task:** P0.78 captures the paired `slint-tokio / vtable 0.5.1` and `vtable-macro 0.5.1` published crates. Archive/source exporters, regression guards, an orchestrator and Windows CI integration are committed on `audit/p0-78-vtable-pair-0-5-1-evidence-mainline`. Inventory run [49088674161](https://github.com/armanpreet-singh/meowCord/actions/runs/49088674161) failed at the P0.78 archive VCS check: the exporter expected Slint v1.19.1 commit `5d235f5fbf237c74d18c1c6af4dd1821fe46acd0`, but both published `.crate` archives embed v1.19.0 commit `e436f546f71481d786cbc2a74316b1be1ef678c1`. Failed-run artifact [16665457953](https://github.com/armanpreet-singh/meowCord/actions/runs/49088674161/artifacts/16665457953) was downloaded; both embedded VCS JSON files were inspected. Exporters and tests now use the archive-derived v1.19.0 commit. The source exporter additionally classifies Cargo.lock as generated metadata and resolves package LICENSES symlinks to root license text while recording symlink blob identities. An independent offline check of artifact 16665457953 matched 10/10 vtable and 4/4 vtable-macro source files; fresh Windows validation is pending.
**Last completed merged implementation task:** P0.77 `slint-tokio / taffy 0.15.1`, merged through PR [#94](https://github.com/armanpreet-singh/meowCord/pull/94) as `2068ee636acd3964a9957a8190d34acd3b108b6f` on 2026-12-13 at 08:24:51 UTC.
**Latest verified mainline commit:** `2068ee636acd3964a9957a8190d34acd3b108b6f`.
**P0.77 final-head CI:** Dependency License Inventory [49025499143](https://github.com/armanpreet-singh/meowCord/actions/runs/49025499143) passed 279/279; LiveKit Windows [49025499151](https://github.com/armanpreet-singh/meowCord/actions/runs/49025499151) passed 31/31; MergeGuard [49084477801](https://github.com/armanpreet-singh/meowCord/actions/runs/49084477801) passed.
**P0.77 final artifact:** [16638443350](https://github.com/armanpreet-singh/meowCord/actions/runs/49025499143/artifacts/16638443350), 14,486,039 bytes, SHA-256 `e16fbc389c49a7bb7017becb31d33070c3ceacf31ef4a744bc3b6789c3dac155`. ZIP integrity passed; the artifact hash matches GitHub; both internal taffy SHA-256 manifests passed with zero mismatches; all 64/64 source files matched the pinned Git commit. The 839 package-review rows remain OPEN and the aggregate evidence file table contains 1,336 rows.
**P0.77 package result:** `taffy 0.15.1`, 270,945-byte archive, checksum matches the unique Slint Cargo.lock SHA-256 `31f7bd2d97198df05186f93a3a3c306845f40e8b3c22bf9279cdd7e5cf5fea7d`; 67 package files, 64/64 source crosswalk, zero package-local LICENSE/NOTICE files. The pinned repository-root MIT LICENSE is not included in the crate. Build script absent; no native-link signal found. The P0.17 row remains `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`.
**P0.76 package result:** `rspolib 0.1.2` remains `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`; its 54,704-byte archive matches checksum `4fda9a7796aff63a7b1b39ccc93fffaaf65e20042984b4843041a49ca4677535`, with 65/65 source crosswalk matches and no package-local license/notice candidates.
**P0.78 target pair:** `vtable 0.5.1` checksum `b61cfbcacfc3669ee9afb88566e2b5eb7de86ebcf7b81409c3f8a767e0e0e7ce`; `vtable-macro 0.5.1` checksum `66a8daeaea1a2d710306a00be752bda09b11011e4aa0e816ad768348491a1ab6`. Both are registry packages in the Slint PoC and declare `MIT OR Apache-2.0`. Both published archives embed `slint-ui/slint` commit `e436f546f71481d786cbc2a74316b1be1ef678c1` (tag `v1.19.0`) with package paths `helper_crates/vtable` and `helper_crates/vtable/macro`. The initial v1.19.1 assumption was incorrect and is corrected in the exporters and regression tests. Package-local license membership and full source byte crosswalk are pending the rerun.
**P0.78 implementation commits:** archive exporters/tests `6a9cbeecdb9ca89b5784caea137685a4ccea7c71`; source exporters/tests `db214f32c4cf7462f3a65bc7da4cd2154e63d37b`; orchestrator/tests `8d4c59e302b354dba6e501453381e2a96dd87c65`; v1.19.0 source pin correction `69ac1f77dece5e25be0226ee6a2d189daf86ed7f`; generated-lock/symlink-aware crosswalk `0bb185b1d7ed984365bfe3f163ed22dd6dc829b0`; orchestrator/regression guards `fb47cb6ee228256dd6a4c60e451f57ec9bb99d8c`. This documentation update is separate.
**Current branch:** `audit/p0-78-vtable-pair-0-5-1-evidence-mainline`, based directly on main `2068ee636acd3964a9957a8190d34acd3b108b6f`. Draft PR [#95](https://github.com/armanpreet-singh/meowCord/pull/95) is open and unmerged. The corrected archive-source pin, generated-lock classification and license-symlink mapping are awaiting fresh Windows inventory validation. Independent local check: vtable 10/10 and vtable-macro 4/4 source files match the embedded v1.19.0 commit.
**Outstanding project gates:** P0.78 exact archive/source validation; human review of all P0.17 license/notice rows; physical Windows GUI/audio acceptance; complete WebRTC/native third-party notice review; Slint distribution-license choice; and P0.4 combined validation remain open/blocked.

## 1. Repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: `main`
- Current verified `main` head: `2068ee636acd3964a9957a8190d34acd3b108b6f`.
- PR #92 (P0.76) and PR #94 (P0.77) are merged.
- P0.77 final-head inventory, LiveKit Windows and MergeGuard checks all passed; its latest artifact was downloaded and ZIP/hash verified.
- P0.78 is in draft PR #95. Inventory run `49088674161` failed closed only at the source commit pin after the two archive checksums had passed. The failed-run artifact confirmed v1.19.0 commit `e436f546...` in both crate VCS metadata files; scripts and guards are corrected and rerun is pending.
- The latest verified package-review queue contains 839 rows, all OPEN.
- Existing P0.17 branches are numerous; select the next package only after cross-checking branch content and artifact provenance. P0.56 `profiling 1.0.18` is already present on `audit/p0-56-profiling-1-0-18-evidence` and must not be duplicated.

## 2. Required project records

Update these three files together for each development chunk:

| File | Responsibility |
|---|---|
| `docs/DEVELOPMENT_HANDOFF.md` | Exact development checkpoint, blockers and next action |
| `ROADMAP.md` | Planned work, sequencing, acceptance gates and task status |
| `CHANGELOG.md` | Historical record of actual changes |

The handoff is the verified current state, the roadmap describes remaining work, and the changelog records what changed. Keep the three records consistent. Do not commit directly to `main` by default.

## 3. Continuity and review boundaries

- Preserve every existing branch and its history. Do not reset, delete or overwrite unrelated branches.
- Do not start the next P0.17 package branch until P0.76 is reviewed and the current artifact inventory is reconciled.
- Never mark package-review rows legally cleared from source/evidence capture alone.
- P0.2/P0.3 physical device testing is not replaceable by CI.
- PR merges require the repository-owner exact-head authorization policy documented by the MergeGuard workflow.

# meowCord Development Handoff

**Last reviewed:** 2026-12-14
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current task:** P0.79 captures archive and immutable source evidence for `const-field-offset 0.2.1` and `const-field-offset-macro 0.2.1`. Active branch: `audit/p0-79-const-field-offset-pair-0-2-1-evidence`. Evidence implementation commit: `f71cd55ce146f4b659ec851e882dbe06c13ddb9b`; workflow path fix: `7c39c794f935416c9fdd5ecc94dfe5aefd657a94`; latest regression correction: `6e53dc4d724a7c2ff319f88583b6f2f256ebfe00`; MergeGuard policy correction: `616b83e40b649b680082a37dd7e2c321734c0f77`.
**Last completed merged task:** P0.78, paired `vtable 0.5.1` and `vtable-macro 0.5.1`, merged through [PR #95](https://github.com/armanpreet-singh/meowCord/pull/95) as `056ce0b3db3cc4bfdaa9acd13e1eccfbe5f1487e` on 2026-12-13 at 09:45:12 UTC.
**Latest verified mainline commit:** `056ce0b3db3cc4bfdaa9acd13e1eccfbe5f1487e`.
**P0.78 final-head CI:** Dependency License Inventory [49092038204](https://github.com/armanpreet-singh/meowCord/actions/runs/49092038204), LiveKit Windows [49092038231](https://github.com/armanpreet-singh/meowCord/actions/runs/49092038231), and MergeGuard [49092038224](https://github.com/armanpreet-singh/meowCord/actions/runs/49092038224) all completed successfully. Post-merge inventory [49094386494](https://github.com/armanpreet-singh/meowCord/actions/runs/49094386494) passed; artifact [16668018101](https://github.com/armanpreet-singh/meowCord/actions/runs/49094386494/artifacts/16668018101) is 14,621,984 bytes with SHA-256 `12185b8b07af8f37e6ce07f1fae2aafb74cf0e27adfd10f129e82a208de694f2`. ZIP integrity and digest verification passed.
**P0.78 result:** Both published vtable archives match their Slint lockfile checksums and embed `slint-ui/slint@e436f546f71481d786cbc2a74316b1be1ef678c1`. Final Windows validation covered the archive-derived v1.19.0 source pin, generated Cargo.lock classification, and package LICENSES symlink pointer/target identities.
**P0.79 evidence:** Archive SHA-256 values match the two Slint Cargo.lock rows: `d535c69e75b4e3c69e17205b5b37a91936c54086cecd339b70071500786acb9c` and `93d5848843a221ac268cfdd6bfd14e68d5d3dfa79d52c880aafab93f9517fb74`. Both archives embed source commit `b0fc6a7287a062fefb30133e6aecf0303f76357d`, at `helper_crates/const-field-offset` and `helper_crates/const-field-offset/macro`. Independent local Git-blob checks matched 7/7 parent-crate and 4/4 macro-crate source/license members. Each archive contains package-local MIT and Apache-2.0 texts. The old P0.30 zero-candidate record is preserved as historical inventory, not silently rewritten.
**P0.79 CI status:** The first push run [49224816338](https://github.com/armanpreet-singh/meowCord/actions/runs/49224816338) had zero jobs because a path-filter line was malformed; this was fixed in `7c39c794`. The P0.79 archive regression guard's inherited `0.5.1` assertion was corrected to `0.2.1` in `6e53dc4`. MergeGuard was aligned with the current project rule in `616b83e`: no separate owner comment is required; it retains dedicated bot identity (`FunctionFox-star`), same-repository, non-draft/default-branch, exact-head CI, failed/pending check and clean-mergeability gates. New exact-head inventory, LiveKit and MergeGuard runs are pending.
**Package review:** The post-merge inventory contains 839 package-review rows, all OPEN. Archive/source evidence is not legal clearance or redistribution approval.
**Outstanding project gates:** Physical Windows UI acceptance (P0.2), physical device/two-client voice acceptance (P0.3), combined acceptance (P0.4), full WebRTC/native notice review, and the Slint distribution-license decision remain open or blocked.
**Testing and performance:** P0.79 has independent offline archive-hash and Git-blob checks only. PowerShell/Windows CI is not yet verified. No performance benchmark was run; P0.79 changes evidence tooling, not runtime code.
**Exact next action:** Verify that PR #96 now starts real inventory, LiveKit Windows and MergeGuard checks; fix any actual failures and record exact-head results before merge.

## 1. Repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: `main`
- Main head at recovery: `056ce0b3db3cc4bfdaa9acd13e1eccfbe5f1487e`.
- Merged PRs: #92 (P0.76), #94 (P0.77), and #95 (P0.78).
- Active development branch: `audit/p0-79-const-field-offset-pair-0-2-1-evidence`, implementation commit `f71cd55ce146f4b659ec851e882dbe06c13ddb9b`.
- P0.78's exact-head inventory, LiveKit Windows and MergeGuard checks passed; the post-merge inventory artifact 16668018101 was downloaded and verified.
- P0.79 changes eight tracked files: six PowerShell scripts, the dependency-license workflow, and `docs/P0-79_CONST_FIELD_OFFSET_PAIR_0_2_1_LICENSE_EVIDENCE.md`. The current documentation reconciliation updates the handoff, roadmap, changelog and P0.78 evidence note.
- The first P0.79 push run 49224816338 had no jobs because of a malformed YAML path-list line. PR #96 includes the correction and explicit P0.79 pull_request path filters. Actual Windows validation remains pending.
- The current package-review inventory contains 839 rows, all OPEN. Choose subsequent packages from a freshly verified inventory and inspect existing branches before creating work.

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
- Select subsequent dependency work from a verified inventory and do not duplicate an existing branch or completed package.
- Never mark package-review rows legally cleared from source/evidence capture alone.
- P0.2/P0.3 physical device testing is not replaceable by CI.
- MergeGuard automatically merges open, non-draft, same-repository PRs targeting the default branch after all published exact-head checks complete successfully and GitHub confirms clean mergeability. It authenticates as the dedicated `FunctionFox-star` bot, excludes forks, preserves stale/pending/failed-check blocking, and rechecks PR eligibility and exact head immediately before merge. No separate repository-owner comment is required.

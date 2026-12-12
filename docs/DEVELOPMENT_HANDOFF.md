# meowCord Development Handoff

**Last reviewed:** 2026-12-13
**Current phase:** Phase 0, Windows technical validation, dependency evidence and merge-governance hardening.
**Current task:** P0.77 `slint-tokio / taffy 0.15.1` published archive and immutable source evidence. The exporters, regression guards and CI workflow integration are staged on `audit/p0-77-taffy-0-15-1-evidence-mainline-rebased`; draft PR #94 is the current review item, based on `main`. Exact archive/source results remain pending Windows CI.
**Last completed merged implementation task:** P0.76 `rspolib 0.1.2`, merged through PR [#92](https://github.com/armanpreet-singh/meowCord/pull/92) as `13163ca1a2049b31d8c2f86a7499313360cd926f` on 2026-12-12 at 20:46:00 UTC.
**Latest verified mainline commit:** `13163ca1a2049b31d8c2f86a7499313360cd926f`.
**P0.76 PR-head Dependency License Inventory:** [run 49022660313](https://github.com/armanpreet-singh/meowCord/actions/runs/49022660313) passed on head `0cf8a15563a2d67d4b2c8b30fc1f0f7e562ba897`; matching push run [49022653817](https://github.com/armanpreet-singh/meowCord/actions/runs/49022653817) also passed.
**P0.76 PR-head LiveKit Windows:** [run 49022660300](https://github.com/armanpreet-singh/meowCord/actions/runs/49022660300) passed.
**P0.76 MergeGuard:** [run 49022660260](https://github.com/armanpreet-singh/meowCord/actions/runs/49022660260) completed successfully. PR #92 is now merged.
**P0.76 post-merge inventory:** [run 49024223959](https://github.com/armanpreet-singh/meowCord/actions/runs/49024223959) was still running at the latest check.
**P0.76 inventory artifact:** [16610888118](https://github.com/armanpreet-singh/meowCord/actions/runs/48961172222/artifacts/16610888118), 13,567,439 bytes, SHA-256 `f803ae8916078e3516faa0931b596e6738057babe6431e9a7d99588239253667`, downloaded, ZIP-tested, and digest-verified. The 839-row queue remains all OPEN.
**P0.76 package identity:** `rspolib 0.1.2`; Slint Cargo.lock and published archive SHA-256 `4fda9a7796aff63a7b1b39ccc93fffaaf65e20042984b4843041a49ca4677535`; published archive size 54,704 bytes.
**P0.76 source identity:** `mondeja/rspolib@8170d99ebad29d894712ccb3dc6d0be2198d3055`, package path `rust`. All 65 published package files match immutable Git by size, SHA-256 and Git blob SHA-1.
**P0.76 license/build boundary:** zero package-local LICENSE/NOTICE candidates in the published crate; root MIT LICENSE is outside the package path and is source context only. `build.rs` is pure-Rust code generation with no native-link signal.
**P0.76 review disposition:** the P0.17 row remains `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`; candidate evidence count is 0. Evidence is not legal clearance or redistribution approval.
**Active review PR:** [#94](https://github.com/armanpreet-singh/meowCord/pull/94), draft P0.77, branch `audit/p0-77-taffy-0-15-1-evidence-mainline-rebased`, based directly on `main` at `13163ca1a2049b31d8c2f86a7499313360cd926f`. PR #93 is a superseded stacked draft and is being closed; its original branch remains preserved.
**P0.77 package identity:** `taffy 0.15.1`; Slint Cargo.lock checksum `31f7bd2d97198df05186f93a3a3c306845f40e8b3c22bf9279cdd7e5cf5fea7d`; upstream `DioxusLabs/taffy@0064bd54cbe38bf1d8bcd6ec6ab0704d45fb048a`. The published archive's actual member inventory and source crosswalk are not yet verified.
**P0.77 CI:** push inventory [49024224103](https://github.com/armanpreet-singh/meowCord/actions/runs/49024224103), PR inventory [49024230588](https://github.com/armanpreet-singh/meowCord/actions/runs/49024230588), and PR LiveKit [49024230590](https://github.com/armanpreet-singh/meowCord/actions/runs/49024230590) were running on the previous P0.77 head `64e57da087f8be038c4dbc77c9a5adcecffe332f`; MergeGuard [49024230592](https://github.com/armanpreet-singh/meowCord/actions/runs/49024230592) completed successfully. A new commit updating the handoff/roadmap will trigger fresh validation.
**Outstanding project gates:** physical Windows GUI/audio acceptance, complete WebRTC/native third-party notice review, Slint distribution-license choice and P0.4 combined validation remain open/blocked.

## 1. Repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: `main`
- Current verified `main` head: `a6a32f1a7f6cd5d2016489fb5f28e68ca6116509`.
- PR #91 is the latest merged implementation checkpoint (P0.75).
- PR #92 contains P0.76 and remains open/unmerged.
- On refreshed PR #92 head, Dependency License Inventory and MergeGuard are green; LiveKit Windows Audio PoC is still running.
- No open PR other than #92 was returned by GitHub's open-pull-request listing. P0.77 is a staged branch only, not another PR.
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

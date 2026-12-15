# meowCord Development Handoff

**Last reviewed:** 2026-12-15
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current task:** P0.80, `slint-tokio / objc-sys 0.3.5` published archive and immutable source evidence.
**Active branch:** `audit/p0-80-objc-sys-0-3-5-evidence`.
**Latest branch commit:** `f66b162cadb114d778bcde1045a7224fbb7d8dcb` (`fix(ci): trigger LiveKit Windows checks for P0.80`).
**Implementation commits:** `c63a00b964a4567ffc941f6eabe08cf2b29f8af3` added archive/source evidence tooling; `d2ebd9309f7e0422d3c95b3d699e279219517e87` integrated workflow gates and corrected the archive fixture; `4a6b849f4ea393594ee5fb695ade3351b052cac0` rebuilt the source exporter and orchestration; `b68ad99857feb7e74de2a14b7b355697f6151515` fixed a PowerShell parser interpolation; `f66b162cadb114d778bcde1045a7224fbb7d8dcb` added the LiveKit workflow branch/path filters and corrected the positive fixture's build snippet.
**Last completed merged task:** P0.79, `const-field-offset 0.2.1` and `const-field-offset-macro 0.2.1`, merged through [PR #96](https://github.com/armanpreet-singh/meowCord/pull/96) as `ed11ec1893e6343889b7639e42d44eb5f2d68003` on 2026-12-14 at 06:39:01 UTC.
**Latest verified mainline commit:** `ed11ec1893e6343889b7639e42d44eb5f2d68003`.
**P0.79 final-head CI:** Dependency License Inventory [49226182370](https://github.com/armanpreet-singh/meowCord/actions/runs/49226182370) passed 281/281, including the named const-field-offset pair capture; LiveKit Windows MSVC [49226182266](https://github.com/armanpreet-singh/meowCord/actions/runs/49226182266) passed 31/31; MergeGuard [49226182232](https://github.com/armanpreet-singh/meowCord/actions/runs/49226182232) passed. Post-merge inventory [49228697435](https://github.com/armanpreet-singh/meowCord/actions/runs/49228697435) passed 281/281. Artifact [16724318920](https://github.com/armanpreet-singh/meowCord/actions/runs/49228697435/artifacts/16724318920) is 14,705,691 bytes; the downloaded ZIP SHA-256 matched GitHub's digest `2aebb2da197223268581dc6fa9adb2cfb6e7d81ccda810154796d9380a74926d` and `unzip -t` reported no corrupt members. Post-merge MergeGuard run [49229674670](https://github.com/armanpreet-singh/meowCord/actions/runs/49229674670) succeeded.
**P0.80 package identity:** Slint Cargo.lock contains one `slint-tokio / objc-sys 0.3.5` row with SHA-256 `cdb91bdd390c7ce1a8607f35f3ca7151b65afc0ff5ff3b34fa350f7d7c7e4310`; the LiveKit lockfile must contain zero matching rows. Upstream tag `objc-sys-0.3.5` resolves to `madsmtm/objc2@4fc083f1c6d6784577e38b0ee8dbd344481e2fd2`, package path `crates/objc-sys`.
**P0.80 source findings:** The exact package manifest directly declares MIT, `links = "objc_0_3"`, and `build = "build.rs"`. The pinned root workspace has no workspace package license field; root `LICENSE.txt` contains MIT text but is outside the published crate root. The custom build script emits Objective-C runtime link directives and may compile `extern/exception.m` through the optional `cc` feature. These are build/source facts, not legal clearance or proof those runtimes are linked into a Windows binary.
**P0.80 implementation status:** Six PowerShell files, both Windows workflow integrations and `docs/P0-80_OBJC_SYS_0_3_5_LICENSE_EVIDENCE.md` are committed. PR [#97](https://github.com/armanpreet-singh/meowCord/pull/97) is open and non-draft. The first push inventory run [49554571371](https://github.com/armanpreet-singh/meowCord/actions/runs/49554571371) failed at `Validate inventory script syntax`: PowerShell parsed `$archiveName:` as a scoped variable. This is fixed by bracing the variable in `b68ad998`; the synthetic Objective-C build snippet was also corrected to declare its builder. The LiveKit Windows workflow initially had no P0.80 branch/path filter, so `f66b162` adds the branch and P0.80 files to its push and pull_request filters. Fresh exact-head checks for PR #97 are pending. `pwsh` is not installed in the editing environment, so no local PowerShell execution is claimed.
**Package review:** The latest post-merge inventory retains 839 package-review rows, all OPEN. The `objc-sys` row remains P2 / `STANDARD_IDENTITY_MISSING_EVIDENCE` / OPEN pending exact archive validation and human license/notice review. Archive/source capture is not legal clearance or redistribution approval.
**Outstanding project gates:** Physical Windows UI acceptance (P0.2), physical device/two-client voice acceptance (P0.3), combined acceptance (P0.4), full WebRTC/native third-party notice review, and the Slint distribution-license decision remain open or blocked.
**Testing and performance:** P0.80 has repository/static checks only. Exact archive extraction, positive/negative fixtures, source crosswalk, output manifests and workflow syntax are assigned to Windows CI. No performance benchmark was run; P0.80 changes evidence tooling, not runtime code.
**Exact next action:** Verify the refreshed PR #97 head starts Dependency License Inventory, LiveKit Windows MSVC and MergeGuard. Inspect the P0.80 archive/source steps, fix any genuine failures, and allow auto-merge only after every exact-head check succeeds and GitHub confirms clean mergeability.

## 1. Repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: `main`
- Main head: `ed11ec1893e6343889b7639e42d44eb5f2d68003`.
- Merged dependency-evidence PRs include #92 (P0.76), #94 (P0.77), #95 (P0.78), and #96 (P0.79).
- Active feature branch: `audit/p0-80-objc-sys-0-3-5-evidence`, latest commit `4a6b849f4ea393594ee5fb695ade3351b052cac0`.
- P0.80 changed files: six PowerShell exporter/fixture/orchestration scripts, both dependency-inventory and LiveKit Windows workflow files, the P0.80 evidence note, handoff, roadmap, changelog and P0.17 source-review note.
- PR #97 is open, non-draft, targets `main`, and currently points to `f66b162cadb114d778bcde1045a7224fbb7d8dcb`.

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

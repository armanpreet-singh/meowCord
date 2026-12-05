# meowCord Development Handoff

**Last reviewed:** 2026-12-05  
**Current phase:** Phase 0, technical validation  
**Current task:** P0.3, complete LiveKit Windows build and runtime validation  
**Overall status:** In progress. The two isolated PoCs exist; CI is validating the PR. No production app or physical audio validation is complete.

## 1. Repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: `main`
- Active development branch: `feature/livekit-windows-poc`
- Open PR: [#1, Windows voice stack proof-of-concepts](https://github.com/armanpreet-singh/meowCord/pull/1)
- PR target: `main`
- Last inspected PR head before the documentation-only files in this checkpoint: `89eba5de33d089286eef8f63754892d8b7cde960`
- That implementation checkpoint's parent lineage begins at original baseline `bdd3cf4aafd7a933d5177bb6281c26a2af47abe9`.
- At the last comparison, the PR branch was 32 commits ahead and 1 commit behind `main`. The later `main` commit added `GPT_new-session.txt`; the PR does not modify or delete that file.
- The PR was reported mergeable by GitHub. No merge has been performed.
- The latest documentation commits on this branch added `ROADMAP.md` and `CHANGELOG.md`; this handoff refresh follows them. GitHub branch history is the source of truth for the exact current head SHA.

## 2. Always-maintained project records

These three files are required project records and must be maintained together:

| File | Responsibility | Update rule |
|---|---|---|
| `docs/DEVELOPMENT_HANDOFF.md` | Remembers exactly where development stopped | Update at every development checkpoint, before ending a session, and when CI or task state changes materially |
| `ROADMAP.md` | Remembers what needs to be built | Update when priorities, task status, sequencing, scope or acceptance criteria change |
| `CHANGELOG.md` | Records what changed over time | Add an entry for each meaningful implementation, documentation, configuration or behavior change; distinguish unreleased work from released versions |

Do not let these documents contradict one another. The handoff describes the current verified state, the roadmap describes remaining work, and the changelog records historical changes. Keep them on the development branch and include their updates in the relevant PR. Do not commit directly to `main` by default.

## 3. Completed implementation

### Repository baseline and technical evaluation

- Original baseline commit: `bdd3cf4aafd7a933d5177bb6281c26a2af47abe9`.
- The baseline repository contained only `README.md`; the original README has been preserved.
- The separate `GPT_new-session.txt` file was subsequently added on `main`; it is preserved and is not part of the current feature diff.
- Technology and licensing review: `docs/architecture/TECHNOLOGY_EVALUATION.md`.
- Slint licensing route remains undecided. No project-wide license has been asserted and no root `LICENSE` file has been created.

### P0.2, Slint + Tokio Windows PoC

Files:
- `poc/slint-tokio-windows/Cargo.toml`
- `poc/slint-tokio-windows/build.rs`
- `poc/slint-tokio-windows/src/main.rs`
- `poc/slint-tokio-windows/ui/main.slint`
- `poc/slint-tokio-windows/README.md`
- `.github/workflows/slint-tokio-poc.yml`

Implemented:
- Slint window with Start and Cancel controls.
- Single-worker Tokio runtime.
- Cancellable asynchronous task and UI-thread result dispatch through Slint's event loop.
- Graceful runtime shutdown and a Tokio runtime unit test.
- Pinned published Slint and slint-build crates to 1.19.1.

Automated validation:
- Windows run [47501246155](https://github.com/armanpreet-singh/meowCord/actions/runs/47501246155) passed Format, Check, Test, Clippy and Release build.
- Manual Windows desktop launch, button, responsiveness, cancellation and shutdown tests remain outstanding.

### P0.3, LiveKit Windows audio PoC

Files:
- `poc/livekit-windows/Cargo.toml`
- `poc/livekit-windows/src/main.rs`
- `poc/livekit-windows/README.md`
- `.cargo/config.toml`
- `.github/workflows/livekit-windows-poc.yml`

Implemented:
- Pinned official LiveKit Rust client release 0.12.2.
- `--list-devices` initializes `PlatformAudio` and lists recording/playout devices.
- `--join` reads `LIVEKIT_URL` and `LIVEKIT_TOKEN` from environment variables.
- Optional recording and playout device IDs can be selected through environment variables.
- Initializes platform audio, creates and publishes a microphone track, monitors room events and closes on Ctrl+C.
- Windows x86_64 and aarch64 MSVC static CRT rustflags are recorded in the root Cargo config.
- Missing environment variables return typed I/O errors.
- No API keys, API secrets or LiveKit tokens are committed.

Automated validation last reviewed for the previous PR head:
- LiveKit PR run [47502599434](https://github.com/armanpreet-singh/meowCord/actions/runs/47502599434): Format and Check passed; Test was in progress; Clippy and Release link were pending.
- Slint + Tokio PR run [47502599440](https://github.com/armanpreet-singh/meowCord/actions/runs/47502599440): Format, Check, Test and Clippy passed; Release build was in progress.
- LiveKit push run [47502010433](https://github.com/armanpreet-singh/meowCord/actions/runs/47502010433): Format, Check, Test and Clippy passed; Release link was in progress.

These run IDs were attached to the pre-documentation PR head. The Roadmap, Changelog and handoff commits advance the PR head and cause new PR validation runs. Inspect the latest checks for the current PR head before merging. Never treat an in-progress release-link step as passed.

## 4. Architecture status

**Proposed stack, not yet approved for production:**
- Native UI: Slint
- Async runtime: Tokio
- Voice client: LiveKit Rust SDK
- Backend: Rust + Axum + Tokio
- Token generation: `livekit-api`
- Voice infrastructure: LiveKit Cloud

The current code consists of isolated proof-of-concepts. There is no production Cargo workspace, integrated application, backend, authentication flow, invitation lifecycle, persistence layer or distributable desktop application yet.

## 5. Testing and acceptance status

| Check | Latest verified state |
|---|---|
| Slint + Tokio format | Pass |
| Slint + Tokio compile check | Pass |
| Slint + Tokio tests | Pass |
| Slint + Tokio Clippy | Pass |
| Slint + Tokio Windows release build | Pass on run 47501246155 |
| LiveKit format | Pass |
| LiveKit compile check | Pass on push run 47502010433 and PR run 47502599434 |
| LiveKit tests | Pass on push run 47502010433; PR run 47502599434 was in progress at last review |
| LiveKit Clippy | Pass on push run 47502010433; PR run 47502599434 was pending at last review |
| LiveKit Windows release link | Not yet confirmed; push run 47502010433 was in progress |
| Manual Slint window validation | Not run |
| Real microphone/speaker enumeration | Not run |
| Microphone publishing and remote playback | Not run |
| Two-client room communication | Not run |
| Reconnect and device/resource cleanup | Not run |
| Performance measurements | Not run |
| Full dependency license audit | Not run |

There is no local Windows desktop or physical audio-device access in this session. Do not claim the GUI or audio features work at runtime until the manual tests are performed on a real Windows machine.

## 6. Known decisions and blockers

1. Finish the current PR's Windows CI checks, especially the LiveKit release link, on the latest PR head.
2. Run both PoCs on a real Windows 10/11 machine.
3. Validate physical audio device enumeration, capture, playout and a two-client session.
4. Select and document the Slint licensing route before distributing binaries.
5. Run a transitive dependency license audit when a real workspace and lockfile exist.
6. Do not begin production Phase 1 until Phase 0 acceptance criteria in `ROADMAP.md` are satisfied.
7. Do not commit secrets, API keys or room tokens.

## 7. Next actions

1. Inspect the latest PR #1 head SHA and the newest GitHub Actions runs attached to it.
2. Resolve any CI failure. Do not merge while required checks are pending or failing.
3. When the current PR checks pass, squash-merge PR #1 into `main` and verify the resulting merge state and commit.
4. Arrange manual Windows GUI and LiveKit audio tests. Record the machine, OS, devices, test steps and result.
5. Update this handoff, `ROADMAP.md` and `CHANGELOG.md` with the verified outcome.
6. Only after Phase 0 acceptance, create a production workspace on a new feature branch and start Phase 1.

## 8. GitHub change workflow

For every future implementation task:

1. Inspect the current repository, handoff, roadmap, changelog and open PRs before editing.
2. Create or continue a feature branch from the correct current base.
3. Make one logical change and inspect the diff.
4. Run applicable local and CI checks.
5. Update all three project records when the task changes checkpoint, planned work or repository history.
6. Push/commit to the feature branch and create or update a PR targeting `main`.
7. Verify checks on the exact PR head SHA.
8. Merge only after checks pass, then verify that GitHub reports the PR as merged.
9. Record the merge and next task in the project records.

Never report a commit, build, test or merge as successful without verifying its result.

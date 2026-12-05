# meowCord Development Handoff

**Last reviewed:** 2026-12-05  
**Current phase:** Phase 0, Windows technical validation  
**Current task:** P0.3.3, interactive local microphone mute/unmute controls  
**Overall status:** PRs #1, #2 and #3 are merged and their Windows build gates passed. PR #4 contains P0.3.3 and its Windows workflow is running. Physical Windows GUI and audio acceptance remain outstanding.

## 1. Repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: `main`
- PR #1 merged as `00a9f7db4f61fef09884c81eb2ede4d0fba119b4`.
- PR #2 merged as `73e030cd0541f0622d1c03307a81a37f85afd167`.
- PR #3 merged as `e51d328882af5a0ad1e42d4f35aa0c37ddcd662c` on 2026-12-05 10:04:37 UTC.
- PR #3 final Windows workflow [47506461183](https://github.com/armanpreet-singh/meowCord/actions/runs/47506461183) passed Format, Check, Test, Clippy and Release link.
- Active development branch: `feature/livekit-microphone-mute-controls`.
- PR [#4, interactive microphone mute controls](https://github.com/armanpreet-singh/meowCord/pull/4) is open against `main`.
- The original README and `GPT_new-session.txt` remain preserved.
- No production app, production Cargo workspace or backend exists yet.

## 2. Required project records

Keep these three files updated together in every development PR:

| File | Responsibility |
|---|---|
| `docs/DEVELOPMENT_HANDOFF.md` | Exact point development stopped, blockers and next action |
| `ROADMAP.md` | Planned work, order, acceptance gates and status |
| `CHANGELOG.md` | Historical record of actual changes |

The handoff is the current verified state, the roadmap is future work, and the changelog is historical. Keep their status statements consistent. Do not commit directly to `main` by default.

## 3. Completed technical-validation work

### P0.1, repository and technology review

- Original repository baseline: `bdd3cf4aafd7a933d5177bb6281c26a2af47abe9`.
- Technology/licensing evaluation: `docs/architecture/TECHNOLOGY_EVALUATION.md`.
- Slint licensing remains unresolved. No project-wide license or root `LICENSE` is asserted.

### P0.2, Slint + Tokio Windows PoC

- Source: `poc/slint-tokio-windows/`
- Windows workflow: `.github/workflows/slint-tokio-poc.yml`
- Demonstrates a Slint Start/Cancel UI, one-worker Tokio runtime, cancellable async work, UI-thread result dispatch and graceful shutdown.
- Published Slint and slint-build are pinned to 1.19.1.
- Merged PR #1 run [47503047456](https://github.com/armanpreet-singh/meowCord/actions/runs/47503047456) passed Format, Check, Test, Clippy and Release build.
- Manual Windows desktop launch, responsiveness, Start/Cancel and shutdown checks remain not run.

### P0.3, LiveKit Windows audio PoC

- Source: `poc/livekit-windows/`
- Windows workflow: `.github/workflows/livekit-windows-poc.yml`
- LiveKit Rust SDK pinned to 0.12.2.
- `--list-devices` enumerates microphone and speaker devices.
- `--join` reads `LIVEKIT_URL` and short-lived `LIVEKIT_TOKEN` from environment variables.
- Optional input/output device selection is supported by device ID.
- Initializes `PlatformAudio`, publishes a microphone track, enables remote auto-subscription, reports room and track lifecycle events, and closes on Ctrl+C or console quit.
- PlatformAudio provides the native WebRTC audio-device path for microphone capture and subscribed remote speaker playout.
- Windows linker flags for MSVC are recorded in the root Cargo config.
- Merged PR #1 LiveKit run [47503047453](https://github.com/armanpreet-singh/meowCord/actions/runs/47503047453) passed Format, Check, Test, Clippy and Release link.

### P0.3.1, remote audio and room lifecycle observability

- Merged PR #2: https://github.com/armanpreet-singh/meowCord/pull/2
- Merge commit: `73e030cd0541f0622d1c03307a81a37f85afd167`.
- Final Windows run [47505203409](https://github.com/armanpreet-singh/meowCord/actions/runs/47505203409) passed Format, Check, Test, Clippy and Release link.
- Explicit `auto_subscribe = true`.
- Reports remote participant and track subscribe/unsubscribe, subscription failure, reconnect and disconnect events.
- Suppresses raw room-event payloads from logs so refreshed tokens and user data are not dumped.
- README distinguishes subscription event delivery from proof of audible output.

### P0.3.2, Windows voice-processing configuration

- Merged PR #3: https://github.com/armanpreet-singh/meowCord/pull/3
- Merge commit: `e51d328882af5a0ad1e42d4f35aa0c37ddcd662c`.
- Final Windows workflow [47506461183](https://github.com/armanpreet-singh/meowCord/actions/runs/47506461183) passed Format, Check, Test, Clippy and Release link.
- Explicit AEC, NS and AGC options are configured before room connection.
- Hardware processing preference is disabled for Windows desktop, selecting the SDK-documented WebRTC software APM path.
- Hardware availability is printed as capability diagnostics only, not proof of acoustic quality.
- README includes manual acoustic verification steps.

## 4. Current task: P0.3.3 interactive microphone mute controls

**Branch:** `feature/livekit-microphone-mute-controls`

Implementation commits:
- `26d37a6885088cf99ea697c5064f6012cc4be59b`: console command parser, background stdin reader and LiveKit microphone mute controls.
- `84607d27a14bb25b68c513a0a316ed8975f19b0c`: enable Tokio `sync` feature for the command channel.
- `63467eae966ead7c2e4bd21ad3db5318f29ed063`: consolidate parser test imports.
- `482627fea1c2b0c6b328148466ff28eb025377e3`: document console commands and mute acceptance tests.
- `7b49d2854adf99fda019598a1885184c3ce6ec7f`: roadmap status update.
- `78092f9b3ad4eb5b2e8e6bd06a7b0a790b745dce`: changelog update.
- `f2194f50baa86044c73d03a6f502313ef12a4126`: rustfmt-friendly test import layout.
- `d080406e19bd9e82bf9c13c49efd4a394c6016b8`: add a 30-minute timeout to the LiveKit Windows validation job.
- `d473965bd821acee1f3ec8099818dfeddfde2c21` and `d1c9f074aa5e77fb005ff2493399991ecff29d59`: record PR #4 scope and CI timeout in roadmap/changelog.
- `6ebcfdc1639c1aae8689a3531b700e792110dc7e`: trigger the LiveKit Windows PR workflow when any of the three project records changes.

Changes in `poc/livekit-windows/src/main.rs`:
- Adds commands `mute`/`m`, `unmute`/`u`, `toggle`/`t`, `status`/`s`, `help`/`h`, and `quit`/`q`.
- Uses LiveKit `LocalAudioTrack::mute()`, `unmute()` and `is_muted()` methods from the pinned v0.12.2 SDK.
- Reads stdin on a dedicated standard thread and sends lines through a Tokio unbounded channel.
- Handles commands in the same `tokio::select!` loop as LiveKit room events and Ctrl+C.
- EOF on console input requests a clean disconnect.
- Adds parser unit coverage for accepted aliases, whitespace/case handling and unknown commands.
- The existing room lifecycle, voice-processing and audio-device behavior is retained.

README updates in `poc/livekit-windows/README.md` explain the command list and add manual two-client mute propagation, unmute, status and quit checks.

**Pull request:** [#4, interactive microphone mute controls](https://github.com/armanpreet-singh/meowCord/pull/4). Current PR head: `f2194f50baa86044c73d03a6f502313ef12a4126`.

**Validation:** the first Windows run [47507831392](https://github.com/armanpreet-singh/meowCord/actions/runs/47507831392) started on the initial code head. Follow-up runs [47507868819](https://github.com/armanpreet-singh/meowCord/actions/runs/47507868819) and [47507879616](https://github.com/armanpreet-singh/meowCord/actions/runs/47507879616) were triggered by project-record updates. The workflow now also has a 30-minute limit and watches the three project records. A final-head run must pass Format, Check, Test, Clippy and Release link before merge. Do not claim mute propagation works over the network until the physical two-client acceptance test is performed.

## 5. Current acceptance status

| Gate | Status |
|---|---|
| P0.2 Windows Format/Check/Test/Clippy/Release | Pass |
| P0.3 Windows Format/Check/Test/Clippy/Release link | Pass |
| P0.3.1 Windows Format/Check/Test/Clippy/Release link | Pass |
| P0.3.2 Windows Format/Check/Test/Clippy/Release link | Pass |
| P0.3.3 console command parser and controls | Implemented; run 47507831392 is installing Rust, all test steps pending |
| Manual Slint desktop launch and interaction | Not run |
| Physical microphone/speaker enumeration | Not run |
| Mic capture and remote speaker output | Not run |
| Two-client bidirectional audio | Not run |
| Two-client mute/unmute propagation | Not run |
| AEC acoustic echo test | Not run |
| NS/AGC repeatable input test | Not run |
| Reconnect and resource cleanup on devices | Not run |
| Performance measurement | Not run |
| Full dependency license audit | Not run |

GitHub Actions can validate source, tests, lint and release linking on a Windows runner. It cannot prove physical-device operation, acoustic quality, mute propagation between real clients or human-audible output. These manual tests remain mandatory.

## 6. Remaining blockers

1. Complete PR #4 Windows checks on the latest head SHA: Format, Check, Test, Clippy and Release link.
2. Arrange physical Windows testing for the Slint UI and LiveKit audio path.
3. Record Windows version, hardware and repeatable device/audio test outcomes.
4. Verify two-client audio, mute/unmute propagation, echo behavior, noise suppression, gain consistency and disconnect/reconnect cleanup.
5. Choose and document the Slint license route before distributing binaries.
6. Run a complete transitive dependency and native-component license audit against a real lockfile before release.
7. Keep P0.4 and production Phase 1 blocked until the Phase 0 acceptance checklist in `ROADMAP.md` passes.

## 7. Exact next actions

1. Verify Windows LiveKit checks on PR #4's latest head: Format, Check, Test, Clippy and Release link.
2. Fix any failures and update all three project records.
3. Merge only when required checks pass, then verify the merge commit.
4. Arrange and perform the physical Windows GUI/audio acceptance tests.
5. Begin P0.4/Phase 1 integration only after Phase 0 gates are satisfied.

## 8. GitHub workflow

For every chunk:
1. Inspect `main`, all three project records, open PRs and recent CI.
2. Create a feature branch from the current `main`.
3. Make one coherent change and inspect the diff.
4. Run applicable checks.
5. Update all three project records together.
6. Open or update a PR to `main`.
7. Verify CI on the exact PR head.
8. Merge only after checks pass; verify the merge.
9. Record the resulting merge commit and next task.

Never report a build, test or merge as successful without verifying GitHub. Never commit credentials, tokens or secrets.

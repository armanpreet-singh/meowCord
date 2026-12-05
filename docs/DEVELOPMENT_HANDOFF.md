# meowCord Development Handoff

**Last reviewed:** 2026-12-05  
**Current phase:** Phase 0, Windows technical validation  
**Current task:** P0.3.2, explicit Windows voice-processing configuration and diagnostics  
**Overall status:** PR #1 and PR #2 are merged; their Windows CI gates passed. P0.3.2 is implemented on a new branch and awaits fresh Windows CI. Physical Windows GUI and audio acceptance remain outstanding.

## 1. Repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: `main`
- PR #1 merged as `00a9f7db4f61fef09884c81eb2ede4d0fba119b4`.
- PR #2 merged as `73e030cd0541f0622d1c03307a81a37f85afd167` on 2026-12-05 09:47:49 UTC.
- PR #2 final Windows workflow [47505203409](https://github.com/armanpreet-singh/meowCord/actions/runs/47505203409) passed Format, Check, Test, Clippy and Release link.
- Active development branch: `feature/livekit-voice-processing-config`.
- PR [#3, configure Windows voice processing](https://github.com/armanpreet-singh/meowCord/pull/3) is open against `main`.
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
- Initializes `PlatformAudio`, publishes a microphone track, enables remote auto-subscription, reports room and track lifecycle events, and closes on Ctrl+C.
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

## 4. Current task: P0.3.2 voice processing

**Branch:** `feature/livekit-voice-processing-config`  
**Code commits:** `3828d830061338aea5e1dcfc851c31aa246b9dbc` and `19ff9d67867d2a699858d3778a1b720c0bf06abb`.

Changes in `poc/livekit-windows/src/main.rs`:
- Defines explicit `AudioProcessingOptions`: AEC enabled, NS enabled, AGC enabled, hardware processing preference disabled.
- Applies the configuration immediately after `PlatformAudio::new()` and before room connection.
- Applies the same setup in `--list-devices` to expose capability information during device checks.
- Prints the selected configuration and hardware AEC/NS/AGC availability.
- Adds a unit test asserting the explicit voice-processing options.

The pinned LiveKit v0.12.2 source documents desktop audio processing as WebRTC software APM and the hardware preference as ignored on desktop. Capability output is diagnostic only; it does not prove that an acoustic effect is working or that call quality is good.

Documentation change:
- `poc/livekit-windows/README.md` now explains the audio-processing defaults and adds manual AEC/NS/AGC test steps.
- `ROADMAP.md` marks P0.3.1 done and P0.3.2 in progress.
- `CHANGELOG.md` records the new configuration.
- This handoff is being refreshed for P0.3.2.

**Pull request:** [#3, configure Windows voice processing](https://github.com/armanpreet-singh/meowCord/pull/3). Initial PR head: `565d7ec7804f6cee439f83895f713adc8c05504a`.

**Validation:** Windows run [47506296792](https://github.com/armanpreet-singh/meowCord/actions/runs/47506296792) was triggered on the initial PR head and is in progress. Verify Format, Check, Test, Clippy and Release link on the final PR head after the handoff update. Do not mark the new code validated until all steps pass.

## 5. Current acceptance status

| Gate | Status |
|---|---|
| P0.2 Windows Format/Check/Test/Clippy/Release | Pass |
| P0.3 Windows Format/Check/Test/Clippy/Release link | Pass |
| P0.3.1 Windows Format/Check/Test/Clippy/Release link | Pass |
| P0.3.2 voice-processing source | Implemented; new Windows CI pending |
| Manual Slint desktop launch and interaction | Not run |
| Physical microphone/speaker enumeration | Not run |
| Mic capture and remote speaker output | Not run |
| Two-client bidirectional audio | Not run |
| AEC acoustic echo test | Not run |
| NS/AGC repeatable input test | Not run |
| Reconnect and resource cleanup on devices | Not run |
| Performance measurement | Not run |
| Full dependency license audit | Not run |

GitHub Actions can validate source, tests, lint and release linking on a Windows runner. It cannot prove physical-device operation, acoustic quality or human-audible output. These manual tests remain mandatory.

## 6. Remaining blockers

1. Complete P0.3.2 Windows PR checks.
2. Arrange physical Windows testing for the Slint UI and LiveKit audio path.
3. Record Windows version, hardware and repeatable device/audio test outcomes.
4. Verify two-client audio, echo behavior, noise suppression, gain consistency and disconnect/reconnect cleanup.
5. Choose and document the Slint license route before distributing binaries.
6. Run a complete transitive dependency and native-component license audit against a real lockfile before release.
7. Keep P0.4 and production Phase 1 blocked until the Phase 0 acceptance checklist in `ROADMAP.md` passes.

## 7. Exact next actions

1. Verify all Windows LiveKit checks on PR #3's final head: Format, Check, Test, Clippy and Release link.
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

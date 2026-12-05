# meowCord Development Handoff

**Last reviewed:** 2026-12-05  
**Current phase:** Phase 0, Windows technical validation  
**Current task:** P0.3.4, local remote-speaker mute/unmute controls  
**Overall status:** PRs #1 through #4 are merged. PR #4's final Windows workflow status is still not fully confirmed. PR #5 is open with P0.3.4; an initial formatting-only failure was corrected and the latest Windows validation is running on the updated code head. Physical Windows GUI and audio acceptance remain outstanding.

## 1. Repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: `main`
- PR #1 merged as `00a9f7db4f61fef09884c81eb2ede4d0fba119b4`.
- PR #2 merged as `73e030cd0541f0622d1c03307a81a37f85afd167`.
- PR #3 merged as `e51d328882af5a0ad1e42d4f35aa0c37ddcd662c`.
- PR #4 merged as `a38e7318db1c338f9f44819fc218832d7bbd2a71` on 2026-12-05 10:09:36 UTC.
- Current verified `main` head at this checkpoint is the PR #4 merge commit above.
- PR #4 final-head Windows run [47508047432](https://github.com/armanpreet-singh/meowCord/actions/runs/47508047432) passed Format. Check was in progress; Test, Clippy and Release link were still pending at last inspection.
- Active development branch: `feature/livekit-speaker-mute-controls`.
- PR [#5, local speaker mute controls](https://github.com/armanpreet-singh/meowCord/pull/5) is open against `main`.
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
- Initializes `PlatformAudio`, configures AEC/NS/AGC, publishes a microphone track, enables remote auto-subscription, reports room and track lifecycle events, and closes on Ctrl+C or console quit.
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

### P0.3.3, interactive microphone mute controls

- Merged PR #4: https://github.com/armanpreet-singh/meowCord/pull/4
- Merge commit: `a38e7318db1c338f9f44819fc218832d7bbd2a71`.
- Adds local microphone `mute`, `unmute`, `toggle`, `status`, `help` and `quit` commands.
- Reads console input on a dedicated standard thread and forwards commands over a Tokio channel so room events and Ctrl+C handling remain responsive.
- Adds parser unit tests.
- Final-head Windows run [47508047432](https://github.com/armanpreet-singh/meowCord/actions/runs/47508047432) passed Format; Check was still running and Test, Clippy and Release link were pending at last inspection. CI status is not yet fully verified even though the PR has been merged.

## 4. Current task: P0.3.4 local remote-speaker mute controls

**Branch:** `feature/livekit-speaker-mute-controls`

Current code commits:
- `cff05fba43256303ff66dc3aac25f1e2f88ffd77`: local remote-speaker mute controls and remote track state handling.
- `eab7a2b4787e207aa12ede90ecb19cc54ddaa17e`: parser tests for speaker command aliases.
- `f406deacf6f2b2b187aa0be34139e8ff6b3d6020`: README instructions and manual acceptance checks.
- `fb280c070b146dc403a607d7d997bda25fd0f603`: 30-minute Windows CI timeout and project-record path filters.
- `addffb8b3ecc916c1711865363d464b1788b479b`: roadmap update.
- `019c2435833a0a018ff96952f6b4561bae4c6887`: initial changelog update.
- `b22fbc57b68e22e7f81888121fa21b33cdbfbb77`: changelog update for mute-policy tests and CI hardening.
- `a87d4dc1d36eb037ae4e5d79ab6415edbecd4772`: update project records with PR #5 and its initial CI run.
- `1367d925b8e1f0a85b41566c73121b2bbfdf4573`: correct rustfmt formatting in the speaker-unmute parser test.
- `d53d20d3c2ac0286be5d183882b0799a84d5aa55`: handoff checkpoint refresh.
- `b22fbc57b68e22e7f81888121fa21b33cdbfbb77`: changelog update for mute-policy tests and CI hardening.

Changes in `poc/livekit-windows/src/main.rs`:
- Adds commands `speaker-mute`/`sm`, `speaker-unmute`/`su`, and `speaker-toggle`/`st`.
- Tracks subscribed remote audio tracks.
- Uses LiveKit v0.12.2 `RemoteAudioTrack::disable()` and `enable()` to control only this client's remote playback.
- Applies speaker mute to new remote audio subscriptions while speaker mute is active.
- Removes remote tracks from the local collection when they are unsubscribed.
- Handles remote publisher `TrackMuted` and `TrackUnmuted` events so local speaker unmute does not override a publisher's own muted state.
- Extends `status` to show local microphone state, local speaker state and subscribed remote audio track count.
- Adds a pure policy helper and unit tests for the combination of local speaker mute and remote publisher mute state.

README changes in `poc/livekit-windows/README.md`:
- Documents microphone and local speaker commands and their separate semantics.
- Adds two-client speaker mute/unmute acceptance steps.
- Explains the CI workflow's 30-minute timeout and project-record path triggers.

CI workflow changes in `.github/workflows/livekit-windows-poc.yml`:
- Caps the Windows job at 30 minutes.
- Includes `DEVELOPMENT_HANDOFF.md`, `ROADMAP.md` and `CHANGELOG.md` in the pull-request path filter so project-record changes trigger the Windows workflow.

**Pull request:** [#5, local speaker mute controls](https://github.com/armanpreet-singh/meowCord/pull/5), targeting `main`. Current PR head: `65222c6f99304b4cc4720b96139d8bc7e06aaf39`.

**Validation:** the first PR run [47508587777](https://github.com/armanpreet-singh/meowCord/actions/runs/47508587777) failed at Format only because one parser-test assertion needed rustfmt line wrapping. This was corrected in commit `1367d925b8e1f0a85b41566c73121b2bbfdf4573`. The latest Windows run [47508707334](https://github.com/armanpreet-singh/meowCord/actions/runs/47508707334) is running on the corrected code head `1367d925b8e1f0a85b41566c73121b2bbfdf4573`; the runner is checking out the repository and later steps are pending. The local speaker mute behavior and preservation of publisher mute state also require two real Windows clients for manual verification.

## 5. Current acceptance status

| Gate | Status |
|---|---|
| P0.2 Windows Format/Check/Test/Clippy/Release | Pass |
| P0.3 Windows Format/Check/Test/Clippy/Release link | Pass |
| P0.3.1 Windows Format/Check/Test/Clippy/Release link | Pass |
| P0.3.2 Windows Format/Check/Test/Clippy/Release link | Pass |
| P0.3.3 microphone command parser and controls | Merged; final-head CI partly pending at last inspection |
| P0.3.4 local remote-speaker mute control | Implemented; new Windows CI pending |
| Manual Slint desktop launch and interaction | Not run |
| Physical microphone/speaker enumeration | Not run |
| Mic capture and remote speaker output | Not run |
| Two-client bidirectional audio | Not run |
| Two-client microphone mute/unmute propagation | Not run |
| Local speaker mute/unmute behavior | Not run |
| Preservation of remote publisher mute state | Not run |
| AEC acoustic echo test | Not run |
| NS/AGC repeatable input test | Not run |
| Reconnect and resource cleanup on devices | Not run |
| Performance measurement | Not run |
| Full dependency license audit | Not run |

GitHub Actions can validate source, tests, lint and release linking on a Windows runner. It cannot prove physical-device operation, acoustic quality, remote mute propagation or human-audible output. These manual tests remain mandatory.

## 6. Remaining blockers

1. Complete PR #5 Windows checks on the latest head: Format, Check, Test, Clippy and Release link.
2. Arrange physical Windows testing for the Slint UI and LiveKit audio path.
3. Record Windows version, hardware and repeatable device/audio test outcomes.
4. Verify two-client audio, microphone mute propagation, local speaker mute, remote publisher mute preservation, AEC/NS/AGC and disconnect/reconnect cleanup.
5. Choose and document the Slint license route before distributing binaries.
6. Run a complete transitive dependency and native-component license audit against a real lockfile before release.
7. Keep P0.4 and production Phase 1 blocked until the Phase 0 acceptance checklist in `ROADMAP.md` passes.

## 7. Exact next actions

1. Verify all Windows LiveKit checks on PR #5's latest head: Format, Check, Test, Clippy and Release link.
3. Fix any failures and update all three project records.
4. Merge only when required checks pass, then verify the merge commit.
5. Arrange and perform the physical Windows GUI/audio acceptance tests.
6. Begin P0.4/Phase 1 integration only after Phase 0 gates are satisfied.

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

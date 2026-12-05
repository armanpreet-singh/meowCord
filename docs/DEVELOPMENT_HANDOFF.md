# meowCord Development Handoff

**Last reviewed:** 2026-12-05  
**Current phase:** Phase 0, Windows technical validation  
**Current task:** P0.2.1, guard Slint + Tokio task lifecycle against stale completion events  
**Overall status:** PRs #1 through #9 are merged. PR #9 merged as `2de9eccf6916493e20e33bc72940bd5df0e30ed4`; final Windows run [47520171582](https://github.com/armanpreet-singh/meowCord/actions/runs/47520171582) passed Format, Check, Test, executable build, all 12 process-level smoke cases, Clippy and Release link. PR #10 adds Slint task lifecycle guards and regression tests. Its first exact-head Windows Slint run passed Format, Check and all 6 tests, then failed Clippy on a collapsible nested `if`; commit `8007e4b3f62b8e64deefa910c431e6a8684581cd` applies the let-chain correction. Fresh Windows validation after this correction and the synchronized documentation update is pending. Physical Windows GUI and audio acceptance remain outstanding.

## 1. Repository checkpoint

- Repository: https://github.com/armanpreet-singh/meowCord
- Default branch: `main`
- Current verified `main` head: `2de9eccf6916493e20e33bc72940bd5df0e30ed4`.
- PR #1 merged as `00a9f7db4f61fef09884c81eb2ede4d0fba119b4`.
- PR #2 merged as `73e030cd0541f0622d1c03307a81a37f85afd167`.
- PR #3 merged as `e51d328882af5a0ad1e42d4f35aa0c37ddcd662c`.
- PR #4 merged as `a38e7318db1c338f9f44819fc218832d7bbd2a71`.
- PR #5 merged as `a7c9b9dae935c96bbe29c3cc253cc14dbc38627c`.
- PR #6 merged as `0d2bb689aff6e5af1078c219f4dacbec131554fe`.
- PR #7 merged as `0c4abd5b9a0856d22f0ec18c01c92c1ee7edc6d3`.
- PR #8 merged as `a256958be12a16e234c2fb1afacf4f79799df20a`.
- PR #9 merged as `2de9eccf6916493e20e33bc72940bd5df0e30ed4`.
- PR #4 final Windows run [47508047432](https://github.com/armanpreet-singh/meowCord/actions/runs/47508047432) passed Format, Check, Test, Clippy and Release link.
- PR #5 final Windows run [47510454573](https://github.com/armanpreet-singh/meowCord/actions/runs/47510454573) passed Format, Check, Test, Clippy and Release link.
- PR #6 final Windows run [47511986906](https://github.com/armanpreet-singh/meowCord/actions/runs/47511986906) passed Format, Check, Test, Clippy and Release link.
- PR #7 final Windows run [47513379696](https://github.com/armanpreet-singh/meowCord/actions/runs/47513379696) passed Format, Check, Test, Clippy and Release link.
- PR #8 final Windows run [47515921347](https://github.com/armanpreet-singh/meowCord/actions/runs/47515921347) passed Format, Check, Test, Clippy and Release link.
- PR #9 final Windows run [47520171582](https://github.com/armanpreet-singh/meowCord/actions/runs/47520171582) passed Format, Check, Test, the executable smoke build, all 12 process-level preflight cases, Clippy and Release link.
- Active development branch: `feature/slint-task-lifecycle-guards`.
- PRs #7, #8 and #9 are merged; P0.2.1 is the current active development chunk.
- The original `README.md` and `GPT_new-session.txt` remain preserved.
- The repository still contains isolated PoCs, not a complete production desktop application, production Cargo workspace or backend.

## 2. Required project records

Update these three files together for each development chunk:

| File | Responsibility |
|---|---|
| `docs/DEVELOPMENT_HANDOFF.md` | Exact development checkpoint, blockers and next action |
| `ROADMAP.md` | Planned work, sequencing, acceptance gates and task status |
| `CHANGELOG.md` | Historical record of actual changes |

The handoff is the verified current state, the roadmap describes remaining work, and the changelog records what changed. Keep the three records consistent. Do not commit directly to `main` by default.

## 3. Completed technical-validation work

### P0.1, repository and technology review

- Original baseline commit: `bdd3cf4aafd7a933d5177bb1c26a2af47abe9`.
- Technology and licensing review: `docs/architecture/TECHNOLOGY_EVALUATION.md`.
- Slint licensing route remains unresolved. No root `LICENSE` or project-wide license has been asserted.

### P0.2, Slint + Tokio Windows PoC

- Source: `poc/slint-tokio-windows/`
- Workflow: `.github/workflows/slint-tokio-poc.yml`
- Demonstrates a Slint Start/Cancel window, one-worker Tokio runtime, cancellable async task, UI-thread result dispatch and graceful runtime shutdown.
- Slint and slint-build pinned to published 1.19.1.
- Merged PR #1 Windows run [47503047456](https://github.com/armanpreet-singh/meowCord/actions/runs/47503047456) passed Format, Check, Test, Clippy and Release build.
- Still unverified on a physical Windows desktop: launch/rendering, responsiveness, Start/Cancel/restart and shutdown behavior.

### P0.3, LiveKit Windows audio PoC

- Source: `poc/livekit-windows/`
- Workflow: `.github/workflows/livekit-windows-poc.yml`
- LiveKit Rust SDK pinned to 0.12.2.
- `--list-devices` enumerates recording/playout devices.
- `--join` reads `LIVEKIT_URL` and short-lived `LIVEKIT_TOKEN` from the environment.
- Optional input/output device selection is supported by ID.
- Initializes `PlatformAudio`, configures AEC/NS/AGC, publishes a microphone track, enables remote auto-subscription, reports room/track events and closes on Ctrl+C or console quit.
- PlatformAudio supplies the native WebRTC device path for mic capture and subscribed remote speaker playout.
- Windows MSVC linker flags are in the root `.cargo/config.toml`.
- Merged PR #1 LiveKit run [47503047453](https://github.com/armanpreet-singh/meowCord/actions/runs/47503047453) passed Format, Check, Test, Clippy and Release link.

### P0.3.1, remote audio and room lifecycle observability

- Merged PR #2: https://github.com/armanpreet-singh/meowCord/pull/2
- Merge commit: `73e030cd0541f0622d1c03307a81a37f85afd167`.
- Windows run [47505203409](https://github.com/armanpreet-singh/meowCord/actions/runs/47505203409) passed all gates.
- Explicitly enables auto-subscription and reports participant, track and room connection lifecycle events.
- Avoids logging raw room event payloads, including refreshed tokens.

### P0.3.2, Windows voice processing

- Merged PR #3: https://github.com/armanpreet-singh/meowCord/pull/3
- Merge commit: `e51d328882af5a0ad1e42d4f35aa0c37ddcd662c`.
- Windows run [47506461183](https://github.com/armanpreet-singh/meowCord/actions/runs/47506461183) passed all gates.
- Explicit AEC, NS and AGC configuration is applied before connecting.
- Windows desktop uses the SDK-documented WebRTC software APM path.
- Acoustic quality remains a manual test, not a CI claim.

### P0.3.3, interactive microphone mute controls

- Merged PR #4: https://github.com/armanpreet-singh/meowCord/pull/4
- Merge commit: `a38e7318db1c338f9f44819fc218832d7bbd2a71`.
- Windows run [47508047432](https://github.com/armanpreet-singh/meowCord/actions/runs/47508047432) passed Format, Check, Test, Clippy and Release link.
- Adds `mute`, `unmute`, `toggle`, `status`, `help` and `quit`.
- Reads console input on a dedicated standard thread and forwards it through a Tokio channel.

### P0.3.4, local remote-speaker mute controls

- Merged PR #5: https://github.com/armanpreet-singh/meowCord/pull/5
- Merge commit: `a7c9b9dae935c96bbe29c3cc253cc14dbc38627c`.
- Final PR-head Windows run [47510454573](https://github.com/armanpreet-singh/meowCord/actions/runs/47510454573) passed Format, Check, Test, Clippy and Release link.
- Adds `speaker-mute`, `speaker-unmute` and `speaker-toggle`.
- Tracks subscribed remote audio tracks and preserves the remote publisher's mute state when local speaker output is restored.
- Includes parser and mute-policy unit tests.
- The LiveKit Windows workflow has a 30-minute timeout and runs when any of the three project records changes.

## 4. Completed task: P0.3.5 terminal LiveKit disconnect cleanup

**Pull request:** [#6, terminal LiveKit disconnect cleanup](https://github.com/armanpreet-singh/meowCord/pull/6), merged as `0d2bb689aff6e5af1078c219f4dacbec131554fe`.

**Final validation:** Windows run [47511986906](https://github.com/armanpreet-singh/meowCord/actions/runs/47511986906) on PR head `e1415c60f930408b8e31648912156435766efde7` passed Format, Check, Test, Clippy and Release link.

The merged implementation:
- Detects `RoomEvent::Disconnected` as terminal and clears retained remote audio track handles.
- Avoids issuing a second `Room::close()` after the room has already entered Disconnected.
- Waits for SDK event-stream closure after an SDK-owned remote disconnect before dropping microphone and PlatformAudio handles.
- Retains explicit room close for connected/reconnecting user exits.
- Includes a connection-state unit test and manual acceptance guidance.

Physical remote-disconnect and actual audio-handle release testing remain outstanding. CI success does not establish device-level behavior.

## 5. Completed task: P0.3.6 cleanup after microphone publication failure

**Pull request:** [#7, microphone publication failure cleanup](https://github.com/armanpreet-singh/meowCord/pull/7), merged as `0c4abd5b9a0856d22f0ec18c01c92c1ee7edc6d3`.

Implementation:
- `f1a11ab2399964ea26c0039cef35f8eab8033482`: centralizes normal room shutdown and SDK-owned disconnect waiting in `finish_room_shutdown`; handles microphone publication failure after a successful room connection by attempting cleanup before dropping microphone and PlatformAudio handles.
- `a90e57d25545011d71eb5a21c27ffa8f1093d3c7`: documents startup failure behavior and adds a manual acceptance case using a room token without microphone publish permission.
- `9433c4a4a1ebe248fd697153c10979a329955882`: marks P0.3.5 complete with its final merge and CI evidence and adds P0.3.6 to the roadmap.
- `526ba09ffe4f545faced50a9dd9f2921fbe62e5c`: records P0.3.6 in the changelog and PR #6's verified result.

Behavior:
- Captures the result of `publish_track` instead of returning early with `?`.
- If publishing fails after the room is connected, attempts the same state-aware shutdown behavior used by the normal exit path.
- If SDK teardown is already running, waits for the event receiver to close before releasing audio handles.
- Logs any cleanup error separately and returns the original microphone publication error.
- The normal Ctrl+C, `quit`, and terminal disconnect paths use the shared shutdown helper.

**Final validation:** Windows run [47513379696](https://github.com/armanpreet-singh/meowCord/actions/runs/47513379696) on PR head `84402b40fc693255853b2c36300b8a50f1486210` passed Format, Check, Test, Clippy and Release link.

Manual failure-injection testing with a room token that denies microphone publishing remains outstanding.

## 6. Completed task: P0.3.7 LiveKit environment preflight validation

**Branch:** `feature/livekit-env-preflight-validation`

Implementation:
- `9554987e73b94a776cff5f8fc56700c90735f0cb`: adds `ensure_non_empty_env_value` and calls it for `LIVEKIT_URL` and `LIVEKIT_TOKEN` before creating `PlatformAudio`. Whitespace-only and empty values return an `InvalidInput` error that names the variable but never prints its value. Non-empty values are returned unchanged.
- Adds tests for empty and whitespace-only rejection, and exact pass-through of non-empty URL/token values.
- `222da454f22a2f58d9c4d3d2b0d1fe0aab1f0d6a`: fixes the CI-discovered test fixture by using actual whitespace escapes; tests empty strings, spaces, tabs and newlines for both variables.
- `4876ac7eade6a344b7ef4191ae1d80888864076a`: fixes the follow-up redaction assertion. Searching for a raw whitespace value was invalid because the fixed error message itself contains spaces; the test now compares the complete expected error string.
- `d29fb8fdbbb5a517f2817639f58e5f7b1e8ea2a3`: documents the preflight behavior and credential handling.
- `bbc35464afc05f06f94c8107769f79c7b332a587`: marks P0.3.6 complete and adds P0.3.7 to the roadmap.
- `2d8ceea4bf1d3aaf6efee32e6ed279baa8aa4e5c`: records PR #7's merge/CI result and P0.3.7 in the changelog.

The validation happens before audio-device initialization, so configuration mistakes fail without opening WASAPI resources. The token is never included in validation errors or logs.

**Pull request:** [#8, LiveKit environment preflight validation](https://github.com/armanpreet-singh/meowCord/pull/8), merged into `main` as `a256958be12a16e234c2fb1afacf4f79799df20a`.

**Validation:** The first Windows run on head `a4c4e56` failed because the whitespace fixture contained literal backslash-`t`/backslash-`n` text. Commit `222da454f22a2f58d9c4d3d2b0d1fe0aab1f0d6a` corrected that fixture. The next run on head `04835d9` passed Format and Check but failed Test because a redaction assertion searched for a raw whitespace value that also appears in the fixed error message. Commit `4876ac7eade6a344b7ef4191ae1d80888864076a` now compares the complete expected error string. Final PR-head Windows run [47515921347](https://github.com/armanpreet-singh/meowCord/actions/runs/47515921347) passed Format, Check, Test, Clippy and Release link. The executable-level smoke runner is being added in P0.3.8. Physical Windows device acceptance remains outstanding.

## 7. Completed task: P0.3.8 Windows CLI smoke coverage for LiveKit environment preflight

**Branch:** `feature/livekit-env-preflight-smoke-test`  
**Pull request:** [#9, LiveKit environment preflight CLI smoke test](https://github.com/armanpreet-singh/meowCord/pull/9), merged into `main` as `2de9eccf6916493e20e33bc72940bd5df0e30ed4`.

Implementation:
- Adds `poc/livekit-windows/scripts/test-env-preflight.ps1` to launch the built LiveKit executable with `--join`.
- Runs 12 real-process cases: missing, empty, space-only, tab-only, newline-only and mixed-whitespace values for each of `LIVEKIT_URL` and `LIVEKIT_TOKEN`.
- Supplies dummy marker values only, checks the expected variable-specific error and non-zero exit, and verifies marker values are not printed.
- Restores the original process-scoped environment variables in a `finally` block.
- Adds a Windows CI build-and-smoke step and documents local execution in `poc/livekit-windows/README.md`.
- The script does not connect to a LiveKit server and does not replace physical audio testing.

**Validation:** The first Windows run [47517574805](https://github.com/armanpreet-singh/meowCord/actions/runs/47517574805) on head `5497326` passed Format, Check, Test and the debug executable build, then failed at the smoke step because the workflow assumed a fixed executable path that was not present. Commit `cc059ec` now obtains the Cargo target directory and binary target name from `cargo metadata`, and checks both hyphenated and underscore-normalized executable names. The next Windows run again passed Format, Check, Test and executable build, but the smoke runner did not capture the Rust error text through PowerShell native-command redirection. Commit `47190bd` replaces that capture with `Start-Process` and separate stdout/stderr files; failure diagnostics redact both dummy markers. Run [47519260167](https://github.com/armanpreet-singh/meowCord/actions/runs/47519260167) then passed Format, Check, Test and executable build but failed the first smoke case. The process variable was set to `$null` through .NET; the child process received it as an empty value, so the test saw the empty-value error rather than the missing-variable error. Commit `5c8039b` uses `Remove-Item Env:<name>` to actually remove the variable from the process environment. Final PR-head Windows run [47520171582](https://github.com/armanpreet-singh/meowCord/actions/runs/47520171582) passed Format, Check, Test, executable build, the complete 12-case process smoke test, Clippy and Release link. PR #9 was merged as `2de9eccf6916493e20e33bc72940bd5df0e30ed4`.

## 8. Current task: P0.2.1 Slint + Tokio task lifecycle guards

**Branch:** `feature/slint-task-lifecycle-guards`  
**Pull request:** PR #10, targeting `main`.

Implementation:
- Adds an atomic task lifecycle tracker that gives every started task a unique generation ID.
- Only the currently active generation may publish a completion result to the Slint event loop.
- Starting a replacement task invalidates any previously queued completion event before aborting the prior Tokio task.
- Cancelling invalidates the active generation and accurately reports when no task remains active, including after completion.
- Closing the window invalidates queued results before aborting remaining work and shutting down Tokio.
- Adds unit coverage for cancellation, restart/replacement, duplicate completion, idle cancellation and starting again after cancellation.

The change prevents a delayed completion callback from an older task from overwriting the status of a newer task. It does not replace manual GUI responsiveness and window-shutdown acceptance.

**Validation:** On head `b7c798bed7e4d166167bb53a0ca5495faba0819b`, Slint Windows run [47521573453](https://github.com/armanpreet-singh/meowCord/actions/runs/47521573453) passed Format, Check and all 6 tests, then failed Clippy with `clippy::collapsible_if` at the nested completion/weak-handle check. Commit `8007e4b3f62b8e64deefa910c431e6a8684581cd` collapses the condition into a let-chain without changing behavior. The LiveKit workflow on that same head passed Format and Check, then proceeded into Test. Re-run both Windows workflows on the updated final PR head; P0.2.1 remains in progress until Format, Check, Test, Clippy and Release build all pass. This is still software-level validation only.

## 9. Current acceptance status

| Gate | Status |
|---|---|
| P0.2 Windows Format/Check/Test/Clippy/Release | Pass |
| P0.2.1 Slint task lifecycle stale-completion guard | Implemented on PR #10; Windows CI pending |
| P0.3 Windows Format/Check/Test/Clippy/Release link | Pass |
| P0.3.1 Windows CI | Pass |
| P0.3.2 Windows CI | Pass |
| P0.3.3 Windows CI | Pass |
| P0.3.4 Windows CI | Pass |
| P0.3.5 terminal disconnect cleanup | Pass, PR #6 merged; final Windows CI run 47511986906 passed all five gates |
| P0.3.6 post-connect microphone publication failure cleanup | Pass, PR #7 merged; final Windows CI run 47513379696 passed all five gates |
| Slint GUI launch/render/responsiveness/manual controls | Not run |
| Physical recording/playout device enumeration | Not run |
| Physical mic capture and audible remote speaker output | Not run |
| Two-client bidirectional audio | Not run |
| Two-client microphone mute propagation | Not run |
| Local speaker mute and remote publisher mute preservation | Not run |
| AEC acoustic echo test | Not run |
| NS/AGC repeatable input test | Not run |
| Server/remote disconnect and physical audio-handle release | Not run |
| P0.3.7 required LiveKit environment preflight | Merged in PR #8; final Windows CI run 47515921347 passed all five gates; physical device acceptance outstanding |
| P0.3.8 LiveKit environment preflight process smoke test | Complete, PR #9 merged; final Windows run 47520171582 passed all checks including the 12-case smoke test |
| Device removal/reconnect testing | Not run |
| Performance measurement | Not run |
| Full transitive dependency/native-component license audit | Not run |

Windows CI proves source formatting, compilation, tests, lint and release linking on a Windows runner. It does not prove device operation, acoustic quality, audible output or physical resource cleanup.

## 10. Remaining blockers

1. Complete P0.2.1 Windows Format, Check, Test, Clippy and Release build on the final PR #10 head after commit `8007e4b`; address only newly reported failures.
2. Merge PR #10 only after all checks pass and record its merge commit.
3. Run the local P0.3.8 process smoke script on the target Windows development machine.
4. Run the manual P0.3.6 publish-denied-token test.
5. Arrange physical Windows testing of the Slint UI and LiveKit audio path.
6. Verify device enumeration, two-client audio, microphone mute, local speaker mute and publisher mute preservation.
7. Verify terminal disconnect, reconnect, device removal and actual audio-handle release on Windows.
8. Choose and record a Slint licensing route before binary distribution.
9. Run a complete transitive dependency and bundled native-component license audit against a real lockfile before release.
10. Keep P0.4 and production Phase 1 blocked until all Phase 0 exit criteria in `ROADMAP.md` are met.

## 11. Exact next actions

1. Complete P0.2.1 Windows validation on the final PR #10 head and fix any failures.
2. Keep `DEVELOPMENT_HANDOFF.md`, `ROADMAP.md` and `CHANGELOG.md` synchronized.
3. Merge PR #10 only after all required checks pass, then record the merge commit.
4. Perform the physical Windows GUI/audio acceptance tests, including publish-rejected token, device enumeration and two-client audio.
5. Begin P0.4 only after the Phase 0 acceptance criteria are met.

## 12. GitHub workflow

For every chunk:
1. Inspect `main`, all three project records, open PRs and recent CI.
2. Create a feature branch from the current `main`.
3. Make one coherent change and inspect its diff.
4. Run applicable checks.
5. Update `DEVELOPMENT_HANDOFF.md`, `ROADMAP.md` and `CHANGELOG.md` together.
6. Open/update a PR targeting `main`.
7. Verify CI on the exact PR head.
8. Merge only after all required checks pass and confirm the merge.
9. Record the resulting merge commit and next task.

Never report a build, test or merge as successful without verifying GitHub. Never commit credentials, tokens or secrets.

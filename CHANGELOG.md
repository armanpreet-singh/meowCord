# Changelog

All notable repository changes are recorded here. This file tracks changes that have actually landed on a development branch; it does not imply that a proof-of-concept is production-ready or released.

The format is based on Keep a Changelog. No versioned release has been published yet.

## [Unreleased]

### Added
- Added a reviewed Windows direct-import baseline at `docs/windows-native-import-baseline.csv`. Slint and LiveKit CI now compare direct DLL names and resolution classes against it, reject missing or unexpected imports, reject non-System32/non-API-set direct imports, and reject sibling DLLs next to the release executables. Baseline changes require deliberate review; this is not a full runtime dependency or OS compatibility guarantee.
- Added Windows direct-DLL import resolution metadata to the native-binary inventory. Each import is classified as application-local, Windows System32, Windows directory, PATH-resolved, API-set contract or unresolved, with file metadata and hashes where a physical file exists. Windows CI rejects unresolved direct imports in its runner environment; this does not establish full runtime dependency closure or supported-OS compatibility.
- Added a Windows native-binary import inventory script. The Slint and LiveKit release workflows use Visual Studio `dumpbin /DEPENDENTS` to record direct DLL imports, executable size and SHA-256, and sibling DLL files, then upload per-PoC evidence artifacts. This records direct PE imports only and does not resolve all runtime dependencies or legal obligations.
- Added native build/link metadata evidence to the dependency inventory: `native-build-footprint.csv` records resolved packages with Cargo `links`, `custom-build` targets or native library crate types, together with resolved features and target metadata. Windows CI validates the output. This is a review aid, not a complete manifest of binaries actually shipped.
- Extended the dependency-license inventory to copy candidate package license/notice files from resolved Cargo source trees, record package IDs, source-relative paths, byte sizes and SHA-256 hashes in `dependency-license-evidence-files.csv`, and verify copied files against those hashes in Windows CI. The evidence is for human review only and is not a legal or compatibility verdict.
- Committed reproducible Cargo lockfiles for both Windows PoCs at `poc/slint-tokio-windows/Cargo.lock` and `poc/livekit-windows/Cargo.lock`. Windows CI workflows, local PoC build instructions and the Phase 0 acceptance collector now use `--locked`; dependency-license CI also reruns when either lockfile changes.
- Added dependency license inventory tooling for both Windows PoCs: `scripts/windows/Export-DependencyLicenseInventory.ps1`, `docs/DEPENDENCY_LICENSE_AUDIT.md` and `.github/workflows/dependency-license-inventory.yml`. It records resolved package versions and Cargo license metadata, checks declared license-file presence, and exports Markdown/CSV plus exact Cargo.lock snapshots without retaining newly generated lockfiles in the working tree.
- Added a local Windows Phase 0 acceptance collector at `scripts/windows/Invoke-Phase0Acceptance.ps1` and its procedure at `docs/WINDOWS_PHASE0_ACCEPTANCE.md`. It captures build logs and host results, launches the Slint GUI for manual checks, enumerates LiveKit devices and prompts for physical audio acceptance without reading or recording LiveKit credentials.
- Added local remote-speaker mute controls to the LiveKit Windows PoC: `speaker-mute`, `speaker-unmute` and `speaker-toggle`. The implementation tracks subscribed remote audio tracks and preserves the publisher's own mute state.
- Added terminal room-disconnect handling: exits the LiveKit session loop on `RoomEvent::Disconnected`, clears retained remote audio tracks, and waits for SDK event-stream closure before dropping local audio handles.
- Added failure-path cleanup when microphone publication is rejected after joining a room: close the connected room or wait for SDK-owned teardown before dropping microphone and PlatformAudio handles; preserve the publication error and log cleanup errors separately.
- Added preflight validation for `LIVEKIT_URL` and `LIVEKIT_TOKEN`: empty and whitespace-only values are rejected before `PlatformAudio` initialization, while non-empty values are passed through unchanged without being logged. Added regression coverage for empty strings, spaces, tabs and newlines in both required variables, plus error-value redaction and exact pass-through of non-empty values.
- Added a Windows PowerShell process-level smoke test for the LiveKit `--join` environment preflight. It exercises missing, empty, space-only, tab-only, newline-only and mixed-whitespace values for both required variables, checks exit/error/redaction behavior, and restores the caller's process environment.
- Added generation-based lifecycle guards to the Slint + Tokio PoC so cancelled or superseded tasks cannot publish stale completion updates; cancellation after completion now reports that no task is running. Added regression tests for cancellation, restart, duplicate completion and idle cancellation.
- Fixed the smoke-test harness to remove absent variables through PowerShell's process environment provider, preventing a missing-variable case from being misrepresented as an empty-variable case in child processes.
- Added a unit test for whether client-side close is required for each LiveKit connection state.
- Added a local playback policy test covering all combinations of local speaker mute and remote publisher mute.
- Bounded the LiveKit Windows MSVC validation job to 30 minutes and configured pull requests to rerun it when the handoff, roadmap or changelog changes.
- Added tests for the local speaker/remote publisher mute-state policy.
- Added interactive microphone mute/unmute controls to the LiveKit Windows PoC: `mute`, `unmute`, `toggle`, `status`, `help` and `quit`, with console input isolated on a dedicated thread and dispatched through a Tokio channel.
- Added parser unit coverage for the console control commands.
- Added explicit Windows desktop voice-processing configuration for echo cancellation (AEC), noise suppression (NS) and automatic gain control (AGC), plus hardware-capability diagnostics for both device-list and room-join commands.
- Added explicit LiveKit room auto-subscription and typed diagnostics for remote audio track subscription/unsubscription, participant lifecycle and reconnect state changes.
- Added log-safety behavior that omits sensitive or user-provided RoomEvent payloads, including refreshed room tokens.
- Documented that the pinned LiveKit v0.12.2 `PlatformAudio` ADM path handles subscribed remote audio speaker playout; no custom frame-pump is added.
- Added the Phase 0 technology evaluation at `docs/architecture/TECHNOLOGY_EVALUATION.md`, including the proposed Rust/Slint/Tokio/LiveKit stack, platform constraints, licensing considerations and validation gates.
- Added `docs/DEVELOPMENT_HANDOFF.md` to preserve the exact development checkpoint, known blockers, branch and CI state, and next engineering action.
- Added an isolated Slint + Tokio Windows proof-of-concept under `poc/slint-tokio-windows/`. It demonstrates a native window, asynchronous work, cancellation, UI event-loop result dispatch and graceful runtime shutdown.
- Added the Slint + Tokio Windows GitHub Actions workflow at `.github/workflows/slint-tokio-poc.yml`.
- Added an isolated LiveKit Windows audio proof-of-concept under `poc/livekit-windows/`, including device enumeration, optional device selection, microphone-track publishing, room event monitoring and Ctrl+C shutdown.
- Added the root `.cargo/config.toml` Windows MSVC linker flags required by the pinned LiveKit SDK release.
- Added the LiveKit Windows GitHub Actions workflow at `.github/workflows/livekit-windows-poc.yml`.
- Added this project roadmap and changelog so implementation state, planned work and historical changes have separate sources of truth.

### Changed

- Pinned the Slint proof-of-concept to the published Slint and slint-build 1.19.1 crates after the earlier 1.20.0 dependency could not be resolved from the registry used by CI.
- Pinned the LiveKit Rust client proof-of-concept to the published 0.12.2 release.
- Updated the LiveKit PoC's missing-environment-variable error path to return typed errors rather than string errors.

### Validation
- P0.12 Windows direct-import baseline enforcement is implemented on `feature/windows-native-import-policy`. Exact-head Slint, LiveKit and dependency-inventory CI results are pending.

- P0.11 Windows DLL import resolution is implemented on `feature/windows-import-resolution`. Exact-head Slint, LiveKit and dependency-inventory Windows CI results are pending.

- P0.10 Windows executable import inventory is implemented on the `feature/windows-native-import-inventory` branch. PR #17 exact-head Windows CI validation is pending; no binary-import result is treated as accepted until both workflows pass.

- PR #13 merged as `2e11654c6a66bbb5deb5a3710f19a4a5bfe50d7b`. Final PR-head dependency inventory run [47528342768](https://github.com/armanpreet-singh/meowCord/actions/runs/47528342768) and LiveKit Windows run [47528342686](https://github.com/armanpreet-singh/meowCord/actions/runs/47528342686) passed. The inventory covered 839 package entries, with declared Cargo license metadata for all 837 third-party entries; the two undeclared entries were the repository-owned PoC root packages.
- PR [#13](https://github.com/armanpreet-singh/meowCord/pull/13) inventory workflow [47528058217](https://github.com/armanpreet-singh/meowCord/actions/runs/47528058217) passed PowerShell syntax validation and generated the Markdown/CSV inventory plus both Cargo.lock snapshots. It reported 527 Slint and 312 LiveKit package entries; the only missing license declarations are the two repo-owned PoC roots, while all 837 third-party entries declare Cargo license metadata. SPDX expression validation, source license inspection, native component review and the Slint license decision remain open.
- PR [#12](https://github.com/armanpreet-singh/meowCord/pull/12) merged as `b2581e64668f1250ddd95285b20553e66d15337b`. Final-head Slint Windows run [47526017561](https://github.com/armanpreet-singh/meowCord/actions/runs/47526017561) passed PowerShell syntax validation, Format, Check, Test, Clippy and Release build. Final-head LiveKit Windows run [47526017559](https://github.com/armanpreet-singh/meowCord/actions/runs/47526017559) passed PowerShell syntax validation, Format, Check, Test, executable build, all 12 process smoke cases, Clippy and Release link. P0.5 tooling is CI-validated; physical GUI/audio acceptance remains outstanding.
- PR [#11](https://github.com/armanpreet-singh/meowCord/pull/11) merged as `da2e8381a2b729e71b2fc7ddb1fd737963b2de0d`. Its Windows LiveKit run [47524211583](https://github.com/armanpreet-singh/meowCord/actions/runs/47524211583) passed Format, Check, Test, executable build, all 12 environment smoke cases, Clippy and Release link. PR #11 updated the PR #10 merge record and Phase 0 acceptance gate.

- PR [#10](https://github.com/armanpreet-singh/meowCord/pull/10) merged as `749606e6b41dfae9adbee4b14fe3093d081ccf21`. The final PR-head Slint Windows run [47522851548](https://github.com/armanpreet-singh/meowCord/actions/runs/47522851548) passed Format, Check, all 6 tests, Clippy and Release build. The final PR-head LiveKit Windows run [47522851528](https://github.com/armanpreet-singh/meowCord/actions/runs/47522851528) passed Format, Check, Test, executable build, all 12 environment smoke cases, Clippy and Release link. The earlier Clippy finding was corrected by commit `8007e4b3f62b8e64deefa910c431e6a8684581cd`. P0.2.1 software/CI acceptance is complete; manual Windows GUI/audio acceptance remains outstanding.

- Slint + Tokio Windows CI run [47501246155](https://github.com/armanpreet-singh/meowCord/actions/runs/47501246155) passed formatting, compile check, tests, Clippy and release build.
- LiveKit Windows push run [47502010433](https://github.com/armanpreet-singh/meowCord/actions/runs/47502010433) passed formatting, compile check, tests and Clippy; the release-link step was still running at the last recorded check.
- Final PR #1 validation runs [47503047453](https://github.com/armanpreet-singh/meowCord/actions/runs/47503047453) (LiveKit) and [47503047456](https://github.com/armanpreet-singh/meowCord/actions/runs/47503047456) (Slint + Tokio) both passed all workflow steps, including release link/build.
- PR [#2](https://github.com/armanpreet-singh/meowCord/pull/2) merged as `73e030cd0541f0622d1c03307a81a37f85afd167`. Final Windows run [47505203409](https://github.com/armanpreet-singh/meowCord/actions/runs/47505203409) passed Format, Check, Test, Clippy and Release link.
- PR [#3](https://github.com/armanpreet-singh/meowCord/pull/3) merged as `e51d328882af5a0ad1e42d4f35aa0c37ddcd662c`. Final Windows run [47506461183](https://github.com/armanpreet-singh/meowCord/actions/runs/47506461183) passed Format, Check, Test, Clippy and Release link.
- PR [#4](https://github.com/armanpreet-singh/meowCord/pull/4) merged as `a38e7318db1c338f9f44819fc218832d7bbd2a71`. Final-head Windows run [47508047432](https://github.com/armanpreet-singh/meowCord/actions/runs/47508047432) passed Format, Check, Test, Clippy and Release link.
- PR [#5](https://github.com/armanpreet-singh/meowCord/pull/5) merged as `a7c9b9dae935c96bbe29c3cc253cc14dbc38627c`. Final PR-head Windows run [47510454573](https://github.com/armanpreet-singh/meowCord/actions/runs/47510454573) passed Format, Check, Test, Clippy and Release link. Earlier runs caught a rustfmt mismatch and an omitted test-module helper import; both were corrected before the passing run.
- PR [#6](https://github.com/armanpreet-singh/meowCord/pull/6) merged as `0d2bb689aff6e5af1078c219f4dacbec131554fe`. Final PR-head Windows run [47511986906](https://github.com/armanpreet-singh/meowCord/actions/runs/47511986906) passed Format, Check, Test, Clippy and Release link.
- PR [#7](https://github.com/armanpreet-singh/meowCord/pull/7) merged as `0c4abd5b9a0856d22f0ec18c01c92c1ee7edc6d3`. Final PR-head Windows run [47513379696](https://github.com/armanpreet-singh/meowCord/actions/runs/47513379696) passed Format, Check, Test, Clippy and Release link.
- PR [#8](https://github.com/armanpreet-singh/meowCord/pull/8) merged as `a256958be12a16e234c2fb1afacf4f79799df20a`. Final Windows run [47515921347](https://github.com/armanpreet-singh/meowCord/actions/runs/47515921347) passed Format, Check, Test, Clippy and Release link on the final PR head. PR [#9](https://github.com/armanpreet-singh/meowCord/pull/9) added P0.3.8 process-level CLI smoke coverage. Its early Windows attempts exposed executable-path resolution, PowerShell output capture and missing-versus-empty environment handling defects; commits `cc059ec`, `47190bd` and `5c8039b` corrected those cases. Final PR-head Windows run [47520171582](https://github.com/armanpreet-singh/meowCord/actions/runs/47520171582) passed Format, Check, Test, executable build, all 12 process-level smoke cases, Clippy and Release link. PR #9 was merged as `2de9eccf6916493e20e33bc72940bd5df0e30ed4`.
- Manual Windows GUI interaction, physical audio-device testing, two-client communication, performance measurement and full dependency-license audit remain outstanding.

### Notes
- PR [#15](https://github.com/armanpreet-singh/meowCord/pull/15) merged as `93f3064d256035097e4f02f1675e1979f5a67277`; its final-head dependency inventory [47532241505](https://github.com/armanpreet-singh/meowCord/actions/runs/47532241505) and LiveKit Windows run [47532241436](https://github.com/armanpreet-singh/meowCord/actions/runs/47532241436) passed. The inventory artifact captured 1,336 candidate license/notice files across both PoCs.
- PR [#14](https://github.com/armanpreet-singh/meowCord/pull/14) merged as `53ba705673d3a45d9984edf9594a3f8d7612bf45`; its final-head Slint, LiveKit and dependency inventory Windows workflows passed. Reproducible lockfiles and `--locked` enforcement are complete.

- These changes add validation tools and project documentation, not a complete end-user voice chat application.
- The original `README.md` and `GPT_new-session.txt` are preserved.
- No API keys, API secrets or LiveKit tokens are committed.
- Slint distribution licensing remains a decision to resolve before publishing binaries.

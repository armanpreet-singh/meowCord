# LiveKit Windows Audio Proof of Concept

This is an isolated Phase 0 validation program, not production meowCord code. It tests the official LiveKit Rust client and platform audio API on Windows.

## Pinned SDK

- `livekit = 0.12.2`
- Rust edition 2021
- Tokio multi-thread runtime

The SDK version is pinned to the published release whose manifest and Windows target configuration were reviewed for this proof of concept.

## Windows requirements

- Windows 10 or Windows 11, x86-64
- Rust 1.95 or newer
- Visual Studio 2022 Build Tools with the Desktop development with C++ workload
- Windows SDK and MSVC linker

The repository-root `.cargo/config.toml` contains the Windows MSVC linker flag used by the official LiveKit Rust SDK repository at the pinned release:
`-C target-feature=+crt-static`.

## Build and validate

From the repository root in PowerShell:

```powershell
cd poc/livekit-windows
cargo fmt --check
cargo check --locked --target x86_64-pc-windows-msvc
cargo test --locked --target x86_64-pc-windows-msvc
cargo build --locked --release --target x86_64-pc-windows-msvc
```

## Capture a reproducible P0.3.9 environment snapshot

Before the later two-client acceptance run, capture the source and toolchain identity on each physical Windows client. Both clients must use the same full commit SHA from the same `main` revision.

On client A, from the repository root:

```powershell
git fetch origin main
$mainCommit = (git rev-parse origin/main).Trim()
git checkout --detach $mainCommit
pwsh -NoProfile -File scripts/windows/Export-Phase0AcceptanceEnvironment.ps1 -ExpectedCommit $mainCommit -ClientLabel A
```

On client B, fetch the remote references, check out the exact same SHA recorded by client A, and run:

```powershell
git fetch origin main
$mainCommit = "<paste the exact 40-character SHA recorded by client A>"
git checkout --detach $mainCommit
pwsh -NoProfile -File scripts/windows/Export-Phase0AcceptanceEnvironment.ps1 -ExpectedCommit $mainCommit -ClientLabel B
```

The exporter requires a clean working tree, Windows 10/11, Rust and Cargo 1.95 or newer, and the `x86_64-pc-windows-msvc` target. It records the full source SHA, Windows caption/version/build/architecture, PowerShell, Rust/Cargo and rustup versions, installed targets, Visual Studio C++ tools version when discoverable, and SHA-256 hashes of the LiveKit manifest, lockfile and Cargo configuration. It emits JSON and Markdown snapshots outside the repository.

The exporter does not build the PoC, enumerate audio devices, connect to LiveKit, read credentials, or perform any physical acceptance check. The CI-generated environment artifact validates the capture tool on a Windows runner; it is not a substitute for the separate client A and B snapshots.

After both physical clients have exported their JSON files, compare them before starting a room test:

```powershell
pwsh -NoProfile -File scripts/windows/Compare-Phase0AcceptanceEnvironments.ps1 -ClientAPath "<client A JSON path>" -ClientBPath "<client B JSON path>"
```

The comparator writes JSON and Markdown reports outside the checkout. `READY` means the source commit, clean checkouts, build-input hashes, MSVC target and recorded Rust/Cargo/rustup plus detected Visual Studio toolchains align. Different supported Windows builds are recorded as informational differences. `REVIEW_REQUIRED` means toolchain information differs or is unavailable. `REJECTED` means a required source, clean-checkout, OS, target or build-input invariant failed. `READY` validates only the captured build environments; it is not a physical voice-acceptance result.

## List audio devices

```powershell
cargo run --locked --release -- --list-devices
```

The command initializes LiveKit's `PlatformAudio` module and enumerates recording and playout devices. It must be run on a Windows machine with audio devices available. GitHub-hosted CI cannot validate access to a real microphone or speaker.

## Join a room, publish the microphone, and receive remote audio

Obtain a short-lived, room-scoped token from a trusted backend. Never put a LiveKit API secret in this desktop program.

Before initializing `PlatformAudio`, the `--join` command checks that `LIVEKIT_URL` and `LIVEKIT_TOKEN` are both present and not empty or whitespace-only. Invalid values fail early with the variable name, without printing the supplied value. Non-empty values are passed to the SDK unchanged.

### Process-level environment preflight smoke test

The Windows smoke script launches the compiled executable with missing, empty, space-only, tab-only, newline-only and mixed-whitespace values for both required variables. It verifies the expected non-zero exit and error message, confirms test marker values are not printed, and restores the parent PowerShell process's original environment after the run. It uses dummy values only and does not connect to a LiveKit server.

Run it from the repository root in PowerShell after building the debug executable:

```powershell
cargo build --locked --manifest-path poc/livekit-windows/Cargo.toml --target x86_64-pc-windows-msvc
pwsh -NoProfile -File poc/livekit-windows/scripts/test-env-preflight.ps1 -ExecutablePath "poc/livekit-windows/target/x86_64-pc-windows-msvc/debug/meowcord_livekit_windows_poc.exe"
```

The LiveKit Windows GitHub Actions workflow runs this process-level smoke test on pull requests. Passing it verifies the CLI preflight behavior on the Windows runner; it does not replace physical microphone, speaker or two-client acceptance.

```powershell
$env:LIVEKIT_URL = "wss://your-livekit-host"
$env:LIVEKIT_TOKEN = "YOUR_SHORT_LIVED_ROOM_TOKEN"

# Optional: select a device ID printed by --list-devices
$env:MEOWCORD_MIC_DEVICE_ID = "DEVICE_ID"
$env:MEOWCORD_SPEAKER_DEVICE_ID = "DEVICE_ID"

cargo run --locked --release -- --join
```

The program creates `PlatformAudio` before connecting, configures voice processing, optionally selects devices, joins the room with `auto_subscribe = true`, publishes a microphone track, reports participant/track/connection lifecycle events, and closes the room on Ctrl+C or the `quit` console command. A terminal `RoomEvent::Disconnected` also ends the session. The audio handle is kept alive until the LiveKit event stream confirms SDK teardown has completed. If the room connection succeeds but microphone publication is rejected, the PoC attempts room teardown before dropping the microphone and `PlatformAudio` handles. A cleanup error is logged separately, and the original publication error is preserved as the returned failure.

### Unexpected room disconnect

When LiveKit emits `RoomEvent::Disconnected`, the PoC stops accepting voice-control commands, clears its retained remote-audio track list, and exits the join loop. For a remote/server-initiated disconnect, the SDK starts its own room-close task. The PoC waits for the room event stream to close, which the SDK does after teardown workers have joined, before dropping the local microphone and `PlatformAudio` handles. It does not issue a second close request for a room that is already disconnected.

This is distinct from reconnecting: `Reconnecting` and `Reconnected` remain non-terminal lifecycle events. A reconnect does not exit the session.

### Microphone and speaker mute controls

While `--join` is running, enter one command per line:

| Command | Effect |
|---|---|
| `mute` or `m` | Mute the local microphone track |
| `unmute` or `u` | Unmute the local microphone track |
| `toggle` or `t` | Switch the local microphone between muted and unmuted |
| `speaker-mute` or `sm` | Mute incoming remote audio on this client |
| `speaker-unmute` or `su` | Restore incoming remote audio that its publisher has not muted |
| `speaker-toggle` or `st` | Switch local remote-speaker playback between muted and unmuted |
| `status` or `s` | Print microphone and speaker mute states |
| `help` or `h` | Show the command list |
| `quit` or `q` | Close the room and disconnect |

Ctrl+C also requests a clean disconnect. The console reader runs on a dedicated standard thread so waiting for a command does not block the Tokio room-event or shutdown loop. Microphone mute applies to the published local track. Speaker mute disables subscribed remote audio tracks only on this client; it does not change other participants' microphone state or their publication state. When speaker output is restored, tracks muted by their publishers remain disabled.

### Voice processing configuration

Before connecting, the PoC explicitly enables:

- **AEC (echo cancellation):** enabled
- **NS (noise suppression):** enabled
- **AGC (automatic gain control):** enabled
- **Hardware processing preference:** disabled, selecting WebRTC's software audio processing path for Windows desktop

The `--list-devices` and `--join` commands both print the configured settings and whether hardware AEC/NS/AGC are available. The LiveKit SDK documents desktop processing as WebRTC software APM; the hardware availability lines are capability diagnostics, not a measurement of voice quality.

During manual testing, compare two-client audio with the settings enabled and record echo, background-noise handling and level consistency. CI can check configuration and compilation, but cannot establish acoustic quality.

### Remote audio playout

This PoC uses LiveKit's native platform audio device module (ADM). With `PlatformAudio` initialized before connecting and room auto-subscription enabled, subscribed remote audio is routed through the selected/default speaker by the SDK. The PoC does not create a second `NativeAudioStream` playback pipeline or manually mix decoded frames. That alternative is for custom frame processing and would bypass the standard platform ADM playout path.

When a remote audio track is subscribed, the console reports the participant identity and track SID. This confirms the SDK delivered the subscription event, not that a human listener heard sound. Actual speaker output still needs the two-client manual acceptance test on Windows.

## Acceptance checklist

1. Windows build and link succeed.
2. `--list-devices` lists recording and playout devices.
3. A supplied microphone ID is selected; an invalid ID fails with a clear error.
4. Client A joins and publishes audio.
5. Client B joins the same room and hears Client A.
6. Client B can publish audio and Client A hears it.
7. Disconnecting one client releases the room and audio resources cleanly.
8. Each client logs remote audio track subscription from the other participant.
9. Confirm both clients can actually hear one another through the selected/default Windows speakers.
10. Verify AEC reduces speaker-to-microphone echo during a two-client call.
11. Verify NS and AGC behavior in a repeatable quiet/noisy-input test; record observations rather than assuming settings guarantee quality.
12. Mute one client and confirm the other client stops receiving its microphone audio.
13. Unmute and confirm microphone publishing resumes.
14. Use `speaker-mute` on one client and confirm only that client stops hearing remote audio.
15. Use `speaker-unmute` and confirm remote audio resumes, except for tracks muted by their publishers.
16. Verify `status` reports the local microphone and speaker states.
17. Enter `quit` and confirm the room and audio resources close cleanly.
18. End the room from another client or the LiveKit server and confirm this client exits after the SDK event stream closes.
19. Confirm the microphone and `PlatformAudio` handles are released after the terminal disconnect cleanup.
20. Use a short-lived room token without microphone publish permission and verify a post-connect publication failure triggers room cleanup before the audio handles are dropped; confirm the original publication error remains visible.

The source and CI workflow can establish compilation/linking only. Device enumeration, microphone access, speaker output, two-client audio, and lifecycle behavior require manual testing on real Windows machines with a configured LiveKit endpoint.

## Continuous integration

Pull requests that change this PoC, its workflow, or any of the three project records run the Windows MSVC validation workflow: formatting, compile check, tests, Clippy and release linking. The validation job has a 30-minute timeout so stalled dependency builds fail within a bounded window.

## Credentials and privacy

- Do not commit tokens, API keys, or API secrets.
- `LIVEKIT_TOKEN` must be short-lived and limited to the intended room and permissions.
- API key/secret generation belongs on a trusted backend, not in this PoC.

## Project license

Original MeowCord-authored source in this repository is licensed under MIT; see the repository-root LICENSE and this package's LICENSE file. The LiveKit Rust SDK, WebRTC, and all other third-party components retain their own licenses and notices. The project MIT license does not relicense those dependencies.

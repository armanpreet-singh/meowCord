# Windows Phase 0 Acceptance

Run this procedure on a physical Windows 10 or Windows 11 machine with the Visual Studio 2022 C++ Build Tools, Windows SDK, Rust 1.95+, and the `x86_64-pc-windows-msvc` target installed.

## Run the collector

From the repository root in PowerShell:

```powershell
pwsh -NoProfile -File scripts/windows/Invoke-Phase0Acceptance.ps1
```

When only Windows PowerShell 5.1 is installed, use `powershell.exe -NoProfile -File scripts/windows/Invoke-Phase0Acceptance.ps1` instead.

The script runs the same local formatting, compile, test, Clippy, and release-build checks used by the Windows workflows. It launches the Slint PoC for interactive GUI checks, runs the LiveKit environment preflight smoke test, and runs `--list-devices` on the host. It then asks for pass/fail/skip results for the physical GUI and audio checks.

By default, logs and `phase0-acceptance.md` are saved under the operating system's temporary directory in a timestamped `meowCord-phase0-*` folder. An alternate output directory can be supplied with `-OutputDirectory`.

## LiveKit two-client checks

The collector does not join a room and does not request or record credentials. For the manual audio checks, follow `poc/livekit-windows/README.md` to run `cargo run --release -- --join` in two independent terminal sessions connected to the same room. Set `LIVEKIT_URL` and short-lived, room-scoped `LIVEKIT_TOKEN` values only in those local terminal sessions. For device selection, use the `MEOWCORD_MIC_DEVICE_ID` and `MEOWCORD_SPEAKER_DEVICE_ID` variables documented in the PoC README. Never paste these values into report notes, source code, issue comments, or screenshots.

Verify audible bidirectional audio, microphone mute/unmute propagation, local speaker mute behavior, publisher mute preservation, disconnect/reconnect, device removal, and publish-denied-token cleanup. A subscribed-track log is not proof that a human listener heard audio.

## Review and share results

Inspect the generated Markdown report and individual logs. Redact any personal device identifiers or other information you do not want to share. The report intentionally excludes `LIVEKIT_URL` and `LIVEKIT_TOKEN`, but manually entered notes are the tester's responsibility.

Phase 0 remains incomplete until all required manual acceptance checks pass and the chosen Slint licensing route and dependency/native-component license review are recorded. Do not begin P0.4 or production Phase 1 on the strength of CI alone.

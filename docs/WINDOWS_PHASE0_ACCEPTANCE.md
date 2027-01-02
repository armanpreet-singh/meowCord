# Windows Phase 0 Acceptance

# P0.3.9 reproducible source and toolchain snapshot

A preparation helper is available at `scripts/windows/Export-Phase0AcceptanceEnvironment.ps1`. It captures the exact checked-out commit, clean-tree state, Windows version/build/architecture, PowerShell version, Rust/Cargo versions, active rustup toolchain, installed targets, Visual Studio C++ tools version when discoverable, and SHA-256 hashes for the LiveKit manifest, lockfile and Cargo configuration.

Use one identical full 40-character `main` commit on both physical clients. From the repository root on client A:

```powershell
git fetch origin main
$mainCommit = (git rev-parse origin/main).Trim()
git checkout --detach $mainCommit
pwsh -NoProfile -File scripts/windows/Export-Phase0AcceptanceEnvironment.ps1 -ExpectedCommit $mainCommit -ClientLabel A
```

On client B, check out the exact same SHA recorded on client A:

```powershell
git fetch origin main
$mainCommit = "<paste the exact 40-character SHA recorded by client A>"
git checkout --detach $mainCommit
pwsh -NoProfile -File scripts/windows/Export-Phase0AcceptanceEnvironment.ps1 -ExpectedCommit $mainCommit -ClientLabel B
```

The exporter fails closed if the current commit differs from the expected SHA, the working tree is dirty, the host is not Windows 10/11 for a physical client, Rust or Cargo is older than 1.95.0, or the MSVC target is not installed. It writes JSON and Markdown snapshots to a temporary directory outside the checkout. It does not read LiveKit credentials, enumerate devices, build the PoC, join a room, or perform any physical acceptance test.

**Current status:** the exporter, paired-manifest comparator, regression tests and PowerShell syntax validation are integrated into the Windows LiveKit CI path. PR #170 added the paired comparator; PR #171 added the authoritative handoff and this guide to the Windows validation workflow path filters; PR #172 expanded the comparator tests for malformed inputs and toolchain drift. The PR #172 exact-head Windows LiveKit validation (run 53100529307), MergeGuard (run 53102848289), and post-merge main Windows validation (run 53101726845) all passed. The comparator now tests matched clients on different supported Windows builds, source/build-input mismatches, dirty checkouts, unsupported schema/OS/architecture/target values, invalid hashes, Rust/Cargo/rustup drift, missing Visual Studio detection, and outcome-summary consistency. The comparison report writer must keep reports outside the checkout; its output-path boundary is covered by the additional regression work in progress. No physical client A/B environment snapshots have been captured. P0.3.9 remains pending until both clients export manifests against the same main commit. The CI-runner snapshot is only a tooling check and does not satisfy this acceptance evidence.

After both physical clients have exported their JSON snapshots, compare them before starting a room test:

```powershell
pwsh -NoProfile -File scripts/windows/Compare-Phase0AcceptanceEnvironments.ps1 -ClientAPath "<client A JSON path>" -ClientBPath "<client B JSON path>"
```

The comparator writes JSON and Markdown reports outside the checkout. It rejects mismatched commits, dirty checkouts, mismatched target triples or changed LiveKit/Cargo build-input hashes. It returns `REVIEW_REQUIRED` when Rust/Cargo/rustup versions or Visual Studio C++ tool versions differ or are unavailable. Different supported Windows builds are recorded as informational differences. `READY` confirms environment consistency only. It does not prove device enumeration, room connectivity, audible audio or any other physical acceptance criterion.

---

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

## Recorded manual laptop results (2026-12-23)

The following results were supplied by the project owner after running the local PowerShell procedures on a physical laptop. They are manual host observations, not GitHub Actions results.

**Host and checkout**
- OS: Windows 10 Enterprise.
- Rust: `rustc 1.100.1 (20ddd0171 2026-11-25)`.
- Cargo: `cargo 1.100.1 (3acc79c0c 2026-11-05)`.
- Repository branch and tested commit: `main` at `c1a0394394d6416233bc33c46a21e358ca943d18`.

**P0.2, Slint + Tokio UI**
- The native Slint window launched on the laptop.
- The async task completed and the UI remained responsive.
- The tester subsequently confirmed that Start/Cancel, starting a replacement task, and closing while work was pending behaved as expected.
- This records the tester's manual confirmation. No generated `Invoke-Phase0Acceptance.ps1` report or separate screen recording was supplied.

**P0.3, LiveKit Windows PoC**
- The x86_64 MSVC release executable built successfully.
- `--list-devices` enumerated `Microphone Array (AMD Audio Device)` and `Speakers (Realtek(R) Audio)`.
- The application reported `AEC=true, NS=true, AGC=true` for configured voice processing; hardware capability diagnostics reported `AEC=true, NS=false, AGC=false`. The PoC reports that Windows desktop uses WebRTC software audio processing. These flags are configuration/capability diagnostics, not acoustic-quality measurements.
- The environment preflight script passed all twelve missing, empty and whitespace-only URL/token cases. It verified the expected non-zero exit, expected error message and absence of the supplied marker values in output.
- No LiveKit room join, microphone publication to a remote participant, audible two-client playback, mute propagation or end-to-end disconnect acceptance was reported.

**Acceptance status after this run**
- P0.2 manual laptop UI acceptance: PASS, based on the tester confirmation.
- P0.3 physical device enumeration and environment preflight: PASS.
- P0.3 two-client audible voice and remaining room/device lifecycle checks: OPEN.
- P0.4 combined UI/runtime/voice acceptance: BLOCKED until the remaining P0.3 checks pass.
- P0.83 owner licensing decision and repository-owned package metadata: VERIFIED by exact-head inventory [51544350783](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350783) and post-merge inventory [51544788270](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270). Both PoC workspace packages declare MIT, each includes package-local LICENSE evidence, and both SPDX results are valid. Slint attribution must still be implemented before binary distribution.

Do not treat these manual results as production readiness, legal approval, an acoustic-quality measurement, or evidence that a LiveKit backend/token service exists.
## Review and share results

Inspect the generated Markdown report and individual logs. Redact any personal device identifiers or other information you do not want to share. The report intentionally excludes `LIVEKIT_URL` and `LIVEKIT_TOKEN`, but manually entered notes are the tester's responsibility.

Phase 0 remains incomplete until all required manual acceptance checks pass, P0.83 package evidence is verified, and dependency/native-component license review is addressed. The owner-approved project route is MIT for original MeowCord code plus Slint Royalty-free License 2.0 for Slint in the integrated application. Implement the required AboutSlint widget or public download-page attribution badge before distributing binaries. Do not begin P0.4 or production Phase 1 on the strength of CI alone.

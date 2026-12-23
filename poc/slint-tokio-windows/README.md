# Slint + Tokio Windows Proof of Concept

This isolated Phase 0 sample tests the proposed desktop event-loop boundary. It is not production meowCord code.

## What it demonstrates

- A native Slint window with Start and Cancel buttons.
- A dedicated Tokio multi-thread runtime configured with one worker.
- A cancellable asynchronous task that does not block the Slint event loop.
- Result delivery back to the UI using `slint::invoke_from_event_loop`.
- Generation-based completion guards so results from cancelled or replaced tasks cannot overwrite the status of a newer task.
- Accurate cancellation status when the task has already completed.
- Aborting outstanding work and invalidating queued results before shutting down the Tokio runtime after the window closes.

The two-second delay is a deterministic stand-in for asynchronous network work. No microphone, speaker, LiveKit room, backend, tray icon, or production configuration is included.

## Requirements

- Windows 10 or Windows 11, x86-64
- Rust 1.95 or newer
- Visual Studio 2022 Build Tools with the Desktop development with C++ workload (MSVC toolchain and Windows SDK)

## Build and run on Windows

From the repository root in PowerShell:

```powershell
cd poc/slint-tokio-windows
cargo fmt --check
cargo check --locked
cargo test --locked
cargo clippy --locked --all-targets -- -D warnings
cargo run --locked --release
```

The Windows GitHub Actions workflow performs the formatting, check, test, Clippy, and release-build commands on a Windows runner.

## Manual acceptance checklist

1. The window opens and displays the expected controls.
2. Clicking **Start async task** immediately updates the status and leaves the window movable/responsive.
3. The task completes and updates the status after approximately two seconds.
4. Clicking **Cancel** before completion cancels the task.
5. Starting a new task replaces/cancels any still-running prior task.
6. Closing the window while work is pending exits without leaving an application task behind.

Record the Windows version, Rust version, target triple, build logs, and manual observations in the project handoff. A passing compile is not proof of correct GUI runtime behavior.

## Slint licensing

Original MeowCord-authored code in this repository is licensed under MIT; see the repository-root LICENSE and this package's LICENSE file. The Slint 1.19.1 framework is selected under the [Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0](https://slint.dev/legal/royalty-free/2.0/) when integrated into the application. Preserve Slint's own notices. Before distributing an application binary, display the AboutSlint widget in an About dialog accessible from the top-level menu, or display the Slint attribution badge clearly on the public download webpage. This PoC does not yet implement that production attribution surface.

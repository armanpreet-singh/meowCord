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

Slint is triple-licensed. Before redistributing this sample as part of the application, the project owner must choose and comply with an applicable license route. See the upstream [Slint license explanation](https://github.com/slint-ui/slint/blob/master/LICENSE.md). The repository's root LICENSE file is intentionally not created by this PoC.

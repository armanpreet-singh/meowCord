# meowCord Development Handoff

## 1. Project Information

- **Project name:** meowCord
- **Current version:** Not versioned yet
- **Repository URL:** https://github.com/armanpreet-singh/meowCord
- **Default branch:** `main`
- **Current working branch:** `feature/livekit-windows-poc`
- **Technology direction:** Rust-first; proposed Slint + Tokio + LiveKit Rust client, with Axum + Tokio + livekit-api backend
- **Target platforms:** Windows 10/11 first; Android, iOS, Linux and macOS are future evaluation targets
- **Project philosophy:** Open. Join. Talk.

## 2. Current Development Phase

- **Current phase:** Phase 0 - Technical Validation
- **Current task ID:** P0.3 - LiveKit Rust Windows audio proof-of-concept
- **Overall status:** PARTIAL; Slint/Tokio Windows CI fully green through release link; LiveKit PoC committed and Windows CI at cargo check; manual GUI/audio checks outstanding
- **Last updated date:** 2026-12-05

## 3. Completed Tasks

### Repository reconnaissance
- Confirmed repository and authenticated GitHub identity: `armanpreet-singh`
- Repository permissions reported by GitHub: admin, maintain, push, pull, triage
- Default branch: `main`
- Observed branch list: `main` only before this work branch was created
- Latest baseline commit: `bdd3cf4aafd7a933d5177bb6281c26a2af47abe9` (`Initial commit`)
- Baseline recursive tree contains only `README.md` (277 bytes)
- The existing README was read and preserved unchanged
- No existing handoff, Cargo manifest/lockfile, app source, Tauri/Node config, GitHub Actions workflow, or PR was found in the baseline tree
- GitHub Actions runs endpoint returned zero runs
- No pre-existing application code was present to migrate or delete

### Phase 0 document review
- Slint official Windows support and license choices reviewed
- LiveKit Rust SDK repository, client crate manifest, audio example, platform declarations, and Windows MSVC linker flags reviewed
- Tokio and Axum license/repository information reviewed
- Detailed evaluation recorded at `docs/architecture/TECHNOLOGY_EVALUATION.md`

### P0.2 isolated Slint + Tokio proof of concept
- Added `poc/slint-tokio-windows/Cargo.toml` pinned to published Slint 1.19.1 with Rust 1.95 MSRV and a narrowly featured Tokio runtime
- Added `build.rs` and `ui/main.slint` for a native window with Start/Cancel controls
- Added `src/main.rs` using a one-worker Tokio runtime, cancellable async work, Slint event-loop result dispatch, and bounded runtime shutdown
- Added a Tokio runtime unit test
- Added a Windows MSVC GitHub Actions workflow for fmt, check, test, Clippy, and release build
- Windows run 4 [47501246155](https://github.com/armanpreet-singh/meowCord/actions/runs/47501246155) passed Format, Check, Test, Clippy and Release build. This completes the automated P0.2 build gate; manual Windows GUI interaction remains outstanding.
- This sample is not production application code and contains no LiveKit or audio integration

### P0.3 isolated LiveKit Windows audio proof of concept
- Added poc/livekit-windows/Cargo.toml pinned to the published LiveKit Rust client 0.12.2 release
- Added poc/livekit-windows/src/main.rs with --list-devices and --join commands
- The device-list path initializes PlatformAudio and lists recording and playout devices
- The join path reads LIVEKIT_URL and a short-lived LIVEKIT_TOKEN from environment variables, initializes PlatformAudio before connecting, optionally selects microphone/speaker device IDs, publishes a microphone track, logs room events, and closes on Ctrl+C
- Added repository-root .cargo/config.toml with the Windows MSVC +crt-static rustflags specified by the pinned LiveKit release
- Added .github/workflows/livekit-windows-poc.yml with Windows format, check, test, Clippy and release-link steps
- Early CI attempts stopped at rustfmt; formatting fixes have been made. Run 4 [47501798163](https://github.com/armanpreet-singh/meowCord/actions/runs/47501798163) has passed Format and is compiling the earlier source revision. A missing-environment-variable error path was corrected to return a typed I/O error in commit `d3f5b81eb815881750ab55345427b7c4f45afa47`; run 5 [47502010433](https://github.com/armanpreet-singh/meowCord/actions/runs/47502010433) has passed Format and is currently running Check for that latest source.
- No LiveKit API key, API secret, or access token has been committed
- Real device enumeration, microphone capture, speaker playout and two-client communication remain untested
## 4. Architecture Status

### Proposed, not yet production-approved
- Desktop GUI: Slint
- Desktop async runtime: Tokio
- Voice client: LiveKit Rust SDK (`livekit`)
- Media layer: WebRTC via LiveKit
- Backend: Rust + Axum + Tokio
- Server integration/token creation: `livekit-api`
- Persistence: defer database until required by invitation lifecycle
- Configuration: JSON or TOML in OS-appropriate application data directory

### Validated by documentation review only
- Slint documents Windows 10 x86-64 and Windows 11 x86-64/ARM64 support
- The reviewed Slint Rust crate manifest identifies version 1.20.0 and Rust 1.95 MSRV
- The official LiveKit Rust SDK documents Windows and mobile platform support
- LiveKit's client crate manifest inspected at version 0.12.2
- LiveKit upstream warns that required Rust linker flags must be configured
- LiveKit's repository includes a local audio example
- Slint licensing options require an explicit choice: GPLv3, qualifying royalty-free terms with attribution/disclosure, or commercial licensing

### Awaiting runtime validation
- Slint window startup/rendering/button event on Windows
- Slint + Tokio event-loop integration, task cancellation and clean shutdown
- LiveKit Windows compilation and linking
- Microphone capture and device selection
- Remote audio playback
- Two-client room communication
- Mute/unmute and reconnect
- Full dependency license audit
- Performance profile

### Rejected alternatives
- None. No framework or architecture change has been made.

## 5. GitHub Status

- **Default branch:** `main`
- **Baseline commit:** `bdd3cf4aafd7a933d5177bb6281c26a2af47abe9`
- **Working branch:** `feature/livekit-windows-poc`
- **P0.2 branch:** `feature/slint-tokio-windows-poc`, based on `docs/phase-0-technical-validation`
- **P0.3 branch:** `feature/livekit-windows-poc`, based on the P0.2 branch
- **Open pull requests before this task:** none
- **GitHub Actions runs before this task:** none returned
- **Documentation branch commits:** `b1a2983a8e444e953be8ea4eeb39bc370e1e0309` (technology evaluation), `2a0f181da91bf60d46b835dd37fbbdfc22e58087` (handoff)
- **PoC commits:** `f27b63ca8cbd2d17984e3b491debc93bcc758cab`, `4db5ce0c64226bc3c833c9fd5302971a05dff04b`, `8a9c7be034cc3be33620ef64ae62e2cfdb3aeb87`, `6da0ac108cc8ae4c20b02d4637d74ddbd1596ed6`, `32e26bc45aca2ca6c12eb647cd131190bb87753b`, `a88294cf981f6c372e9941d79efd1616141272e5`
- **Follow-up fixes/docs:** `e22f9dc6b40b66a1e505ec998894750120a9fa33` (format source and improve dispatch error handling), `04737b1f67a200e05ba732d5547d7a70df62ddb0` (README checklist), `3c0ddda92a8a38304e36706bcbecbe91b3d9f842` (PoC evaluation addendum)
- **Published Slint pin correction:** `19a143007c15971545f3598f1692e078e8fba770` (Slint and slint-build pinned to 1.19.1)
- **Published version evaluation update:** `466187ec0d5d7d10b2bc30d1934f75bb1e6ade5a`
- **Current P0.3 branch head before this handoff refresh:** `1a1b92e8b70ae0dc5c3470d034a53ae4eb6df952`
- **Previous handoff refresh commit:** `c71e1d48b579ad90bce9b02091c89661409e0d89`
- **GitHub Actions run 1:** [47501032308](https://github.com/armanpreet-singh/meowCord/actions/runs/47501032308), failed at Format. The source was fixed.
- **Subsequent Windows runs:** run 2 [47501148078](https://github.com/armanpreet-singh/meowCord/actions/runs/47501148078) and run 3 [47501162034](https://github.com/armanpreet-singh/meowCord/actions/runs/47501162034) passed Format and failed Check because 1.20.0 was unavailable on crates.io. A corrected manifest now pins published 1.19.1. Run 4 [47501246155](https://github.com/armanpreet-singh/meowCord/actions/runs/47501246155) was triggered by that commit and was still in progress at the latest check, currently installing the Rust toolchain.
- **P0.3 commits:** `ded6266d08e248ef486adb885a6277dc98ae4a53` (manifest), `8c6b8f83e31289e36ccc68702fc649fbcff4755a` (source), `673884c60a0f0c1491c7de7ac300f1bd916d2f71` (README), `2940a5d244759caf4551327fe893339d06da324b` (MSVC linker flags), `f13e8af3b0e99bc41a081161a98f65cbf67c401c` (workflow), `bcca20a3c335c729026bb9a77925109e97139163` and `7a1011845659bf6fd2e267a094cf62655b5b1b3a` (early fixes), `1a1b92e8b70ae0dc5c3470d034a53ae4eb6df952` (device error helper and formatting)
- **Slint + Tokio run 4:** [47501246155](https://github.com/armanpreet-singh/meowCord/actions/runs/47501246155), passed Format, Check, Test, Clippy and Release build.
- **LiveKit Windows runs 1-2:** [47501722701](https://github.com/armanpreet-singh/meowCord/actions/runs/47501722701) and [47501738865](https://github.com/armanpreet-singh/meowCord/actions/runs/47501738865), failed at Format before compilation. Source formatting was corrected.
- **LiveKit Windows run 3:** [47501777510](https://github.com/armanpreet-singh/meowCord/actions/runs/47501777510), targets the intermediate source formatting fix.
- **LiveKit Windows run 4:** [47501798163](https://github.com/armanpreet-singh/meowCord/actions/runs/47501798163), targets the latest source and was at toolchain installation at the last check.
- **Pull request:** not created. No merge performed. Keep work on feature branches until validation and review are complete.

## 6. Testing Status

| Test | Result |
|---|---|
| Repository tree inspection | PASS |
| README inspection | PASS |
| Slint platform/license review | PASS (documentation only) |
| LiveKit SDK 0.12.2 manifest/API review | PASS (documentation only) |
| P0.2 cargo fmt --check | PASS on Windows run 4 |
| P0.2 cargo check | PASS on Windows run 4 |
| P0.2 cargo test | PASS on Windows run 4 |
| P0.2 cargo clippy | PASS on Windows run 4 |
| P0.2 Windows release link | PASS on run 4 |
| P0.3 cargo fmt --check | PASS on run 4; run 5 validates latest source after typed environment errors fix |
| P0.3 cargo check | Run 4 is in progress on the preceding source; run 5 is in progress on the latest source after passing Format |
| P0.3 cargo test | NOT RUN on latest source |
| P0.3 cargo clippy | NOT RUN on latest source |
| P0.3 Windows release link | NOT RUN on latest source |
| Windows GUI manual test | NOT RUN |
| LiveKit device enumeration | NOT RUN |
| Microphone/speaker runtime | NOT RUN |
| Two-client audio test | NOT RUN |
| Performance benchmarks | NOT RUN |

Local Cargo commands remain NOT RUN because this session has no local Rust toolchain. Windows-hosted CI has run P0.2 through Clippy successfully, with release linking still active. P0.3's latest run has not yet reached formatting. This session cannot operate a physical microphone/speaker or manually interact with a Windows desktop. Do not claim audio or GUI runtime behavior without manual testing.
## 7. Performance

- Idle RAM: Not measured
- Connected RAM: Not measured
- Active-call RAM: Not measured
- CPU: Not measured
- Test machine: None
- Test conditions: PoC source exists, but no successful build/runtime evidence has been recorded yet

## 8. Documentation Status

- Created and extended: `docs/architecture/TECHNOLOGY_EVALUATION.md`
- Created and refreshed: `docs/DEVELOPMENT_HANDOFF.md`
- Created: isolated PoC README with build and manual acceptance instructions
- Existing `README.md`: preserved, not modified
- Future docs remain out of scope until matching implementation or decisions exist
- No LICENSE file created; repository-owner approval is still required

## 9. Known Issues

1. The production workspace/application has not been initialized; only isolated Slint/Tokio and LiveKit PoCs exist.
2. P0.2 has passed Windows formatting, check, tests, Clippy and release build.
3. P0.3 had two formatting-only CI failures. The latest source passes the formatted code path and now returns typed errors for missing environment variables. Run 4 passed formatting and is compiling the previous source; run 5 is queued for the latest source.
4. LiveKit Windows linker flags are configured from the pinned v0.12.2 upstream release, but a successful Windows release link has not yet been confirmed.
5. No local Windows GUI runtime or physical audio devices are available through this session; manual device enumeration, microphone/speaker tests and two-client testing remain open.
6. Slint licensing route has not yet been selected by the project owner.
7. A complete transitive dependency license inventory requires a production workspace and lockfile.
## 10. Environment

- Repository baseline has no root `rust-toolchain.toml`, `Cargo.toml`, or `Cargo.lock`; the isolated PoC has its own manifest under `poc/slint-tokio-windows/`.
- Current Slint upstream `master` manifest reviewed: version 1.20.0, Rust 1.95 MSRV. The PoC is pinned to published Slint and slint-build 1.19.1, which docs.rs reports with Rust 1.95 MSRV (sources: https://github.com/slint-ui/slint/blob/master/Cargo.toml and https://docs.rs/crate/slint/1.19.1).
- LiveKit PoC pins `livekit = 0.12.2` (published 2026-12-02), uses Tokio and the official `PlatformAudio` API; the upstream Windows MSVC flags are in `.cargo/config.toml` (sources: https://docs.rs/crate/livekit/latest and https://github.com/livekit/rust-sdks/blob/livekit/v0.12.2/.cargo/config.toml).
- GitHub Actions runner successfully installed Rust 1.95.0 for `x86_64-pc-windows-msvc`. P0.2 passed Format/Check/Test/Clippy/Release build. P0.3 run 4 passed Format and is at Check on the preceding source. Run 5 [47502010433](https://github.com/armanpreet-singh/meowCord/actions/runs/47502010433) is in progress on latest source commit `d3f5b81eb815881750ab55345427b7c4f45afa47`; Format passed and Check is running. Manual Windows GUI/audio test remains not run.
- No credentials or secrets are stored in this handoff.

## 11. Exact Next Action

- **Next task ID:** P0.3 - validate the LiveKit Windows compile and release link
- **Objective:** Inspect Windows run [47501798163](https://github.com/armanpreet-singh/meowCord/actions/runs/47501798163), fix any compile/link defects, then run `--list-devices` on a real Windows machine.
- **Expected files:** Limit fixes to `poc/livekit-windows/**`, `.cargo/config.toml`, and its workflow unless a broader architecture change is justified.
- **Prerequisites:** Successful Windows compile and release link; Windows 10/11 host with microphone and speakers; LiveKit server URL and short-lived room token for connection tests.
- **Acceptance criteria:** Format, Check, Test, Clippy and release link pass; device enumeration works; microphone and speaker selection work; two clients join the same room and hear each other; disconnect releases resources cleanly.
- **After P0.3:** Integrate the validated LiveKit client into the Slint app on a separate feature branch. Do not begin production Phase 1 or merge into `main` until the desktop UI/runtime and two-client voice gates are demonstrated.

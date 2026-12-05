# meowCord Development Handoff

## 1. Project Information

- **Project name:** meowCord
- **Current version:** Not versioned yet
- **Repository URL:** https://github.com/armanpreet-singh/meowCord
- **Default branch:** `main`
- **Current working branch:** `feature/slint-tokio-windows-poc`
- **Technology direction:** Rust-first; proposed Slint + Tokio + LiveKit Rust client, with Axum + Tokio + livekit-api backend
- **Target platforms:** Windows 10/11 first; Android, iOS, Linux and macOS are future evaluation targets
- **Project philosophy:** Open. Join. Talk.

## 2. Current Development Phase

- **Current phase:** Phase 0 - Technical Validation
- **Current task ID:** P0.2 - Slint + Tokio Windows proof-of-concept
- **Overall status:** PARTIAL; isolated PoC committed, Windows CI reruns in progress, manual GUI and voice validation outstanding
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
- Added `poc/slint-tokio-windows/Cargo.toml` pinned to Slint 1.20.0 with Rust 1.95 MSRV and a narrowly featured Tokio runtime
- Added `build.rs` and `ui/main.slint` for a native window with Start/Cancel controls
- Added `src/main.rs` using a one-worker Tokio runtime, cancellable async work, Slint event-loop result dispatch, and bounded runtime shutdown
- Added a Tokio runtime unit test
- Added a Windows MSVC GitHub Actions workflow for fmt, check, test, Clippy, and release build
- The first workflow run failed only at `cargo fmt --check`; its log identified a formatting-only import layout difference. The source was corrected and later runs were triggered. Do not mark CI passing until a completed successful run is inspected
- This sample is not production application code and contains no LiveKit or audio integration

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
- **Working branch:** `feature/slint-tokio-windows-poc`
- **Branch base:** `docs/phase-0-technical-validation`, itself based on `main` at the baseline commit
- **Open pull requests before this task:** none
- **GitHub Actions runs before this task:** none returned
- **Documentation branch commits:** `b1a2983a8e444e953be8ea4eeb39bc370e1e0309` (technology evaluation), `2a0f181da91bf60d46b835dd37fbbdfc22e58087` (handoff)
- **PoC commits:** `f27b63ca8cbd2d17984e3b491debc93bcc758cab`, `4db5ce0c64226bc3c833c9fd5302971a05dff04b`, `8a9c7be034cc3be33620ef64ae62e2cfdb3aeb87`, `6da0ac108cc8ae4c20b02d4637d74ddbd1596ed6`, `32e26bc45aca2ca6c12eb647cd131190bb87753b`, `a88294cf981f6c372e9941d79efd1616141272e5`
- **Follow-up fixes/docs:** `e22f9dc6b40b66a1e505ec998894750120a9fa33` (format source and improve dispatch error handling), `04737b1f67a200e05ba732d5547d7a70df62ddb0` (README checklist), `3c0ddda92a8a38304e36706bcbecbe91b3d9f842` (PoC evaluation addendum)
- **Published Slint pin correction:** `19a143007c15971545f3598f1692e078e8fba770` (Slint and slint-build pinned to 1.19.1)
- **Published version evaluation update:** `466187ec0d5d7d10b2bc30d1934f75bb1e6ade5a`
- **Current branch head before this handoff refresh:** `466187ec0d5d7d10b2bc30d1934f75bb1e6ade5a`
- **Previous handoff refresh commit:** `c71e1d48b579ad90bce9b02091c89661409e0d89`
- **GitHub Actions run 1:** [47501032308](https://github.com/armanpreet-singh/meowCord/actions/runs/47501032308), failed at Format. The source was fixed.
- **Subsequent Windows runs:** run 2 [47501148078](https://github.com/armanpreet-singh/meowCord/actions/runs/47501148078) and run 3 [47501162034](https://github.com/armanpreet-singh/meowCord/actions/runs/47501162034) passed Format and failed Check because 1.20.0 was unavailable on crates.io. A corrected manifest now pins published 1.19.1. Run 4 [47501246155](https://github.com/armanpreet-singh/meowCord/actions/runs/47501246155) was triggered by that commit and was still in progress at the latest check, currently installing the Rust toolchain.
- **Pull request:** not created. No merge performed. Keep work on feature branches until validation and review are complete.

## 6. Testing Status

| Test | Result |
|---|---|
| Repository tree inspection | PASS |
| README inspection | PASS |
| Slint official platform/license review | PASS (documentation only) |
| LiveKit SDK manifest/platform/audio example review | PASS (documentation only) |
| Tokio/Axum licensing review | PASS (documentation only) |
| `cargo fmt --check` | Run 1: FAIL (formatting-only diff); runs 2 and 3: PASS |
| `cargo check` | Runs 2 and 3: FAIL at dependency resolution (`slint = 1.20.0` unavailable); corrected manifest now pins 1.19.1; rerun pending |
| `cargo clippy` | NOT RUN; earlier runs skipped after Check failed |
| `cargo test` | NOT RUN; earlier runs skipped after Check failed |
| Windows release build | NOT RUN; earlier runs skipped after Check failed |
| Windows GitHub Actions | Run 1 failed at Format; runs 2 and 3 passed Format then failed dependency resolution for unpublished Slint 1.20.0; run 4 is pending against published 1.19.1 |
| Windows GUI build/run | NOT RUN |
| LiveKit Windows compile/link | NOT RUN |
| Microphone/speaker runtime | NOT RUN |
| Two-client test | NOT RUN |
| Performance benchmarks | NOT RUN |

Local Cargo commands remain NOT RUN because this session has no local Rust toolchain. Windows-hosted CI is available and has been triggered, but the latest runs were pending at the checkpoint. The connector cannot interact with a physical microphone/speaker or manually operate a Windows desktop. Do not report compile or test steps as passed until CI reports success.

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

1. The production workspace/application has not been initialized; only an isolated Slint + Tokio PoC exists.
2. The first Windows workflow run failed at rustfmt. The identified formatting issue was fixed, and subsequent runs require final status verification.
3. No local Windows GUI runtime or physical audio devices are available through this session, so manual window interaction and audio checks remain open.
4. LiveKit Windows linker flags were inspected upstream (`-C target-feature=+crt-static` for x86_64 and aarch64 MSVC) but must be validated against the pinned LiveKit SDK revision before client integration.
5. Slint licensing route has not yet been selected by the project owner.
6. No full transitive dependency license inventory can be performed until a production workspace and lockfile exist.
7. No LiveKit integration, microphone/speaker capture, two-client call, reconnection, or performance test has been implemented or run.

## 10. Environment

- Repository baseline has no root `rust-toolchain.toml`, `Cargo.toml`, or `Cargo.lock`; the isolated PoC has its own manifest under `poc/slint-tokio-windows/`.
- Current Slint upstream `master` manifest reviewed: version 1.20.0, Rust 1.95 MSRV. The PoC is pinned to published Slint and slint-build 1.19.1, which docs.rs reports with Rust 1.95 MSRV (sources: https://github.com/slint-ui/slint/blob/master/Cargo.toml and https://docs.rs/crate/slint/1.19.1).
- Current reviewed LiveKit Rust client crate manifest: version 0.12.2; Tokio required; native default feature; upstream linker flags required (source: https://github.com/livekit/rust-sdks).
- GitHub Actions runner successfully installed Rust 1.95.0 for `x86_64-pc-windows-msvc`; the first format check failed and subsequent runs are pending. Manual Windows GUI test remains not run.
- No credentials or secrets are stored in this handoff.

## 11. Exact Next Action

- **Next task ID:** P0.2 - validate the corrected Slint + Tokio Windows proof of concept
- **Objective:** Inspect the new Windows workflow run after the 1.19.1 version pin, fix any compile/test issues revealed, and then manually launch the PoC on Windows to test UI responsiveness, task completion, cancellation, replacement of a running task, and clean shutdown.
- **Expected files:** If CI finds further defects, limit changes to `poc/slint-tokio-windows/**` and its workflow. Refresh this handoff after each checkpoint.
- **Prerequisites:** Completed Windows GitHub Actions run; a Windows 10/11 host for manual interaction; Rust 1.95+ and MSVC tools if reproducing locally; Slint license route selection before redistribution.
- **Acceptance criteria:** `cargo fmt`, `cargo check`, `cargo test`, Clippy, and release build pass on Windows; app launches; controls work; UI stays responsive during async task; cancel/restart/shutdown behave correctly.
- **After P0.2:** Begin P0.3 LiveKit Rust Windows compile/link and audio-device PoC, then two-client room audio validation. Do not begin production Phase 1 until both UI/runtime and two-client voice gates pass.

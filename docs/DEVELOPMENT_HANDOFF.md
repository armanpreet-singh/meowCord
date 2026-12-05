# meowCord Development Handoff

## 1. Project Information

- **Project name:** meowCord
- **Current version:** Not versioned yet
- **Repository URL:** https://github.com/armanpreet-singh/meowCord
- **Default branch:** `main`
- **Current working branch:** `docs/phase-0-technical-validation`
- **Technology direction:** Rust-first; proposed Slint + Tokio + LiveKit Rust client, with Axum + Tokio + livekit-api backend
- **Target platforms:** Windows 10/11 first; Android, iOS, Linux and macOS are future evaluation targets
- **Project philosophy:** Open. Join. Talk.

## 2. Current Development Phase

- **Current phase:** Phase 0 - Technical Validation
- **Current task ID:** P0.6 - Preliminary technology evaluation and decision gate
- **Overall status:** PARTIAL; documentary evaluation prepared, runtime acceptance tests not run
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
- LiveKit Rust SDK repository, client crate manifest, audio example, platform declarations, and linking warning reviewed
- Tokio and Axum license/repository information reviewed
- Detailed evaluation recorded at `docs/architecture/TECHNOLOGY_EVALUATION.md`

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
- **Working branch:** `docs/phase-0-technical-validation`
- **Branch base:** `main` at the baseline commit
- **Open pull requests before this task:** none
- **GitHub Actions runs before this task:** none returned
- **Commits created in this task:** documentation commits may be recorded below after verification
- **Pull request:** not created; hold until this bounded documentation checkpoint is complete and reviewable

## 6. Testing Status

| Test | Result |
|---|---|
| Repository tree inspection | PASS |
| README inspection | PASS |
| Slint official platform/license review | PASS (documentation only) |
| LiveKit SDK manifest/platform/audio example review | PASS (documentation only) |
| Tokio/Axum licensing review | PASS (documentation only) |
| `cargo fmt` | NOT RUN |
| `cargo check` | NOT RUN |
| `cargo clippy` | NOT RUN |
| `cargo test` | NOT RUN |
| Windows GUI build/run | NOT RUN |
| LiveKit Windows compile/link | NOT RUN |
| Microphone/speaker runtime | NOT RUN |
| Two-client test | NOT RUN |
| Performance benchmarks | NOT RUN |

Reason for NOT RUN: the connected GitHub integration provides repository operations but no local Windows Rust/MSVC execution environment or physical audio-device access. Do not describe the checks as passed.

## 7. Performance

- Idle RAM: Not measured
- Connected RAM: Not measured
- Active-call RAM: Not measured
- CPU: Not measured
- Test machine: None
- Test conditions: No runtime executable exists yet

## 8. Documentation Status

- Created: `docs/architecture/TECHNOLOGY_EVALUATION.md`
- Created: `docs/DEVELOPMENT_HANDOFF.md`
- Existing `README.md`: preserved, not modified
- Future docs remain out of scope until matching implementation or decisions exist
- No LICENSE file created; repository-owner approval is still required

## 9. Known Issues

1. No application code or Cargo workspace has been initialized.
2. No native Windows execution environment is available through the GitHub connector.
3. LiveKit's required Cargo linker flags need to be copied from and validated against the pinned upstream SDK revision before dependency integration.
4. Slint licensing route has not yet been selected by the project owner.
5. No full transitive dependency license inventory can be performed until a Cargo workspace and lockfile exist.

## 10. Environment

- Repository baseline has no `rust-toolchain.toml`, `Cargo.toml`, or `Cargo.lock`.
- Current reviewed Slint upstream manifest: version 1.20.0, Rust 1.95 MSRV (source: https://github.com/slint-ui/slint/blob/master/Cargo.toml).
- Current reviewed LiveKit Rust client crate manifest: version 0.12.2; Tokio required; native default feature; upstream linker flags required (source: https://github.com/livekit/rust-sdks).
- Windows build toolchain: not configured or tested.
- No credentials or secrets are stored in this handoff.

## 11. Exact Next Action

- **Next task ID:** P0.2 - Slint + Tokio Windows proof-of-concept
- **Objective:** Build a minimal Windows-native Slint window with a working button callback and a managed Tokio task; prove that asynchronous work does not block the UI and that task cancellation/shutdown is clean.
- **Expected files:** Start in a separate PoC branch with a minimal Cargo manifest, Rust entry point, and one Slint UI file. Do not create production workspace modules yet.
- **Prerequisites:** Windows 10/11 host or Windows CI runner, Rust 1.95+ toolchain consistent with current Slint, MSVC build tools, and explicit Slint licensing choice.
- **Acceptance criteria:** Windows compile succeeds; app launches; button callback reaches Rust; Tokio task can be started and cancelled; window remains responsive; app exits without detached tasks.
- **After P0.2:** proceed to the LiveKit SDK Windows compile/link and two-client audio PoC only after recording the P0.2 evidence.

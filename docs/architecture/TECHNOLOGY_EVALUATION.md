# Phase 0 Technology Evaluation

**Project:** meowCord  
**Evaluation date:** 2026-12-05  
**Status:** Preliminary source and documentation review; runtime validation remains blocked  
**Repository baseline:** `main` at `bdd3cf4aafd7a933d5177bb6281c26a2af47abe9`

## Executive summary

The proposed Rust-first stack is technically plausible and merits a proof-of-concept, but it is **not yet approved as production-ready**. Official project material confirms Slint's Windows 10/11 support and LiveKit's Rust SDK platform claims, including Windows. LiveKit's own repository explicitly requires additional Cargo linker flags for integration. These statements do not establish a successful local Windows build, device enumeration, microphone capture, playback, or a two-client conversation in this repository.

No production code or dependencies were added during this evaluation. The current repository contains only its project README, so there is no pre-existing application implementation or dependency graph to migrate.

## 1. Repository baseline

- Default branch: `main`
- Only branch observed at inspection: `main`
- Latest commit: `bdd3cf4aafd7a933d5177bb6281c26a2af47abe9` (`Initial commit`)
- Root tree at that commit: only `README.md` (277 bytes)
- Existing handoff: absent
- Cargo workspace/manifests/lockfile: absent
- Desktop/backend source: absent
- Tauri/Node configuration: absent
- GitHub Actions workflows: absent
- Pull requests: none returned
- Actions runs: zero returned

The existing README is preserved unchanged.

## 2. Component evaluation

### Slint GUI

**Preliminary assessment: suitable for a Windows-native UI proof-of-concept.**

Official Slint documentation lists Windows 10 x86-64 and Windows 11 x86-64/ARM64 among tested platforms. The Slint Rust crate metadata reviewed for this evaluation identifies version 1.20.0 and Rust 1.95 as its MSRV at the time of review. Its default features include a Winit backend, FemtoVG and software renderers, accessibility, and system tray support.

The system-tray feature is enabled by default in the inspected crate manifest, but actual tray behavior still requires a Windows runtime test.

**Licensing is a project decision, not a detail to defer.** Slint's framework is offered under GPLv3, a royalty-free license for qualifying general-purpose desktop/mobile/web applications with required Slint attribution/disclosure, or a commercial license. Confirm the intended distribution model and satisfy the chosen terms before publishing binaries. No repository LICENSE file has been created.

Sources:
- https://docs.slint.dev/latest/docs/slint/guide/platforms/desktop/windows/general/
- https://github.com/slint-ui/slint/blob/master/Cargo.toml
- https://github.com/slint-ui/slint/blob/master/LICENSE.md
- https://slint.dev/pricing

### LiveKit Rust client SDK

**Preliminary assessment: promising, but higher integration risk than the GUI.**

The official `livekit/rust-sdks` repository documents Windows, macOS, Linux, iOS, and Android platform support, track publishing/receiving, and an Apache-2.0 repository license. The inspected current workspace manifest declares the `livekit` client crate as version 0.12.2. The client crate uses a `native` default feature and has Tokio dependencies. LiveKit explicitly warns that its required Rust linker flags must be added to the application's Cargo configuration or linking may fail.

The official repository includes a `local_audio` example that exercises capture and playback device paths and publishes audio. The current docs.rs API describes `RtcAudioSource::Device` as the microphone capture path through the platform audio device module. These are concrete implementation references, not evidence that the exact meowCord target builds or works on a given Windows machine.

Required next validation:
1. Pin compatible SDK/toolchain versions and document exact linker flags from the upstream Cargo configuration for the chosen release.
2. Compile the smallest room-join client on Windows.
3. Enumerate/select microphone and speaker devices.
4. Publish local microphone audio and subscribe/play remote audio.
5. Test mute/unmute and disconnect/reconnect.
6. Run two independent Windows clients in one room.

Sources:
- https://github.com/livekit/rust-sdks
- https://github.com/livekit/rust-sdks/blob/main/Cargo.toml
- https://github.com/livekit/rust-sdks/blob/main/examples/local_audio/src/main.rs
- https://docs.rs/livekit/latest/livekit/enum.RtcAudioSource.html

### Tokio runtime and Slint integration

**Preliminary assessment: plausible; integration details need a small runnable test.**

LiveKit's Rust client requires Tokio. Slint provides its own UI event loop. The application must keep UI callbacks short and move room/network work to managed asynchronous tasks. Use explicit task ownership/cancellation and shutdown signaling; avoid detached unbounded work. Confirm the chosen Slint event-loop integration approach against the exact Slint version during the first GUI proof-of-concept.

The upstream LiveKit crate itself enables selected Tokio features such as sync, macros, fs, time, and multi-thread runtime support. Do not enable Tokio's broad `full` feature set without an identified need.

Source:
- https://github.com/livekit/rust-sdks

### Backend: Axum, Tokio and livekit-api

**Preliminary assessment: suitable on paper; no backend exists yet.**

Axum is an established Rust HTTP framework and its repository declares MIT licensing. Tokio is MIT licensed. The LiveKit Rust SDK workspace is Apache-2.0 and includes `livekit-api` for server APIs and access-token generation.

An Axum service should hold LiveKit credentials server-side, validate invitation input, issue room-scoped short-lived tokens, and rate-limit join attempts. Do not place API secrets in desktop configuration or binaries. For the initial single-room invitation model, defer persistence until revocation, rotation, or usage requirements demonstrate a need.

Sources:
- https://github.com/tokio-rs/axum
- https://github.com/tokio-rs/tokio
- https://github.com/livekit/rust-sdks

## 3. Compatibility and maintenance observations

| Area | Evidence | Assessment |
|---|---|---|
| Slint Windows support | Official docs list Windows 10/11 targets | Promising |
| Slint UI event handling | Rust APIs and Winit backend documented | Requires PoC |
| Slint tray support | System-tray feature in default feature set | Requires Windows runtime check |
| LiveKit Windows support | Official Rust SDK platform list | Promising, not proof of audio behavior |
| LiveKit media capture | Device audio source and local audio example | Must test on Windows |
| LiveKit linking | Upstream warns required rustflags must be configured | Build risk to validate early |
| Tokio + Slint | Separate UI and async runtime event loops | Must test cancellation and shutdown |
| Mobile | Both projects list mobile support | Not validated; defer until Windows is reliable |
| Resource use | No meowCord executable exists | No measurements possible |

## 4. Licensing summary

| Component | Upstream license information | Action |
|---|---|---|
| Slint | GPLv3 OR Slint Royalty-free 2.0 OR Slint Software 3.0 | Choose compliant terms and attribution/disclosure before distribution |
| LiveKit Rust SDK | Apache-2.0 | Preserve notices and review transitive dependency licenses |
| Tokio | MIT | Preserve copyright/license notice |
| Axum | MIT | Preserve copyright/license notice |

This is an initial upstream-project license review, not a complete transitive dependency audit. Before release, run a dependency-license inventory (for example cargo-deny) against the actual lockfile and check bundled native/WebRTC components and third-party notices.

No LICENSE file has been created, in accordance with the repository owner's instruction.

Sources:
- https://github.com/slint-ui/slint/blob/master/LICENSE.md
- https://github.com/livekit/rust-sdks
- https://github.com/tokio-rs/tokio
- https://github.com/tokio-rs/axum

## 5. Phase 0 test matrix

| Validation | Status | Evidence / blocker |
|---|---|---|
| Repository inspection | PASS | Full recursive tree contains README only |
| Slint Windows platform review | PASS (document review) | Official Windows support matrix |
| Slint minimal app compiles | NOT RUN | No local Windows build environment through GitHub connector |
| Slint window renders and buttons work | NOT RUN | Requires Windows GUI runtime |
| LiveKit Rust SDK platform review | PASS (document review) | Official SDK platform list |
| LiveKit Windows compile/link | NOT RUN | Needs Windows Rust/MSVC toolchain and exact SDK Cargo configuration |
| Microphone capture/device selection | NOT RUN | Requires Windows device access |
| Remote audio playback | NOT RUN | Requires physical audio runtime |
| Two-client room communication | NOT RUN | Requires two clients and LiveKit endpoint/credentials |
| Tokio/Slint responsive integration | NOT RUN | Requires runnable UI PoC and lifecycle tests |
| Complete dependency license audit | NOT RUN | No Cargo.lock or dependency graph exists |

## 6. Risks and mitigations

1. **Native WebRTC linking/build configuration:** follow the upstream SDK's current Cargo rustflags/toolchain instructions for a pinned revision; validate on Windows CI before building application modules.
2. **Audio-device behavior differs from compile support:** keep a dedicated two-client Windows audio gate. A green `cargo check` is not enough.
3. **Slint license obligations:** record the chosen license route before distributing binaries and provide required attribution/disclosure.
4. **UI/runtime lifecycle:** build a small Slint + Tokio event-loop proof-of-concept with cancellation and graceful shutdown before integrating voice.
5. **Mobile assumptions:** treat Android/iOS as future validation targets; do not infer background audio, permissions, or routing behavior from desktop support.
6. **Performance claims:** collect actual process-level Windows measurements; do not infer RAM or CPU from Rust or Slint marketing information.

## 7. Recommendation

**Continue to a bounded Phase 0 proof-of-concept, with production architecture approval still pending.**

Recommended validation order:
1. Record the Rust toolchain and upstream dependency pins.
2. Build a minimal Slint window with a responsive button and event callback.
3. Add a Tokio task and demonstrate cancellation/shutdown without blocking the UI.
4. Build the smallest LiveKit Windows room client, applying upstream linker configuration.
5. Add microphone capture and remote audio playback.
6. Validate two Windows clients in one room.
7. Record build logs, OS/toolchain details, and runtime observations.

Do not begin Phase 1, create production workspace modules, or declare the architecture production-ready until the audio and UI/runtime gates above pass.

## 8. Environment limitations for this evaluation

The GitHub integration was able to inspect repository state and create a feature branch, but it does not execute commands on a Windows host or access physical audio devices. No Cargo commands, GUI launch, audio capture, two-client test, or performance benchmark were run in this session. These remain explicit acceptance blockers.


## 9. Implementation checkpoint: Slint + Tokio PoC

**Checkpoint date:** 2026-12-05  
**Branch:** `feature/slint-tokio-windows-poc`

An isolated proof-of-concept has now been added under `poc/slint-tokio-windows/`. It is intentionally separate from the production architecture and does not add a production Cargo workspace.

The sample contains a Slint window with Start/Cancel controls, a one-worker Tokio runtime, a cancellable asynchronous delay task, and UI result delivery through `slint::invoke_from_event_loop`. A small Tokio runtime unit test is included. The two-second delay simulates asynchronous work; it is not a LiveKit integration.

### Current implementation files

- `poc/slint-tokio-windows/Cargo.toml`
- `poc/slint-tokio-windows/build.rs`
- `poc/slint-tokio-windows/src/main.rs`
- `poc/slint-tokio-windows/ui/main.slint`
- `poc/slint-tokio-windows/README.md`
- `.github/workflows/slint-tokio-poc.yml`

### LiveKit Windows linker configuration found upstream

The official LiveKit SDK repository currently specifies these Windows MSVC target rustflags in its `.cargo/config.toml`:

```toml
[target.x86_64-pc-windows-msvc]
rustflags = ["-C", "target-feature=+crt-static"]

[target.aarch64-pc-windows-msvc]
rustflags = ["-C", "target-feature=+crt-static"]
```

Source: https://github.com/livekit/rust-sdks/blob/main/.cargo/config.toml

These flags are part of the published LiveKit v0.12.2 release and have been added to the repository-root `.cargo/config.toml` on the isolated LiveKit PoC branch. The Windows release-link workflow must confirm them on the intended target.

### CI checkpoint

Windows run 4, [47501246155](https://github.com/armanpreet-singh/meowCord/actions/runs/47501246155), passed Format, Check, Test, Clippy, and the Windows release build on the x86_64 MSVC target. This completes the automated P0.2 build gate. Manual launch and interaction testing on a Windows desktop is still required.

### Acceptance distinction

Even after the Windows CI workflow passes, manual Windows GUI interaction is still required to validate launch, responsiveness, button interaction, cancellation, and shutdown. This PoC does not validate microphone capture, speaker playback, LiveKit connectivity, two-client communication, reconnection, or resource benchmarks. Those remain separate Phase 0 gates.


## 10. Published crate version correction

The first compile attempt reported that `slint = "=1.20.0"` could not be resolved from the crates.io registry. The GitHub upstream `master` manifest showed 1.20.0, but that source manifest was ahead of the published registry release used by Cargo. Docs.rs and the Slint release page identify **1.19.1** as the latest published release reviewed on 2026-12-05; its normalized Cargo manifest retains the Rust 1.95 MSRV. The PoC manifest was therefore corrected to exact `slint = "=1.19.1"` and `slint-build = "=1.19.1"`.

Sources:
- https://docs.rs/crate/slint/latest/source/Cargo.toml
- https://docs.rs/crate/slint-build/1.19.1
- https://github.com/slint-ui/slint/releases

A fresh Windows workflow run is required to determine whether the actual Slint 1.19.1 PoC compiles. The prior failures at `cargo check` were dependency resolution failures, not evidence of a Rust source compilation defect.

## 11. Implementation checkpoint: LiveKit Windows audio PoC

**Checkpoint date:** 2026-12-05  
**Branch:** `feature/livekit-windows-poc`

An isolated Windows LiveKit client has been added under `poc/livekit-windows/`. It is a validation tool, not production application code.

### SDK and API selection

- The PoC pins the published official Rust client crate `livekit = 0.12.2` (published 2026-12-02).
- The SDK release manifest uses the native signaling feature by default and requires Tokio.
- The official `PlatformAudio` API supports microphone recording and speaker playout device enumeration/selection. On Windows, the SDK uses WASAPI.
- The PoC initializes `PlatformAudio` before room connection, optionally selects recording/playout devices, creates a microphone track from `audio.rtc_source()`, publishes it with `TrackSource::Microphone`, logs room events, and closes the room on Ctrl+C.
- A short-lived room token and server URL are supplied through environment variables. The PoC does not contain API keys or API secrets.

### Implementation files

- `poc/livekit-windows/Cargo.toml`
- `poc/livekit-windows/src/main.rs`
- `poc/livekit-windows/README.md`
- `.cargo/config.toml`
- `.github/workflows/livekit-windows-poc.yml`

### Windows linker configuration

The pinned LiveKit v0.12.2 release specifies these Windows MSVC rustflags, now present in `.cargo/config.toml`:

```toml
[target.x86_64-pc-windows-msvc]
rustflags = ["-C", "target-feature=+crt-static"]

[target.aarch64-pc-windows-msvc]
rustflags = ["-C", "target-feature=+crt-static"]
```

Source: https://github.com/livekit/rust-sdks/blob/livekit/v0.12.2/.cargo/config.toml

### Current CI evidence

- LiveKit CI runs 1 and 2 ([47501722701](https://github.com/armanpreet-singh/meowCord/actions/runs/47501722701), [47501738865](https://github.com/armanpreet-singh/meowCord/actions/runs/47501738865)) stopped at rustfmt before compilation. The source was reformatted and device-selection errors were consolidated in a helper.
- Run 4 ([47501798163](https://github.com/armanpreet-singh/meowCord/actions/runs/47501798163)) targets the latest source. Rust toolchain installation and Format passed; Check is currently running.
- No successful LiveKit Windows compilation or release link has been recorded yet.

### Acceptance distinction

CI can prove compilation and linking on a Windows MSVC runner. It cannot prove the presence of actual microphone/speaker devices or two-client audio. Those checks require physical Windows devices and a configured LiveKit room.

Required manual acceptance:
1. Run `--list-devices` and confirm both recording and playout devices appear.
2. Select a microphone and speaker by their reported IDs.
3. Join a room using a short-lived token and confirm the microphone track publishes.
4. Join from a second client and confirm bidirectional audio.
5. Disconnect and reconnect, checking that audio resources are released cleanly.

Until these tests pass, LiveKit audio support and the proposed architecture remain technically promising but not production-validated.

## 11. Windows laptop manual acceptance update (2026-12-23)

This dated addendum records physical laptop results supplied after the earlier CI/acceptance notes above. It supersedes the earlier statement that no manual UI test had yet been performed, but it does not supersede the still-open two-client LiveKit requirements.

**Host:** Windows 10 Enterprise, Rust 1.100.1, Cargo 1.100.1. The tested repository checkout was `main` at `c1a0394394d6416233bc33c46a21e358ca943d18`.

**Slint + Tokio UI (P0.2):** the native window launched; the asynchronous task completed while the UI remained responsive; the project owner subsequently confirmed the Start/Cancel, task replacement/restart and close-during-work interactions worked. This is a manual tester report. No generated Phase 0 acceptance-collector report was supplied.

**LiveKit Windows PoC (P0.3 partial):**
- The x86_64 MSVC release build completed successfully.
- `--list-devices` enumerated `Microphone Array (AMD Audio Device)` and `Speakers (Realtek(R) Audio)`.
- Configured voice-processing diagnostics reported AEC, NS and AGC enabled. Hardware capability diagnostics reported AEC available, NS unavailable and AGC unavailable; the PoC reports that Windows desktop uses WebRTC software audio processing. This is not a measured voice-quality result.
- All twelve missing, empty and whitespace-only `LIVEKIT_URL` / `LIVEKIT_TOKEN` environment preflight cases passed, including expected error/exit behavior and checks that marker values were not printed.

**Still not demonstrated:** a LiveKit room join, remote microphone publication, audible bidirectional two-client playback, microphone/speaker mute propagation, disconnect/device cleanup under a real room session, or acoustic quality. P0.3 therefore remains in progress and P0.4 remains blocked. See `docs/WINDOWS_PHASE0_ACCEPTANCE.md` for the full dated host record and the remaining checklist.


## 12. Owner-approved licensing and product distribution decision (2026-12-23)

This dated update supersedes the preliminary no-project-license statements above.

### Project-owned source

The project owner selected MIT for original MeowCord-authored source and documentation, including both Windows PoC workspace packages. The copyright notice is **Copyright © 2027 Armanpreet Singh**. The root LICENSE contains the MIT grant, and both PoC manifests declare MIT with package-local MIT notice files. This grant does not relicense third-party dependencies or bundled native/WebRTC components.

### Slint framework

For the Slint 1.19.1 framework when distributed as part of the MeowCord desktop application, the selected route is the [Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0](https://slint.dev/legal/royalty-free/2.0/). The versioned terms are present in the [Slint v1.19.1 source tree](https://github.com/slint-ui/slint/blob/v1.19.1/LICENSES/LicenseRef-Slint-Royalty-free-2.0.md).

Before distributing a binary, the application must either:
- Display the AboutSlint widget in an About screen/dialog accessible from the top-level menu, or in the splash screen if no such screen/dialog exists; or
- Display the Slint attribution badge clearly on a public webpage, preferably the binary download page.

The implementation target is the AboutSlint widget in the application's top-level About dialog. Until that is implemented, a visible attribution badge on the public download page is an allowed alternative. This Slint route is for the toolkit integrated into the desktop/mobile/web application; it does not permit standalone distribution of Slint, embedded-system use, or an application that exposes Slint APIs.

### Product and beta access

The approved V1 direction is Windows-first, audio-first group voice for two to four guests, guest-first identity, local preferences, temporary room state, and no V1 social platform. The official website, GitHub Releases, and source repository are public. Creating or joining official beta rooms and receiving LiveKit tokens require invitation/participant authorization enforced by the trusted backend. This service-access policy is separate from MIT rights to fork or self-host the public code.

The architecture remains a minimal Axum/Tokio coordination and token service with LiveKit SFU media, free-tier-first hosting, no automatic paid upgrades, no paid database/analytics by default, and graceful quota exhaustion. Exact providers, invitation lifecycle, and quota-exhaustion behavior remain open.

See [Product and Distribution Decisions](../PRODUCT_AND_DISTRIBUTION_DECISIONS.md) and [P0.83 License Decision](../P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md). The third-party dependency queue and native/WebRTC notice review remain open; this project decision is not blanket legal clearance.


## 13. Rust-first application and tooling language strategy (2026-12-29)

The product remains Rust-first. A repository audit at P0.113 head `aec3bc92c792fef6caa296af0e0efaaa7c0956d7` found 384 PowerShell scripts (383 under `scripts/windows/` and one PoC preflight script), three Rust files (two PoC application entrypoints and one build script), one shared PowerShell module, and 28 workflow YAML files. The PowerShell set contains 167 `Export-*`, 177 `Test-*`, and 36 `Invoke-*` files; 364 filenames contain `Evidence`. This is primarily historical Windows/dependency-provenance infrastructure, not product runtime code.

**Target boundary:** Rust owns the application and reusable, deterministic, cross-platform engineering logic. PowerShell remains for Windows host integration, MSVC/Windows SDK/native checks, interactive physical acceptance, and thin Windows adapters. GitHub Actions remains the orchestration layer. Existing historical evidence scripts are retained for reproducibility and are not bulk-translated or deleted.

The intended consolidation sequence starts with a documented workflow/input/output call-graph inventory, then introduces a Rust verification core behind stable artifact contracts. Existing scripts remain until a replacement produces equivalent outputs and passes exact-head Windows/cross-platform validation. No Rust tooling migration or test was started in this documentation task; validation remains postponed at the owner's request.

See [Rust-First Application and Tooling Language Strategy](TOOLING_LANGUAGE_STRATEGY.md) for repository counts, responsibility boundaries, candidate components, migration stages and acceptance gates.


## 14. Tooling call graph and Rust migration candidate (2026-12-29)

P0.115 mapped the existing PowerShell callers and contracts. The repository has 28 workflow YAML files: one central Dependency License Inventory workflow (6,515 lines), one nested-license regression workflow, 22 dedicated P0 package-evidence workflows (P0-88 through P0-109), the LiveKit and Slint/Tokio Windows PoC workflows, workflow syntax validation, and MergeGuard. The central inventory workflow repeats many package-specific evidence steps and also runs the generic inventory, SPDX-validation, review-queue and native-build pipeline.

The main generic artifact chain is `dependency-license-inventory.csv` → `spdx-license-expression-validation.csv` → `package-license-review-queue.csv`, accompanied by package evidence, broad native-build and target-filtered Windows MSVC CSVs. Native PE/DLL inventory and WebRTC linker/build provenance remain Windows-specific. The existing `PinnedGitSourceEvidence.psm1` module is a shared source-evidence boundary already in use.

The first proposed Rust migration is the pure SPDX expression parser in `Validate-DependencyLicenseExpressions.ps1`, not the full inventory workflow. A Rust parser can return typed validation records while PowerShell temporarily retains CSV I/O and workflow orchestration. It must preserve the pinned SPDX 3.29.0 catalogue, precedence, exceptions, custom references, diagnostics and `NON_STANDARD_SEPARATOR` behavior for legacy slash expressions.

See [P0.115 Tooling Call Graph and Contract Inventory](TOOLING_CALLGRAPH_AND_CONTRACT_INVENTORY.md). No source or workflow was changed; testing and migration remain deferred.

# meowCord: Project Handoff and End-to-End Completion Plan

**Last reviewed:** 2027-01-01  
**Repository:** https://github.com/armanpreet-singh/meowCord  
**Default branch:** main  
**Verified main commit:** 021a03bf834565b36e79ba5aeb3ec94563c477cf (PR #171 Phase 0 checkpoint and workflow path-filter refresh, merged 2027-01-01 06:21:55 UTC)  
**Latest merged implementation change:** PR #170, P0.3.9 paired client A/B environment comparison and Windows CI validation  
**Latest merged documentation change:** PR #171, refreshed P0.3.9 checkpoint and Windows acceptance workflow coverage  
**Purpose:** The authoritative project handoff, current-state record, and small-chunk work plan from the original project baseline through a releasable Windows V1.

This document is deliberately separate from the historical development log. It combines the owner-approved product requirements with the actual repository state and turns the remaining work into individually verifiable chunks. It does not claim that planned work is implemented.

---

## 1. Executive handoff

### 1.1 What meowCord is meant to become

meowCord V1 is a Windows-first, lightweight, audio-only group voice application for small groups. It targets two to four participants in a room, uses guest-first identity, and does not require accounts.

The approved direction is:

- Native Windows desktop client using Rust, Slint, Tokio and the LiveKit Rust SDK.
- LiveKit SFU for media. No custom peer-to-peer mesh or participant-hosted media server in V1.
- A minimal Axum/Tokio backend for invitation checks, room coordination and short-lived, room-scoped LiveKit tokens.
- Public source code, public website and public GitHub Releases.
- Official beta room creation, joining and official LiveKit token issuance require invitation/participant authorization.
- Original MeowCord source uses MIT. Slint 1.19.1 uses the selected Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0 route when integrated into the application.
- Free-tier-first infrastructure. No automatic paid upgrades or silent charges. Quotas must be monitored and quota exhaustion must fail gracefully.

These are requirements and decisions, not proof that the application or backend exists.

### 1.2 Actual state at this handoff

**The repository is an engineering prototype and tooling repository, not a complete end-user application.**

| Area | Actual state |
|---|---|
| Slint + Tokio | Separate Windows PoC exists. Manual UI acceptance was reported successful on 2026-12-23. |
| LiveKit audio | Separate Windows console PoC exists. Device enumeration and environment preflight passed manually. Two-client audible acceptance remains open. |
| Combined desktop client | Not implemented. The Slint PoC and LiveKit PoC are not integrated. |
| Backend | No production Axum service or official token-issuance service exists. |
| Invitation enforcement | Approved requirement, not implemented. |
| Room coordination | No production room-coordination service exists. |
| SPDX tooling | Standalone Rust validator is integrated into the Windows dependency-inventory pipeline and its current checks pass. This is tooling, not a user-facing product feature. |
| CI | Windows PoC, dependency-inventory, regression and MergeGuard workflows exist. Recent mainline inventory and regression runs passed. |
| Performance | No accepted product-level CPU, RAM, startup-time or latency targets/measurements are recorded. |
| Licensing | MeowCord MIT decision and Slint integration route are recorded. Third-party human review and release notices remain open. |
| Releases | No GitHub Releases were present at the 2026-12-31 inspection. |
| Website | Not implemented in the inspected repository. |

### 1.3 Current GitHub state

The current main commit is 021a03bf834565b36e79ba5aeb3ec94563c477cf, the merge commit for PR #171. PR #171 merged on 2027-01-01 at 06:21:55 UTC and refreshed the P0.3.9 checkpoint plus Windows acceptance-document workflow coverage.

The following were observed at the time of inspection:

- No open pull requests.
- No open issues.
- No published GitHub Releases.
- The PR #171 exact-head LiveKit Windows MSVC validation run 53098805999 completed successfully.
- The PR #171 scoped-tls-hkt archive/source evidence run 53098805982 completed successfully.
- The PR #171 MergeGuard run 53098809237 completed successfully and merged the exact validated head.
- The latest mainline Dependency License Inventory run 52700034080 and nested inventory regression run 52700034084 completed successfully on 2026-12-30; both included the standalone Rust SPDX validator tests and release build.
- The post-merge LiveKit Windows validation on main was running at the time of this checkpoint refresh; no result is claimed here.

Useful evidence:

- Main commit: https://github.com/armanpreet-singh/meowCord/commit/021a03bf834565b36e79ba5aeb3ec94563c477cf
- PR #171: https://github.com/armanpreet-singh/meowCord/pull/171
- PR #171 LiveKit Windows validation: https://github.com/armanpreet-singh/meowCord/actions/runs/53098805999
- PR #171 scoped-tls-hkt evidence: https://github.com/armanpreet-singh/meowCord/actions/runs/53098805982
- PR #171 MergeGuard: https://github.com/armanpreet-singh/meowCord/actions/runs/53098809237
- Mainline dependency inventory: https://github.com/armanpreet-singh/meowCord/actions/runs/52700034080
- Mainline nested regression: https://github.com/armanpreet-singh/meowCord/actions/runs/52700034084

### 1.4 The immediate next task

The next product gate is still **P0.3 physical two-client LiveKit acceptance on real Windows hardware**.

The current PoC has passed manual device enumeration and the twelve-case environment preflight. It has not yet been shown to deliver audible, bidirectional voice between two independent clients, correct mute behavior, and clean device/session teardown.

P0.4, the combined Slint + Tokio + LiveKit acceptance gate, remains blocked until P0.3 is complete.

Do not treat a green GitHub Actions run as a substitute for the physical voice test.

---

## 2. Owner-approved V1 requirements

The following requirements are taken from README.md, ROADMAP.md and docs/PRODUCT_AND_DISTRIBUTION_DECISIONS.md. They are constraints for all future implementation chunks.

### 2.1 Product scope

| Requirement | V1 decision |
|---|---|
| Operating system | Windows 10/11 first |
| Application type | Native desktop voice application |
| Media | Audio only |
| Room capacity | Two to four participants, hard maximum four |
| Identity | Guest-first, no mandatory account |
| Display name | Chosen by guest and remembered locally where practical |
| Room identity | Temporary participant/room-session identity issued by backend |
| Persistent user data | Local preferences; room and participant state temporary |
| Messaging | Voice-only in V1 |
| Friends/social features | Excluded |
| Direct messages | Excluded |
| User profiles/global presence | Excluded |
| Public room discovery | Excluded |
| Large community rooms | Excluded |
| Media transport | LiveKit SFU |
| Custom P2P mesh | Excluded |
| Mobile | Deferred until Windows reliability is established |

Do not quietly expand V1 into a Discord clone. A feature not in the approved scope needs an explicit product decision before implementation.

### 2.2 Backend and access requirements

The trusted backend must:

1. Validate invitation/participant authorization before official room creation.
2. Validate authorization before official room joining.
3. Generate short-lived, room-scoped LiveKit tokens.
4. Limit token permissions to the participant's required actions.
5. Keep the LiveKit API secret server-side.
6. Enforce the four-participant room maximum.
7. Avoid exposing privileged LiveKit credentials or unrestricted token generation to the desktop client.

The following policy details are not yet specified and must be decided before implementation: invitation format, invitation expiry, revocation, rotation, reuse limits, room ownership, room lifetime, participant reconnect grace period, and how invitation state is stored.

### 2.3 Privacy and persistence requirements

- Do not add account registration, persistent profiles, friends, DMs or global presence to V1.
- Keep display names and preferences local where practical.
- Keep room and participant state temporary.
- Do not add a database merely because a backend framework makes it easy.
- Decide whether invitation revocation, audit requirements or room coordination genuinely require persistence.
- Do not log LiveKit tokens, API secrets or invitation secrets.
- Do not collect analytics or personal data by default without an explicit decision and user-facing explanation.

### 2.4 Infrastructure and cost requirements

- Prefer a hybrid, free-tier-first architecture.
- Do not enable automatic paid upgrades.
- Do not silently charge the owner or users.
- Define provider quotas and usage monitoring before public beta.
- Define what happens when a quota is exhausted.
- Fail gracefully rather than allowing unbounded usage or surprise charges.
- Provider selection, deployment location, quota thresholds and alerting are still open decisions.

### 2.5 Licensing and distribution requirements

- Original MeowCord-authored source is MIT-licensed.
- The selected Slint framework route is Royalty-free Desktop, Mobile, and Web Applications License 2.0 for Slint integrated into the application.
- Before binary distribution, either expose Slint's AboutSlint widget through an accessible top-level About dialog or display the Slint attribution badge clearly on the public download page.
- Preserve all third-party licenses and notices.
- The project MIT license does not relicense LiveKit, WebRTC, Slint or any other third-party component.
- The official invitation gate protects the official beta service. It does not remove MIT rights to fork or self-host the client.

---

## 3. Status vocabulary

Use these statuses consistently in future issues, pull requests, roadmap edits and this file.

| Status | Meaning |
|---|---|
| DONE | Implementation is merged and the required validation for that task has passed. |
| IMPLEMENTED, NOT VERIFIED | Source exists, but the required build/test/manual proof has not been recorded. |
| PARTIAL | Some acceptance criteria passed; at least one required criterion remains open. |
| BLOCKED | Cannot start until a named dependency or gate is complete. |
| NOT STARTED | No implementation or evidence exists. |
| DEFERRED | Intentionally postponed. It remains open and is not considered waived. |
| HUMAN REVIEW OPEN | Evidence has been collected, but an authorized human decision is still required. |

Important distinctions:

- A source file existing does not mean its behavior is validated.
- A unit test passing does not mean a physical-device test passed.
- A dependency archive/source evidence record does not mean its license is approved.
- A PoC does not mean the production application is implemented.
- A green CI check is evidence only for the steps the workflow actually ran.
- Never mark a deferred item DONE just to make a dashboard look tidy.

---

## 4. Implemented work ledger

This section records completed work from the beginning of the project. It is intentionally included so a new contributor does not repeat completed work or mistake the current state for a blank repository.

### 4.1 Original technical validation and PoCs

| Existing ID | Work already delivered | Current status and boundary |
|---|---|---|
| P0.1 | Repository baseline, technology, platform and licensing risk evaluation | DONE. See docs/architecture/TECHNOLOGY_EVALUATION.md. |
| P0.2 | Isolated Slint + Tokio Windows UI/runtime PoC | DONE by owner-reported manual Windows 10 Enterprise acceptance on 2026-12-23. The collector report was not supplied. |
| P0.2.1 | Generation-based lifecycle protection against stale task completions after cancel/restart | DONE. |
| P0.3.1-P0.3.8 | LiveKit observability, voice-processing configuration, mute controls, disconnect handling, publish-failure cleanup and environment preflight | IMPLEMENTED and CI-validated. The twelve-case environment preflight and device enumeration were also manually tested. Real two-client audible voice remains open. |
| P0.3 | Physical Windows LiveKit acceptance | PARTIAL. Two-client room join, bidirectional audible playback, mute propagation and remaining lifecycle/device checks are open. |
| P0.4 | Combined Slint + Tokio + LiveKit Windows acceptance | BLOCKED by unfinished P0.3. |
| P0.5 | Local Windows Phase 0 acceptance collector | Tool implemented and merged. The owner-supplied 2026-12-23 report was manual; the collector-generated report was not supplied. |

Primary references:

- docs/WINDOWS_PHASE0_ACCEPTANCE.md
- poc/slint-tokio-windows/README.md
- poc/livekit-windows/README.md
- poc/livekit-windows/src/main.rs
- poc/slint-tokio-windows/src/main.rs
- poc/slint-tokio-windows/ui/main.slint

### 4.2 Dependency, native-build and provenance tooling

| Existing ID | Work already delivered | Current status and boundary |
|---|---|---|
| P0.6-P0.13 | Dependency inventory, lockfile capture, package/source evidence, native build footprint and Windows import validation | DONE as automation/evidence work. Human legal/notice review remains separate. |
| P0.14-P0.19 | Package review queue, SPDX/source review framework and native payload provenance | DONE as tooling/evidence framework. Queue rows are not legal approvals. |
| P0.20-P0.25 | WebRTC archive/member/source/linker provenance and related evidence tooling | DONE as evidence tooling. Human third-party notice review remains open. |
| P0.26-P0.75 | Fifty individually numbered incremental dependency archive/source provenance tasks | DONE for the selected/merged records. Preserve each package's exact evidence file and do not recapture an already covered package without a documented reason. |
| P0.76-P0.82 | rspolib, taffy, vtable pair, const-field-offset pair, objc-sys, SPIR-V and Skia archive/source/native evidence | DONE as engineering evidence. Applicable human package review remains open. |
| P0.84-P0.95 | from_variants, fnv, cesu8, fs2, ident_case, jni, same-file, walkdir, version_check, serde_urlencoded, unicode-vo and winapi family evidence | DONE as engineering evidence. Human review remains open where required. |
| P0.96 | Slint 1.19.1 package/source/custom-reference evidence | DONE as provenance capture. Thirteen Slint custom-reference package rows remain P1 / OPEN for human review. |
| P0.97-P0.109 | bitflags, filetime, minimal-lexical, cexpr, cgl, downcast-rs, foreign-types, foreign-types internals, plain, quick-error, rustc-hash, scoped-tls and scoped-tls-hkt evidence | DONE as package/source evidence. Human license/notice review remains open. |

The exact package evidence is preserved in the docs/P0-* evidence records and uploaded Windows workflow artifacts. The correct next action for covered records is human disposition, not another duplicate archive/source capture.

### 4.3 Project license and product decisions

| Existing ID | Work already delivered | Current status and boundary |
|---|---|---|
| P0.83 | Owner-approved MIT project license, package metadata and Slint Royalty-free 2.0 integration route | DONE as a project decision and repository metadata/evidence task. This does not close third-party package review or satisfy production Slint attribution by itself. |
| P0.111 | AboutSlint widget and Help → About meowCord route in the Slint/Tokio PoC source | Source is present in the current PoC. The historical roadmap says this change was not compiled or manually exercised at its checkpoint. Production-client attribution remains NOT COMPLETE. |
| P0.112 | Reconciled stale Slint license-route statements and retained all thirteen package rows as OPEN | Documentation task delivered. |
| P0.113 | Human-review worksheet for the thirteen Slint custom-reference package rows | Documentation task delivered. It is a reviewer worksheet, not approval. |

### 4.4 Tooling strategy and Rust SPDX validator

| Existing ID | Work already delivered | Current status and boundary |
|---|---|---|
| P0.114 | Rust-first application/tooling language strategy and gradual PowerShell consolidation gates | DONE as architecture decision. No bulk PowerShell rewrite is authorized by this strategy. |
| P0.115 | Workflow-to-script call graph, shared helper inventory and artifact contracts | DONE as static architecture inventory. See docs/architecture/TOOLING_CALLGRAPH_AND_CONTRACT_INVENTORY.md. |
| P0.116 | Frozen SPDX parser contract and twenty behavior-derived G01-G20 golden cases | DONE as specification. See docs/architecture/SPDX_VALIDATOR_RUST_PORT_SPEC.md. |
| P0.117 | Standalone Rust SPDX tooling crate placement and dependency-inventory integration design | DONE as design. See docs/architecture/SPDX_TOOLING_CRATE_INTEGRATION.md. |
| P0.118 | Full-result PowerShell golden baseline | Regression workflow passed all twenty six-field golden cases and processed the 839-row inventory in run 52470909772. This is a historical validation checkpoint, not legal approval. |
| P0.119 | No P0.119 work item was found in the inspected roadmap or repository search | UNASSIGNED / NUMBERING GAP. Do not invent a completed task or reuse this ID without an explicit decision. |
| P0.120 | Dependency-free Rust SPDX parser library and batch CLI | IMPLEMENTED. Its current unit-test/build path is covered by the latest mainline inventory workflows. |
| P0.121 | Rust CLI wired into PowerShell inventory adapter with six-field golden/parity checks | IMPLEMENTED and validated in current mainline inventory workflows. |
| P0.122 | Rust CLI framed-protocol boundary and unit tests | IMPLEMENTED and current standalone Rust test step passes. |
| P0.123 | Reusable PowerShell framed-protocol module and offline tests | IMPLEMENTED and current regression/inventory workflow tests pass. |
| P0.124 | Twelve-column inventory row mapping and CSV contract tests | IMPLEMENTED and current regression/inventory workflow tests pass. |
| P0.125 | Deterministic Markdown reporting and strict-failure policy module/tests | IMPLEMENTED and current regression/inventory workflow tests pass. |
| P0.126 | Retained PowerShell reference parser module and tests | IMPLEMENTED and current regression/inventory workflow tests pass. |
| P0.127 | Rust process lifecycle/batch adapter module and preflight tests | IMPLEMENTED and current regression/inventory workflow tests pass. |
| P0.128 | Frozen parser compatibility module and six-field comparison contract | IMPLEMENTED and current regression/inventory workflow tests pass. |
| P0.129 | SPDX validator orchestration module and thin PowerShell entrypoint | DONE, merged in PR #161. |
| P0.130 | Per-target native-signal policy for the standalone Rust tooling crate | DONE, merged in PR #161. The two application PoCs retain required native-signal checks. |
| P0.131 | Zero-length SPDX expression batch binding fix | DONE, merged in PR #161. |
| P0.132 | Parser nesting bound and Rust unit suite in both Windows inventory workflows | DONE, merged in PR #163. |
| P0.133 | Exact pinned SPDX catalogue cardinality checks before lookup-map allocation | DONE, merged in PR #164. |
| P0.134 | Reject excess unique catalogue rows before map growth | DONE, merged in PR #165. |
| P0.135 | Reject serialized SPDX catalogue inputs larger than 65,536 UTF-8 bytes before parsing | DONE, merged in PR #167. The latest mainline inventory and regression runs passed on the merge commit. |

The latest mainline regression and inventory workflows explicitly ran the PowerShell module tests, standalone Rust validator tests, release build, inventory/parity stages and queue tests. This supersedes old roadmap wording that still labels P0.120-P0.135 validation as pending.

### 4.5 Tooling migration constraint

The repository has hundreds of PowerShell scripts because much of it is a Windows package-evidence and native-build audit system. Do not treat that entire history as product runtime code.

Preserve the P0.114/P0.115 strategy:

- Rust is the target for product code and reusable cross-platform business logic.
- PowerShell remains appropriate for Windows-specific build/evidence orchestration and historical evidence reproduction.
- Keep existing artifact names, CSV schemas, package identity rules, ordering, hashes and fail-closed behavior stable.
- Any future migration must prove golden-output parity before replacing a working adapter.
- Do not perform a broad rewrite merely to reduce the PowerShell file count.

---

## 5. Phase 0: finish the physical Windows proof

**Entry condition:** the owner has access to two independent Windows clients and a valid test LiveKit endpoint with short-lived room-scoped test tokens. Do not commit credentials or paste them into GitHub artifacts, issues or this document.

### 5.1 P0.3 remaining micro-tasks

These tasks extend the existing P0.3 gate. Keep each as a separate checked item in the work tracker.

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P0.3.9 | Capture the exact main commit and Windows/Rust toolchain on each test client | Client A and B JSON/Markdown environment snapshots from the same full main SHA, with clean checkouts | PREPARED; client A/B snapshots pending |
| P0.3.10 | Build the LiveKit PoC on Windows using the locked manifest and MSVC target | Successful local release build log | NOT STARTED |
| P0.3.11 | Run the PoC device-list command on client A | Microphone and speaker detected | Previously passed on one laptop; repeat on test client |
| P0.3.12 | Run the PoC device-list command on client B | Microphone and speaker detected | NOT STARTED |
| P0.3.13 | Prepare a short-lived room-scoped token for client A | Token has only required room/participant permissions; token value is never recorded | NOT STARTED |
| P0.3.14 | Prepare a short-lived room-scoped token for client B | Same security requirements as client A | NOT STARTED |
| P0.3.15 | Start client A and join the test room | Connected state and room identity recorded without credentials | NOT STARTED |
| P0.3.16 | Start client B and join the same room | Both clients connected to the same room | NOT STARTED |
| P0.3.17 | Verify client A observes client B joining | Participant-connected event observed | NOT STARTED |
| P0.3.18 | Speak from A and confirm B hears A | Human audible-playback confirmation | NOT STARTED |
| P0.3.19 | Speak from B and confirm A hears B | Human audible-playback confirmation | NOT STARTED |
| P0.3.20 | Mute A's microphone | A reports muted and B no longer hears A | NOT STARTED |
| P0.3.21 | Unmute A's microphone | B hears A again | NOT STARTED |
| P0.3.22 | Repeat microphone mute/unmute in the opposite direction | A confirms B's mute/unmute behavior | NOT STARTED |
| P0.3.23 | Mute B's local speaker output | B stops hearing A while A's publishing state is unchanged | NOT STARTED |
| P0.3.24 | Unmute B's local speaker output | B hears A again | NOT STARTED |
| P0.3.25 | Verify local speaker unmute does not re-enable a track muted by its publisher | Publisher-muted track remains disabled | NOT STARTED |
| P0.3.26 | Quit client A normally | Room/session teardown completes and process exits cleanly | NOT STARTED |
| P0.3.27 | Confirm client B observes A leaving | Participant-disconnected event observed | NOT STARTED |
| P0.3.28 | Repeat with a server-initiated or other-client disconnect | Client exits after SDK teardown/event stream closure | NOT STARTED |
| P0.3.29 | Verify reconnecting/reconnected events do not incorrectly terminate the session | Reconnection lifecycle behaves as documented | NOT STARTED |
| P0.3.30 | Remove or switch an audio device during a controlled test | No panic or stuck audio state; record exact behavior | NOT STARTED |
| P0.3.31 | Attempt a join using a token that cannot publish microphone audio | Publication fails safely; original error remains visible; room/audio resources clean up | NOT STARTED |
| P0.3.32 | Inspect logs and generated evidence for secrets | No LIVEKIT_TOKEN, API secret or full credential value appears | NOT STARTED |
| P0.3.33 | Record acoustic observations for echo cancellation, noise suppression and gain control | Record test conditions and human observations; do not infer quality from configuration flags | NOT STARTED |
| P0.3.34 | Run the Phase 0 collector and preserve its report | Collector report attached with secrets and personal device identifiers redacted | NOT STARTED |
| P0.3.35 | Reconcile collector results with the manual two-client checks | Each required check has explicit PASS/FAIL/SKIP evidence | NOT STARTED |
| P0.3.36 | Update WINDOWS_PHASE0_ACCEPTANCE.md with the new actual test result | Commit SHA, host, steps and limitations recorded | NOT STARTED |
| P0.3.37 | Mark P0.3 complete only after every required physical criterion passes | Updated roadmap/handoff and linked evidence | BLOCKED until P0.3.15-P0.3.35 pass |

Note: the Phase 0 collector performs builds, preflight, device enumeration and interactive checks. It does not itself join a LiveKit room or prove that another person heard audio. The two-client room test must be performed separately.

#### P0.3.9 environment snapshot preparation

The preparation tooling is in `scripts/windows/Phase0AcceptanceEnvironment.psm1`, `scripts/windows/Export-Phase0AcceptanceEnvironment.ps1`, `scripts/windows/Test-Phase0AcceptanceEnvironment.ps1`, `scripts/windows/Compare-Phase0AcceptanceEnvironments.ps1`, and `scripts/windows/Test-Phase0AcceptanceEnvironmentComparison.ps1`. The exporter requires the same full expected main SHA on both clients and a clean working tree. It records Windows version/build, PowerShell, Rust/Cargo, active toolchain, installed MSVC target, Visual Studio C++ tools version when discoverable, and SHA-256 hashes of the LiveKit Cargo manifest/lockfile and repository Cargo config. It never reads LiveKit credentials or audio device identifiers.

Run separately on each physical client from the repository root:

```powershell
# Client A: resolve the commit once and record its full SHA for client B.
git fetch origin main
$mainCommit = (git rev-parse origin/main).Trim()
git checkout --detach $mainCommit
pwsh -NoProfile -File scripts/windows/Export-Phase0AcceptanceEnvironment.ps1 -ExpectedCommit $mainCommit -ClientLabel A

# Client B: paste the exact same SHA, not a newly resolved origin/main value.
$mainCommit = "<the exact 40-character SHA captured on client A>"
git checkout --detach $mainCommit
pwsh -NoProfile -File scripts/windows/Export-Phase0AcceptanceEnvironment.ps1 -ExpectedCommit $mainCommit -ClientLabel B
```

After both clients have exported their JSON snapshots, compare the exact files before starting any room test:

```powershell
pwsh -NoProfile -File scripts/windows/Compare-Phase0AcceptanceEnvironments.ps1 `
  -ClientAPath "<path to client A phase0-environment-a-*.json>" `
  -ClientBPath "<path to client B phase0-environment-b-*.json>"
```

The comparator writes JSON and Markdown reports outside the checkout. `READY` means the two recorded environments have the same full commit, clean checkouts, matching LiveKit manifest/lockfile/Cargo config hashes, the same MSVC target, and matching Rust/Cargo/rustup and detected Visual Studio toolchains. Different supported Windows builds are retained as informational differences. `REVIEW_REQUIRED` (exit code 3) means Rust/Cargo/rustup or Visual Studio toolset information differs or is unavailable. `REJECTED` (exit code 2) means a required source, clean-checkout, OS, target or build-input invariant failed.

A `READY` comparison means only that the captured build environments are sufficiently aligned for the later test. It does not prove a LiveKit connection, device availability, microphone publication, audible playback, mute propagation, acoustic quality, or lifecycle acceptance.

After both clients have exported their JSON snapshots, compare the exact files:

```powershell
pwsh -NoProfile -File scripts/windows/Compare-Phase0AcceptanceEnvironments.ps1 -ClientAPath "<client A JSON path>" -ClientBPath "<client B JSON path>"
```

The comparison report is `READY` only when both clients use the same full commit and clean checkout, matching LiveKit manifest/lockfile/Cargo config hashes, the same MSVC target, and matching Rust/Cargo/rustup plus detected Visual Studio toolchains. Different supported Windows builds are informational. `REVIEW_REQUIRED` means recorded toolchains differ or are unavailable; `REJECTED` means a required source, clean-checkout, platform, target or build-input invariant failed. A `READY` comparison is source/build-environment provenance only, not physical voice acceptance.

The Windows CI workflow runs synthetic client-pair validation tests and exports a separate `CI`-labelled Windows runner snapshot. That artifact validates the tools on the runner only. It is not either physical client manifest and does not complete P0.3.9. As physical testing is currently deferred, the client A/B snapshots remain pending; do not mark P0.3.9, P0.3, or P0.4 complete.


### 5.2 P0.4 combined UI/runtime/voice gate

Do not begin P0.4 until P0.3 has passed. The current PoCs are separate, so combined acceptance needs a small integration PoC.

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P0.4.1 | Write the minimal combined-PoC event/state contract | Document UI events, room events and allowed state transitions | BLOCKED |
| P0.4.2 | Define ownership of the Tokio runtime, LiveKit room and PlatformAudio handles | One documented lifecycle owner for each resource | BLOCKED |
| P0.4.3 | Create the smallest combined Slint + Tokio + LiveKit window | Window opens without starting a room automatically | BLOCKED |
| P0.4.4 | Move LiveKit connect/join work off the Slint event-loop thread | UI remains responsive while connecting | BLOCKED |
| P0.4.5 | Send connection results back through the Slint event loop | UI state updates only on the UI thread | BLOCKED |
| P0.4.6 | Add a visible connection state | Disconnected, connecting, connected, reconnecting and error states render correctly | BLOCKED |
| P0.4.7 | Add one UI action for joining a test room | Join action starts one owned async task and prevents duplicate joins | BLOCKED |
| P0.4.8 | Add a UI action for leaving a room | Leave action cancels/ends room work and performs cleanup | BLOCKED |
| P0.4.9 | Add UI microphone mute control | UI and actual published track state remain synchronized | BLOCKED |
| P0.4.10 | Add UI local-speaker mute control | Only local playback is affected | BLOCKED |
| P0.4.11 | Guard against stale connect/leave completion events | Older tasks cannot overwrite newer UI state | BLOCKED |
| P0.4.12 | Close the window while connecting | No detached task or leaked room/audio resource remains | BLOCKED |
| P0.4.13 | Close the window during an active call | Room, tasks, event stream and audio resources shut down cleanly | BLOCKED |
| P0.4.14 | Repeat two-client audible acceptance through the combined UI | Both directions audible and UI controls behave correctly | BLOCKED |
| P0.4.15 | Capture combined-PoC logs and manual acceptance report | Evidence excludes credentials | BLOCKED |
| P0.4.16 | Run Windows CI for the combined PoC | Format, check, test, Clippy and release build pass | BLOCKED |
| P0.4.17 | Record P0.4 result and approve the production-workspace start gate | Updated acceptance report and roadmap | BLOCKED |

### 5.3 P0.5 collector follow-through

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P0.5.1 | Run the collector on the current verified main commit | Collector command and output directory recorded | NOT STARTED |
| P0.5.2 | Inspect the generated report and all individual logs | Missing/failed/skipped steps explicitly understood | NOT STARTED |
| P0.5.3 | Attach the redacted collector report to the Phase 0 acceptance record | Report link and checksum recorded | NOT STARTED |

---

## 6. Phase 1: freeze the production design

**Entry condition:** P0.3 and P0.4 have passed. The goal is to stop building isolated experiments and agree the smallest production architecture needed for V1.

### 6.1 Close unresolved product decisions

These are design decisions, not permission to invent behavior in implementation.

| ID | Small task | Deliverable | Status |
|---|---|---|---|
| P1.0.1 | Define who is allowed to create a room | Explicit host/creator authorization rule | NOT STARTED |
| P1.0.2 | Define who is allowed to join a room | Explicit invite/participant authorization rule | NOT STARTED |
| P1.0.3 | Decide invitation-code format | Recorded format and validation rules | NOT STARTED |
| P1.0.4 | Decide invitation expiry behavior | TTL/expiry rule and user-facing error | NOT STARTED |
| P1.0.5 | Decide invitation revocation behavior | Revoke semantics and expected effect on existing participants | NOT STARTED |
| P1.0.6 | Decide invitation rotation and reuse policy | Rotation, single-use/multi-use and replay rules documented | NOT STARTED |
| P1.0.7 | Decide room ownership and host departure behavior | Explicit room lifecycle rule | NOT STARTED |
| P1.0.8 | Decide room idle timeout and maximum lifetime | Explicit limits and cleanup policy | NOT STARTED |
| P1.0.9 | Decide participant reconnect grace period | Explicit reconnect rule and room occupancy behavior | NOT STARTED |
| P1.0.10 | Decide how display names are validated | Length, empty-name, character and duplicate-name policy | NOT STARTED |
| P1.0.11 | Decide whether invitation state needs persistence | Written reason for memory-only or persistent storage | NOT STARTED |
| P1.0.12 | Decide the backend deployment provider | Provider decision with free-tier and region constraints | NOT STARTED |
| P1.0.13 | Decide LiveKit hosting arrangement | Hosted or self-managed choice and cost/operations rationale | NOT STARTED |
| P1.0.14 | Define free-tier quotas and alert thresholds | Capacity and quota worksheet | NOT STARTED |
| P1.0.15 | Define behavior when quota is exhausted | No silent billing; clear failure and recovery policy | NOT STARTED |
| P1.0.16 | Define minimum supported Windows versions and test matrix | Windows 10/11 support statement | NOT STARTED |
| P1.0.17 | Define measurable low-spec performance targets | RAM, CPU, startup and latency budgets | NOT STARTED |
| P1.0.18 | Freeze V1 feature exclusions | Explicit no-accounts/no-social/no-chat/no-public-discovery list | NOT STARTED |
| P1.0.19 | Record remaining privacy and logging decisions | Data inventory and retention statement | NOT STARTED |
| P1.0.20 | Approve a one-page V1 acceptance checklist | Owner-approved completion criteria | NOT STARTED |

### 6.2 Production workspace and architecture

| ID | Small task | Deliverable | Status |
|---|---|---|---|
| P1.1.1 | Decide Cargo workspace layout | Workspace diagram and crate ownership | NOT STARTED |
| P1.1.2 | Decide which PoC code is reusable | Explicit keep/move/rewrite list | NOT STARTED |
| P1.1.3 | Decide the production client crate boundary | Client crate responsibility document | NOT STARTED |
| P1.1.4 | Decide the voice/media adapter boundary | Voice crate responsibility document | NOT STARTED |
| P1.1.5 | Decide the backend crate boundary | API/service crate responsibility document | NOT STARTED |
| P1.1.6 | Decide whether shared request/response types need a separate crate | Short rationale and schema ownership | NOT STARTED |
| P1.1.7 | Create the production workspace skeleton | Minimal Cargo workspace builds | NOT STARTED |
| P1.1.8 | Pin the Rust edition, MSRV and direct dependency versions | Manifests and lockfile committed | NOT STARTED |
| P1.1.9 | Add a common error-handling convention | No unexplained panic paths in product boundaries | NOT STARTED |
| P1.1.10 | Add structured logging/tracing configuration | Redaction policy for credentials and identifiers | NOT STARTED |
| P1.1.11 | Add configuration loading for development and production | Typed config with validation and no embedded secrets | NOT STARTED |
| P1.1.12 | Add a minimal build/test/format/Clippy CI workflow for the production workspace | Required Windows checks pass | NOT STARTED |
| P1.1.13 | Add path filters for production workspace changes | The correct workflow runs when each crate changes | NOT STARTED |
| P1.1.14 | Add a documented local developer build command | Reproducible Windows build instructions | NOT STARTED |

---

## 7. Phase 2: build the production desktop client

### 7.1 Application shell

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P1.2.1 | Create the production Slint application window | Native window opens | NOT STARTED |
| P1.2.2 | Set the application title, icon and window sizing rules | Window presentation is consistent | NOT STARTED |
| P1.2.3 | Add the primary disconnected screen | User sees the initial join/room action | NOT STARTED |
| P1.2.4 | Add the connecting screen/state | Progress and cancel/timeout state are visible | NOT STARTED |
| P1.2.5 | Add the connected-room screen | Room identity and call controls are visible | NOT STARTED |
| P1.2.6 | Add the reconnecting screen/state | Connection interruption is clear and not mistaken for a successful call | NOT STARTED |
| P1.2.7 | Add the fatal/non-retryable error state | User receives a safe actionable message | NOT STARTED |
| P1.2.8 | Add a top-level Help/About route | About view is reachable from the main window | NOT STARTED |
| P1.2.9 | Carry AboutSlint into the production About view | Slint attribution surface is accessible | NOT STARTED |
| P1.2.10 | Add a Settings view | Settings opens and closes without losing current room state | NOT STARTED |
| P1.2.11 | Add keyboard navigation and focus behavior | Core controls are keyboard accessible | NOT STARTED |
| P1.2.12 | Add accessibility labels to core controls | Labels are available to supported accessibility tooling | NOT STARTED |

### 7.2 Guest identity and local preferences

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P1.2.13 | Add a guest display-name input | Name can be entered without account creation | NOT STARTED |
| P1.2.14 | Validate display-name input against P1.0.10 | Invalid values are rejected clearly | NOT STARTED |
| P1.2.15 | Persist the display name locally | Restart restores the local preference | NOT STARTED |
| P1.2.16 | Store microphone preference locally | Selected device preference survives restart where available | NOT STARTED |
| P1.2.17 | Store speaker preference locally | Selected device preference survives restart where available | NOT STARTED |
| P1.2.18 | Handle a previously selected device that no longer exists | App falls back safely and explains the state | NOT STARTED |
| P1.2.19 | Confirm no account/profile/social data is created | Inspection shows V1 has no account/social implementation | NOT STARTED |

### 7.3 Room and participant interface

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P1.2.20 | Add room code/invitation entry UI | Input is validated locally before request | NOT STARTED |
| P1.2.21 | Add create-room UI for authorized users | Room-creation action is explicit | NOT STARTED |
| P1.2.22 | Add join-room UI | Join action handles pending, success and error states | NOT STARTED |
| P1.2.23 | Add a participant list component | Current room participants render | NOT STARTED |
| P1.2.24 | Enforce UI display for a maximum of four participants | Fifth participant is never presented as accepted | NOT STARTED |
| P1.2.25 | Show the current local participant distinctly | Local identity is obvious | NOT STARTED |
| P1.2.26 | Add microphone mute button | Button state matches the real local track state | NOT STARTED |
| P1.2.27 | Add local speaker mute button | Button state matches local playback state | NOT STARTED |
| P1.2.28 | Add leave-room button | User can leave intentionally | NOT STARTED |
| P1.2.29 | Add network/reconnection status indicator | User can distinguish connected from reconnecting | NOT STARTED |
| P1.2.30 | Add a device-selection control | User can select an available microphone and speaker | NOT STARTED |

---

## 8. Phase 3: integrate LiveKit into the production client

This phase moves the proven LiveKit behavior into a production-owned adapter. Avoid copying the console loop directly into UI callbacks.

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P1.3.1 | Define the voice adapter public interface | UI depends on a small typed interface, not SDK internals | NOT STARTED |
| P1.3.2 | Define the room/track event model | Participant, connection, mute and track events are represented | NOT STARTED |
| P1.3.3 | Initialize PlatformAudio in the production lifecycle | Audio is initialized once and has one clear owner | NOT STARTED |
| P1.3.4 | Configure AEC, NS and AGC through the production adapter | Configuration is observable and errors are surfaced | NOT STARTED |
| P1.3.5 | Enumerate recording devices | Device list is available to Settings | NOT STARTED |
| P1.3.6 | Enumerate playout devices | Device list is available to Settings | NOT STARTED |
| P1.3.7 | Apply microphone selection | Selected microphone is used for capture | NOT STARTED |
| P1.3.8 | Apply speaker selection | Selected speaker is used for playback | NOT STARTED |
| P1.3.9 | Connect to LiveKit using a backend-issued URL/token | No API secret exists in the client | NOT STARTED |
| P1.3.10 | Publish the local microphone track | Authorized participant publishes audio | NOT STARTED |
| P1.3.11 | Subscribe to remote audio tracks | Remote audio is received | NOT STARTED |
| P1.3.12 | Route remote playback through the selected PlatformAudio path | No accidental duplicate playback path | NOT STARTED |
| P1.3.13 | Synchronize local mute state with the UI | UI and audio track cannot silently diverge | NOT STARTED |
| P1.3.14 | Synchronize local speaker mute state with remote track playback | Local mute never changes other participants' publication state | NOT STARTED |
| P1.3.15 | Process participant join/leave events | Participant list remains current | NOT STARTED |
| P1.3.16 | Process publisher mute/unmute events | Publisher-muted remote tracks remain muted | NOT STARTED |
| P1.3.17 | Implement reconnect state handling | Reconnect is non-terminal unless SDK reports disconnection | NOT STARTED |
| P1.3.18 | Implement intentional leave | Room closes and tasks stop | NOT STARTED |
| P1.3.19 | Implement server-initiated disconnect cleanup | Event dispatcher and audio handles are released in the right order | NOT STARTED |
| P1.3.20 | Implement application-close-during-call cleanup | No worker/task/audio resource remains after close | NOT STARTED |
| P1.3.21 | Add duplicate-join protection | Repeated clicks cannot create parallel room sessions | NOT STARTED |
| P1.3.22 | Add cancellation/stale-result protection around room operations | Old results cannot replace the current room state | NOT STARTED |
| P1.3.23 | Add safe error mapping for token, network, permission and device failures | Internal secrets and raw credentials are never shown | NOT STARTED |
| P1.3.24 | Add voice adapter unit tests with controllable fakes | State transitions and cleanup rules have deterministic tests | NOT STARTED |

---

## 9. Phase 4: implement the official backend

The desktop client must not mint its own privileged LiveKit tokens. The official beta authorization boundary belongs on the server.

### 9.1 Backend foundation

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P1.4.1 | Create the Axum/Tokio backend package | Backend builds independently | NOT STARTED |
| P1.4.2 | Add typed server configuration | Required settings are validated at startup | NOT STARTED |
| P1.4.3 | Load LiveKit API key/secret only from server-side secret configuration | Secret is absent from client and source | NOT STARTED |
| P1.4.4 | Add a health endpoint | Health response contains no secrets | NOT STARTED |
| P1.4.5 | Add structured server logs with secret redaction | Token/key values are never emitted | NOT STARTED |
| P1.4.6 | Add request ID/correlation ID handling | One request can be traced without logging sensitive input | NOT STARTED |
| P1.4.7 | Define versioned API request/response types | Contract is documented and tested | NOT STARTED |
| P1.4.8 | Add API error response shape | Errors are stable and do not reveal internal secrets | NOT STARTED |

### 9.2 Invitation authorization

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P1.4.9 | Implement invitation input validation | Input follows the owner-approved format | NOT STARTED |
| P1.4.10 | Implement invitation expiry check | Expired invitations are rejected | NOT STARTED |
| P1.4.11 | Implement invitation revocation check | Revoked invitations are rejected | NOT STARTED |
| P1.4.12 | Implement invitation usage/reuse policy | Reuse follows P1.0.6 exactly | NOT STARTED |
| P1.4.13 | Add rate limiting to invitation validation | Repeated attempts are bounded | NOT STARTED |
| P1.4.14 | Add tests for invalid, expired, revoked and overused invitations | Each case returns the intended result | NOT STARTED |
| P1.4.15 | Decide and implement invitation storage | Storage matches the approved P1.0.11 decision | NOT STARTED |

### 9.3 Room coordination and LiveKit token issuance

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P1.4.16 | Implement authorized room creation | Unauthorized creation is rejected | NOT STARTED |
| P1.4.17 | Generate an unguessable room identity | Room identity is not derived from a user-controlled predictable value | NOT STARTED |
| P1.4.18 | Implement authorized room join | Invitation/participant authorization occurs before token issuance | NOT STARTED |
| P1.4.19 | Enforce the four-participant maximum on the server | A fifth participant cannot receive an accepted join | NOT STARTED |
| P1.4.20 | Generate a temporary participant identity | No permanent account is required | NOT STARTED |
| P1.4.21 | Generate a short-lived room-scoped LiveKit token | Token cannot be used outside its intended room/scope | NOT STARTED |
| P1.4.22 | Restrict token permissions to V1 requirements | Participant receives only required publish/subscribe permissions | NOT STARTED |
| P1.4.23 | Return only the required connection data to the client | API key/secret is never returned | NOT STARTED |
| P1.4.24 | Implement room/participant cleanup on leave or expiry | Stale room state is removed | NOT STARTED |
| P1.4.25 | Implement reconnect behavior using the approved grace period | Reconnect does not accidentally bypass room capacity or authorization | NOT STARTED |
| P1.4.26 | Add tests for room creation/join authorization | Allowed and denied paths are covered | NOT STARTED |
| P1.4.27 | Add tests for participant limit and concurrent joins | Capacity cannot be exceeded by simultaneous requests | NOT STARTED |
| P1.4.28 | Add tests for token expiry and permission scope | Expired/over-scoped tokens are rejected by tests | NOT STARTED |
| P1.4.29 | Add backend integration tests against a controlled LiveKit service | Token issuance and room behavior are verified end-to-end | NOT STARTED |

---

## 10. Phase 5: integrate client and backend

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P1.5.1 | Add a typed backend API client to the desktop application | UI does not construct raw HTTP requests ad hoc | NOT STARTED |
| P1.5.2 | Add a backend health/connectivity check | Offline service is reported clearly | NOT STARTED |
| P1.5.3 | Connect room-creation UI to the backend | Authorized creation returns room details | NOT STARTED |
| P1.5.4 | Connect invitation/join UI to backend validation | Invalid invitation never reaches LiveKit token connect | NOT STARTED |
| P1.5.5 | Pass only the short-lived LiveKit token to the voice adapter | API secret remains server-only | NOT STARTED |
| P1.5.6 | Map backend invitation errors to user-facing UI | Expired, revoked, invalid and rate-limited cases are clear | NOT STARTED |
| P1.5.7 | Map LiveKit connection errors to user-facing UI | Network/auth/device errors are distinguished | NOT STARTED |
| P1.5.8 | Add client request cancellation for a window/room close | In-flight join request cannot revive a closed UI | NOT STARTED |
| P1.5.9 | Test one user creating and joining a room | Full client/backend/media path works | NOT STARTED |
| P1.5.10 | Test two users joining the same room | Both see current participant state | NOT STARTED |
| P1.5.11 | Test three participants | All participants can publish/receive as permitted | NOT STARTED |
| P1.5.12 | Test four participants | Maximum supported V1 capacity works | NOT STARTED |
| P1.5.13 | Test a fifth participant | Server rejects the extra participant safely | NOT STARTED |
| P1.5.14 | Test an unauthorized user | No room join or token is issued | NOT STARTED |
| P1.5.15 | Test expired/revoked invitation | Join is rejected with the correct user-facing result | NOT STARTED |

---

## 11. Phase 6: security, privacy, reliability and operations

### 11.1 Security and privacy

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P1.6.1 | Write a concise threat model for room creation/join/token issuance | Trust boundaries and abuse cases documented | NOT STARTED |
| P1.6.2 | Check repository history and current source for committed secrets | No live API secret or token in repository | NOT STARTED |
| P1.6.3 | Check client binary/configuration for server-side LiveKit secret material | Client cannot mint privileged tokens | NOT STARTED |
| P1.6.4 | Verify tokens are short-lived and room-scoped | Automated token claims/grant test | NOT STARTED |
| P1.6.5 | Verify room authorization happens before token generation | Unauthorized flow test fails closed | NOT STARTED |
| P1.6.6 | Verify participant limit under concurrent join requests | Race test cannot exceed four | NOT STARTED |
| P1.6.7 | Verify logs redact tokens, keys and invitation secrets | Automated/synthetic redaction test | NOT STARTED |
| P1.6.8 | Document what data is stored and for how long | Privacy/data inventory | NOT STARTED |
| P1.6.9 | Document local preference storage | Preference paths and delete/reset behavior documented | NOT STARTED |
| P1.6.10 | Add a user-facing privacy notice before beta | Notice reflects actual data handling | NOT STARTED |

### 11.2 Reliability and operations

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P1.6.11 | Add backend startup validation for missing config | Service refuses unsafe partial startup | NOT STARTED |
| P1.6.12 | Add bounded request timeouts | Requests cannot hang indefinitely | NOT STARTED |
| P1.6.13 | Add bounded retry/backoff where safe | Retries do not duplicate room creation or token issuance | NOT STARTED |
| P1.6.14 | Add room expiration/cleanup job or lifecycle hook | Idle rooms are released | NOT STARTED |
| P1.6.15 | Add service health/readiness checks | Deployment can distinguish healthy and ready | NOT STARTED |
| P1.6.16 | Add quota/usage monitoring | Approaching limits creates an alert | NOT STARTED |
| P1.6.17 | Add quota-exhaustion behavior | No automatic paid plan upgrade; user gets a clear failure | NOT STARTED |
| P1.6.18 | Add backend deployment secret configuration | Secrets are injected by deployment environment | NOT STARTED |
| P1.6.19 | Add deployment rollback procedure | Previous known-good backend can be restored | NOT STARTED |
| P1.6.20 | Run a controlled failure drill | Backend unavailable, LiveKit unavailable and quota exhausted behave safely | NOT STARTED |

---

## 12. Phase 7: measurable performance and compatibility

Do not market the client as lightweight based only on the choice of Rust. Measure the application that actually ships.

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P1.7.1 | Define minimum test hardware | CPU, RAM, storage and Windows versions recorded | NOT STARTED |
| P1.7.2 | Approve idle RAM budget | Numerical target and measurement method | NOT STARTED |
| P1.7.3 | Approve active-call RAM budget | Numerical target and measurement method | NOT STARTED |
| P1.7.4 | Approve idle CPU budget | Numerical target and measurement method | NOT STARTED |
| P1.7.5 | Approve active-call CPU budget | Numerical target and measurement method | NOT STARTED |
| P1.7.6 | Approve startup-time budget | Numerical target and measurement method | NOT STARTED |
| P1.7.7 | Approve audio latency/jitter acceptance method | Repeatable measurement procedure | NOT STARTED |
| P1.7.8 | Add a reproducible benchmark script or procedure | Same test can be repeated on each release candidate | NOT STARTED |
| P1.7.9 | Measure idle application | Windows 10 and Windows 11 results | NOT STARTED |
| P1.7.10 | Measure a two-person call | CPU/RAM/latency evidence | NOT STARTED |
| P1.7.11 | Measure a four-person call | CPU/RAM/latency evidence | NOT STARTED |
| P1.7.12 | Measure startup and shutdown | Time and cleanup results recorded | NOT STARTED |
| P1.7.13 | Test common audio-device changes | Device loss/reconnect behavior recorded | NOT STARTED |
| P1.7.14 | Test network interruption and recovery | Reconnection behavior recorded | NOT STARTED |
| P1.7.15 | Optimize only measured bottlenecks | Before/after benchmark attached to each optimization | NOT STARTED |

---

## 13. Phase 8: testing and release readiness

This phase is an explicit quality gate, not a last-minute checkbox collection.

### 13.1 Automated tests

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P1.8.1 | Add unit tests for client state transitions | State machine edge cases pass | NOT STARTED |
| P1.8.2 | Add unit tests for room/participant limits | Boundary tests pass | NOT STARTED |
| P1.8.3 | Add unit tests for invitation validation | Invalid/expired/revoked tests pass | NOT STARTED |
| P1.8.4 | Add unit tests for token grants | Only approved permissions appear | NOT STARTED |
| P1.8.5 | Add tests for task cancellation and stale UI results | No stale state update | NOT STARTED |
| P1.8.6 | Add tests for room teardown on each exit path | Cleanup paths pass | NOT STARTED |
| P1.8.7 | Add integration test for backend-to-LiveKit token flow | Token issued and accepted within scope | NOT STARTED |
| P1.8.8 | Add integration test for two-client room behavior where feasible | Join/publish/subscribe/leave contract passes | NOT STARTED |
| P1.8.9 | Add Windows CI for production client and backend | Format, check, test, Clippy and release builds pass | NOT STARTED |
| P1.8.10 | Add workflow YAML/actionlint checks for new workflows | Workflow definitions validate | NOT STARTED |
| P1.8.11 | Add dependency and native binary inventory to release candidate | Actual shipped payload is inventoried | NOT STARTED |

### 13.2 Human Windows acceptance

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P1.8.12 | Install release candidate on clean Windows 10 test machine | Install and first launch pass | NOT STARTED |
| P1.8.13 | Install release candidate on clean Windows 11 test machine | Install and first launch pass | NOT STARTED |
| P1.8.14 | Complete guest display-name flow | No account required | NOT STARTED |
| P1.8.15 | Complete invitation room creation | Authorized user succeeds | NOT STARTED |
| P1.8.16 | Complete invitation room joining | Authorized participant succeeds | NOT STARTED |
| P1.8.17 | Complete two-person call | Audible, bidirectional and stable | NOT STARTED |
| P1.8.18 | Complete three-person call | All three can hear/publish as designed | NOT STARTED |
| P1.8.19 | Complete four-person call | Maximum supported room works | NOT STARTED |
| P1.8.20 | Verify fifth-person rejection | Server-side limit works | NOT STARTED |
| P1.8.21 | Verify microphone mute/unmute | Remote participants hear the correct state | NOT STARTED |
| P1.8.22 | Verify local speaker mute/unmute | Only local playback changes | NOT STARTED |
| P1.8.23 | Verify device selection | Selected devices carry audio correctly | NOT STARTED |
| P1.8.24 | Verify disconnect/reconnect | Session state and cleanup are correct | NOT STARTED |
| P1.8.25 | Verify close during active call | App exits and releases resources | NOT STARTED |
| P1.8.26 | Verify invitation denied/expired/revoked cases | No unauthorized token or room entry | NOT STARTED |
| P1.8.27 | Verify operation with backend unavailable | Clear safe failure | NOT STARTED |
| P1.8.28 | Verify quota exhausted behavior | No hidden charges; clear failure | NOT STARTED |
| P1.8.29 | Review crash/error logs | No secrets or unintended personal data | NOT STARTED |
| P1.8.30 | Approve release-candidate acceptance record | All mandatory tests pass or have an explicit owner-approved exception | NOT STARTED |

---

## 14. Phase 9: licensing, packaging and public beta

### 14.1 Third-party license and notice review

The last explicit human-review index snapshot inspected was dated 2026-12-27. It recorded 839 OPEN rows: 45 P1, 88 P2 and 706 P3. The latest dependency inventory workflow subsequently passed on 2026-12-30, but its artifact should be refreshed and reconciled before quoting those counts as the current queue.

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P1.9.1 | Download and inspect the latest mainline inventory artifact | Latest queue CSV and artifact digest captured | NOT STARTED |
| P1.9.2 | Reconcile latest inventory row counts with the P1 review index | Updated count and snapshot commit recorded | NOT STARTED |
| P1.9.3 | Assign an authorized human reviewer for the P1 tranche | Reviewer and scope recorded | NOT STARTED |
| P1.9.4 | Review the first P1 legacy-separator package row | Exact grant/notice evidence and rationale recorded | HUMAN REVIEW OPEN |
| P1.9.5 | Review each remaining P1 legacy-separator package row | One disposition per package row | HUMAN REVIEW OPEN |
| P1.9.6 | Review the four P1 rows with no package-local license candidates | Package archive versus upstream-source boundary understood | HUMAN REVIEW OPEN |
| P1.9.7 | Review the thirteen Slint custom-reference rows | Actual Slint 1.19.1 terms and package evidence reviewed individually | HUMAN REVIEW OPEN |
| P1.9.8 | Review LiveKit/WebRTC native notices and redistribution scope | Actual shipped native payload and notice obligations recorded | HUMAN REVIEW OPEN |
| P1.9.9 | Review remaining P2/P3 records according to the shipped dependency closure | Actual release dependency set and notices approved | NOT STARTED |
| P1.9.10 | Generate a release third-party notices bundle | Notices correspond to actual distributed binaries | NOT STARTED |
| P1.9.11 | Verify AboutSlint in the production binary | About dialog is accessible in the shipped application | NOT STARTED |
| P1.9.12 | Verify public download page attribution as an alternative if the About route is not used | Badge is clearly visible on the binary download page | NOT STARTED |
| P1.9.13 | Run a final license/notice review against the release artifact | No unresolved release-blocking review remains | NOT STARTED |

Do not change legacy slash-separated Cargo license strings to AND/OR automatically. SPDX syntax validation does not establish legal meaning or compatibility. Do not close a review queue row from automated provenance alone.

### 14.2 Windows packaging

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P1.9.14 | Select the Windows packaging format | Installer/package decision documented | NOT STARTED |
| P1.9.15 | Define install location and per-user/per-machine behavior | Installation behavior documented | NOT STARTED |
| P1.9.16 | Build the first installable package | Package installs on clean Windows machine | NOT STARTED |
| P1.9.17 | Add application icon and publisher metadata | Installed application identity is correct | NOT STARTED |
| P1.9.18 | Verify required DLL/native payload inclusion | No missing runtime dependency on clean machine | NOT STARTED |
| P1.9.19 | Verify uninstall behavior | App and owned files are removed correctly | NOT STARTED |
| P1.9.20 | Decide whether code signing is required for beta | Signed/unsigned distribution choice documented | NOT STARTED |
| P1.9.21 | Add signing if selected | Signature verifies on the release artifact | NOT STARTED |
| P1.9.22 | Define update/version policy | Upgrade and rollback behavior documented | NOT STARTED |
| P1.9.23 | Produce a reproducible release artifact | Build inputs, version and checksums are recorded | NOT STARTED |
| P1.9.24 | Generate a release checksum and verify it after download | Downloaded file hash matches published checksum | NOT STARTED |

### 14.3 Public website and invitation-only beta

| ID | Small task | Acceptance evidence | Status |
|---|---|---|---|
| P1.9.25 | Define the minimum public website pages | Page list matches approved public distribution scope | NOT STARTED |
| P1.9.26 | Create the project/download page | Public source and public release links are visible | NOT STARTED |
| P1.9.27 | Publish product requirements and supported OS statement | Claims match tested behavior | NOT STARTED |
| P1.9.28 | Publish privacy and third-party notice information | Content matches the actual application/data flow | NOT STARTED |
| P1.9.29 | Explain that official beta rooms require invitations | Access policy is explicit | NOT STARTED |
| P1.9.30 | Prepare a small tester onboarding procedure | Testers know how to install, obtain authorization and report issues | NOT STARTED |
| P1.9.31 | Prepare a bug report template | Includes app version, OS, reproduction steps and redacted logs | NOT STARTED |
| P1.9.32 | Invite the first controlled beta group | Invitations are issued using the approved policy | NOT STARTED |
| P1.9.33 | Monitor service quotas during the beta | Usage and warning thresholds are observed | NOT STARTED |
| P1.9.34 | Triage tester feedback into small independent tasks | Each issue has reproduction and acceptance criteria | NOT STARTED |
| P1.9.35 | Publish the first public GitHub Release | Release notes, binary, checksum and notices are available | NOT STARTED |
| P1.9.36 | Verify public source, download and invitation policy independently | Public download works; official room access remains gated | NOT STARTED |

---

## 15. Phase 10: post-beta stabilization

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P1.10.1 | Review beta crash reports | Reproducible crash list | NOT STARTED |
| P1.10.2 | Review call connection failures | Categorized failure list | NOT STARTED |
| P1.10.3 | Review audio-device failures | Categorized device issue list | NOT STARTED |
| P1.10.4 | Review measured performance against targets | Pass/fail by test machine | NOT STARTED |
| P1.10.5 | Fix the highest-impact confirmed reliability issue | One issue, one regression test | NOT STARTED |
| P1.10.6 | Repeat the affected acceptance test after each fix | Regression evidence attached | NOT STARTED |
| P1.10.7 | Re-run the complete release-candidate checklist | All release gates pass | NOT STARTED |
| P1.10.8 | Approve V1 release | Explicit owner approval and release record | NOT STARTED |

V1 is complete only when the production client, official backend, authorization, real two-to-four-person voice rooms, release packaging, operational limits, required notices and user-facing distribution are all in place and accepted.

---

## 16. Phase 11: mobile, only after Windows V1 is stable

Android and iOS are future work, not a reason to complicate the first Windows release.

Do not begin mobile implementation until Windows V1 is released and its reliability is demonstrated.

| ID | Small task | Deliverable / acceptance | Status |
|---|---|---|---|
| P2.1 | Reassess Android/iOS product requirements | Mobile-specific scope approved | NOT STARTED |
| P2.2 | Reassess Slint and LiveKit platform support at current pinned versions | Current vendor/platform evidence captured | NOT STARTED |
| P2.3 | Define mobile audio permissions and privacy behavior | Permission flows documented | NOT STARTED |
| P2.4 | Define background audio and interruption behavior | Platform lifecycle rules documented | NOT STARTED |
| P2.5 | Define mobile device-selection behavior | Platform-specific audio UX documented | NOT STARTED |
| P2.6 | Create Android build proof | Build and package on supported Android target | NOT STARTED |
| P2.7 | Test Android microphone/playback | Real-device manual evidence | NOT STARTED |
| P2.8 | Create iOS build proof | Build and package on supported iOS target | NOT STARTED |
| P2.9 | Test iOS microphone/playback | Real-device manual evidence | NOT STARTED |
| P2.10 | Decide mobile release sequencing | Owner-approved roadmap update | NOT STARTED |

---

## 17. Dependency order and milestone gates

The work can be parallelized only where the dependencies allow it. Do not bypass the acceptance gates.

1. **Gate A — PoC proof:** P0.3 physical voice acceptance must pass.
2. **Gate B — combined UI proof:** P0.4 combined Slint/Tokio/LiveKit acceptance must pass.
3. **Gate C — production design:** P1.0 decisions and V1 acceptance checklist are approved.
4. **Gate D — production foundation:** P1.1 workspace, crate boundaries, config, errors, logging and CI exist.
5. **Gate E — usable desktop client:** P1.2 screens and P1.3 voice integration work together.
6. **Gate F — official service:** P1.4 backend enforces invitations, room capacity and short-lived token permissions.
7. **Gate G — end-to-end V1:** P1.5 connects the client to the official backend and supports two, three and four participants.
8. **Gate H — reliability:** P1.6 security/privacy/operations and P1.7 performance checks meet agreed targets.
9. **Gate I — release readiness:** P1.8 automated/manual acceptance and P1.9 licensing/notices/packaging are complete.
10. **Gate J — public beta/V1:** P1.9 public distribution, invitation flow and first release are verified.
11. **Gate K — mobile:** P2 starts only after Windows V1 stability.

The backend and desktop UI can be developed in parallel after the API contract and authorization decisions are frozen. Their integration must wait for the agreed contract.

---

## 18. Definition of done for every small chunk

Every new work item should be small enough to review and validate without bundling unrelated features.

A task is DONE only when:

1. It has one clearly stated behavior or artifact.
2. Its dependencies are named.
3. Its acceptance criteria can be checked.
4. The smallest relevant implementation is committed.
5. Unit/integration tests are added where the behavior can be automated.
6. Required formatting, build, test and Clippy checks pass.
7. Relevant Windows-specific checks pass for Windows behavior.
8. Manual acceptance is recorded where hardware, sound, GUI interaction or human observation is necessary.
9. Logs and artifacts contain no credentials or secrets.
10. Documentation and this handoff are updated if the task changes project status.
11. The PR passes exact-head MergeGuard checks and is merged to main.
12. The status is updated from evidence, not optimism.

Recommended issue/PR scope:

- One task ID or a tightly coupled pair only.
- One primary behavior change.
- One regression test or one clear manual acceptance step.
- Avoid mixing product implementation with unrelated dependency-evidence work.
- Avoid large refactors without a measured or correctness-based reason.

### Branch and PR practice

- Use a short-lived branch named for the task, such as docs/p1-0-invitation-policy or feat/p1-3-voice-adapter.
- Make one focused commit where practical.
- Open a PR against main.
- Let the repository's required Windows workflows run.
- Confirm checks are for the exact PR head.
- Do not merge while checks are pending or failed.
- Record the merged commit and resulting validation evidence.
- Do not claim that a workflow tested code outside its path filters.

---

## 19. Current blockers and open decisions

| Item | Why it matters | Next action |
|---|---|---|
| P0.3 physical two-client voice | Cannot prove the core product works without it | Run the physical checklist in section 5.1 |
| P0.4 combined UI/runtime/voice | Production workspace gate remains closed | Complete P0.3 first, then section 5.2 |
| No production backend | Official invitation and token security are absent | Complete P1.0 backend decisions, then Phase 4 |
| No integrated desktop app | Current UI and voice PoCs are separate | Complete P0.4, then Phases 1-3 |
| Invitation lifecycle unspecified | Expiry/revocation/reuse semantics affect security and persistence | Complete P1.0.3-P1.0.6 |
| Provider and quota decisions open | Free-tier-first requirement cannot be operated without limits | Complete P1.0.12-P1.0.15 |
| No measured performance targets | Lightweight claim cannot yet be verified | Complete P1.0.17 and Phase 7 |
| Third-party human review open | Evidence automation is not legal/notice approval | Refresh queue and complete Phase 9.1 |
| Production Slint attribution not proven | Distribution gate remains open | Carry AboutSlint to production and verify release artifact |
| No releases/website | Public distribution target is not implemented | Complete Phase 9.3 |

### Documentation consistency issue

The old ROADMAP.md and docs/DEVELOPMENT_HANDOFF.md contain stale mainline checkpoint wording that predates PR #167. They still describe older main commit ec308958 and P0.135 as pending. The actual GitHub main branch is 021a03bf and PR #171 is merged; PR #170 is the latest merged implementation task, with PRs #167 and #169 also part of the merged implementation history. This handoff reflects the live GitHub state inspected on 2027-01-01. Reconcile the historical documents in a separate small documentation task; do not let an old checkpoint override current GitHub state.

### P0.119 numbering gap

The inspected roadmap jumps from P0.118 to P0.120. No P0.119 definition was found in the inspected documentation or repository search. Keep the gap visible. Do not assign it a made-up implementation or mark it complete.

### Dependency-review snapshot caveat

The P1 review index inspected here is dated 2026-12-27 and records 839 OPEN rows: 45 P1, 88 P2 and 706 P3. The mainline inventory workflow passed again on 2026-12-30. Refresh and reconcile the newest artifact before treating those counts as current.

---

## 20. Source documents and where to look

This handoff summarizes the project decisions and task order. The following documents remain the detailed evidence/source for their respective areas.

| Document | Purpose |
|---|---|
| README.md | Public project description, scope and license summary |
| ROADMAP.md | Historical P0 implementation roadmap and prior task evidence |
| docs/DEVELOPMENT_HANDOFF.md | Historical development notes and previous session checkpoints |
| docs/PRODUCT_AND_DISTRIBUTION_DECISIONS.md | Owner-approved V1 product, invitation, cost and licensing decisions |
| docs/WINDOWS_PHASE0_ACCEPTANCE.md | Physical Windows P0.2/P0.3 acceptance procedure and recorded manual results |
| docs/TESTING_RESUMPTION_CHECKPOINT.md | Historical testing-deferral/resumption decisions and P0.118-P0.131 validation context |
| docs/architecture/TECHNOLOGY_EVALUATION.md | Slint, Tokio, LiveKit, Axum and Windows technology evaluation |
| docs/architecture/TOOLING_LANGUAGE_STRATEGY.md | Rust-first strategy and PowerShell migration boundaries |
| docs/architecture/TOOLING_CALLGRAPH_AND_CONTRACT_INVENTORY.md | Existing workflow/script graph and artifact contracts |
| docs/architecture/SPDX_VALIDATOR_RUST_PORT_SPEC.md | SPDX grammar, golden cases and six-field result contract |
| docs/architecture/SPDX_TOOLING_CRATE_INTEGRATION.md | Rust validator crate and Windows inventory integration design |
| docs/P1_HUMAN_LICENSE_REVIEW_INDEX.md | Third-party human license-review queue and evidence links |
| docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md | MIT project license and Slint distribution decision |
| poc/livekit-windows/README.md | LiveKit PoC build, credentials and manual audio test procedure |
| poc/slint-tokio-windows/README.md | Slint + Tokio PoC build and manual UI acceptance procedure |

---

## 21. Next-session starting instructions

A new contributor or future session should do this, in order:

1. Read this file first.
2. Read docs/PRODUCT_AND_DISTRIBUTION_DECISIONS.md to preserve the approved scope.
3. Read docs/WINDOWS_PHASE0_ACCEPTANCE.md and poc/livekit-windows/README.md.
4. Verify the live main branch and latest CI again before editing.
5. P0.3.9's capture and comparison tooling is prepared. When the physical-test deferral is lifted, capture client A and B manifests against the same full main SHA, compare them with `Compare-Phase0AcceptanceEnvironments.ps1`, and resolve any `REVIEW_REQUIRED` result before proceeding to P0.3.10. A CI snapshot does not complete this item.
6. Do not start P0.4 until P0.3 has physical evidence.
7. Do not start the production workspace until P0.4 passes.
8. Work one small task ID at a time; update this handoff only when evidence changes a status.

**The next unfinished product task remains P0.3.9: capture matching client A/B environment manifests against one recorded main commit. The exporter and CI validation path are prepared; the real client snapshots remain pending while physical testing is deferred.**

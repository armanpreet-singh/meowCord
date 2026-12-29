# P0.115: Tooling Call Graph and Artifact Contract Inventory

**Status:** Static inventory complete; no tooling code or workflow changed.  
**Snapshot basis:** P0.114 source/tooling snapshot at commit `71981b4ea29f85c86e438baf4e794c457ec2a622`, whose PowerShell/Rust/workflow counts are unchanged from the P0.113 source audit.  
**Purpose:** Map workflow callers, PowerShell entrypoints, shared helpers, artifact contracts, and a safe first Rust migration candidate.

## 1. Executive findings

The PowerShell-heavy repository is mostly a historical evidence and Windows validation system, not application runtime code. The current tooling graph has four distinct layers:

1. **GitHub Actions workflows** select the runner, establish the environment, invoke scripts/commands, and upload artifacts.
2. **PowerShell entrypoints** collect package/source evidence, run checks, invoke Cargo/native Windows tools, and orchestrate physical acceptance.
3. **Shared helpers and pipeline scripts** provide pinned Git reads, inventory generation, SPDX expression validation, queue generation, and native-binary inspection.
4. **Rust PoCs** are built/tested by their own workflows; PowerShell is currently an adapter/evidence layer around them.

At the audited source snapshot:
- 384 PowerShell `.ps1` files (383 under `scripts/windows/`, one under `poc/livekit-windows/scripts/`).
- 3 Rust `.rs` files (two PoC application entrypoints and one Slint build script).
- 1 PowerShell `.psm1` module: `scripts/windows/PinnedGitSourceEvidence.psm1`.
- 28 GitHub Actions workflow YAML files.
- PowerShell entrypoint filename counts: 167 `Export-*`, 177 `Test-*`, 36 `Invoke-*`, and four other names.
- 364 PowerShell filenames contain `Evidence`.

These counts describe files and naming conventions, not lines of code, complexity, or an exact duplicate-code count.

## 2. Top-level call graph

```text
GitHub Actions
  |
  +-- Dependency License Inventory workflow
  |     |
  |     +-- Invoke-<package>Evidence.ps1 (historical package runners)
  |     |      +-- Export-<package>ArchiveEvidence.ps1
  |     |      +-- Export-<package>SourceEvidence.ps1
  |     |      |      +-- PinnedGitSourceEvidence.psm1 (where imported)
  |     |      +-- Test-<package>*Evidence.ps1 (workflow/runner-specific)
  |     |
  |     +-- Export-DependencyLicenseInventory.ps1
  |     +-- Validate-DependencyLicenseExpressions.ps1
  |     +-- New-PackageLicenseReviewQueue.ps1
  |     +-- Test-PackageLicenseReviewQueue.ps1
  |     |
  |     +-- CSV, lockfile snapshots, package evidence trees
  |            +-- upload: meowcord-dependency-license-inventory
  |
  +-- Dedicated P0-88 through P0-109 evidence workflows
  |     +-- Test-<package>EvidenceScripts.ps1
  |     +-- Invoke-<package>Evidence.ps1
  |            +-- package-specific Export/Test scripts
  |     +-- upload package evidence artifact
  |
  +-- LiveKit Windows workflow
  |     +-- Cargo fmt/check/test/build/clippy
  |     +-- test-env-preflight.ps1
  |     +-- Export-NativeBinaryInventory.ps1
  |     +-- WebRTC archive/linker/source evidence scripts
  |     +-- upload native and WebRTC audit artifacts
  |
  +-- Slint/Tokio Windows workflow
  |     +-- Cargo fmt/check/test/clippy/release build
  |     +-- Export-NativeBinaryInventory.ps1
  |     +-- upload native import artifact
  |
  +-- workflow syntax checker / MergeGuard
        +-- Ruby + actionlint / GitHub merge policy
        +-- no PowerShell application/evidence entrypoint
```

This diagram is a responsibility-level view. A path listed under a workflow's `on.push.paths` or `on.pull_request.paths` filter means a change can trigger that workflow; it does **not** mean the workflow executes that script. Likewise, workflow steps that use `Get-Content` to inspect a script are static contract checks, not execution of that script.

## 3. Workflow inventory

### 3.1 Shared and application workflows (6)

| Workflow | Runtime calls / responsibility | Outputs and boundary |
|---|---|---|
| `.github/workflows/dependency-license-inventory.yml` | Central Windows x64 MSVC dependency evidence workflow. It contains a large generated/repeated package-evidence sequence (6,515 lines at this snapshot), invokes many package `Export-*`, `Test-*` and `Invoke-*` entrypoints, fetches the two PoC Cargo dependency sets, generates the generic inventory, validates SPDX expressions, checks native-build footprints, builds the review queue and tests it. | Uploads `meowcord-dependency-license-inventory` (14-day retention) with inventory/queue CSVs, package evidence, lockfile snapshots and reports. This is the largest workflow/script integration surface and must not be migrated as one unit. |
| `.github/workflows/dependency-inventory-license-regression.yml` | Runs the common nested-license-evidence regression using `Test-PackageLicenseReviewQueue.ps1`, `Export-DependencyLicenseInventory.ps1`, `Validate-DependencyLicenseExpressions.ps1`, `New-PackageLicenseReviewQueue.ps1`, then tests the queue again. | Uploads `meowcord-nested-license-inventory-regression` (14-day retention). Good contract-regression consumer for the generic pipeline. |
| `.github/workflows/livekit-windows-poc.yml` | Builds/tests/Clippy the LiveKit Rust PoC on Windows MSVC. Executes the environment preflight script, native binary inventory, verified WebRTC archive initialization, WebRTC archive/provenance/linker-map/source evidence exporters and their validators. Some initial PowerShell steps read source files to assert workflow/script expectations rather than execute the acceptance collector. | Uploads `meowcord-webrtc-provenance-audit` and `meowcord-native-payload-livekit`. Windows host tools, linker maps, PE/DLL inspection and WebRTC build outputs are platform-specific boundaries. |
| `.github/workflows/slint-tokio-poc.yml` | Builds/tests/Clippy the Slint/Tokio Rust PoC; runs `Export-NativeBinaryInventory.ps1`. A PowerShell step inspects acceptance/native-inventory script content for expected contract markers. | Uploads `meowcord-native-imports-slint-tokio`. Native executable/DLL inspection is Windows-specific. |
| `.github/workflows/workflow-yaml-syntax-check.yml` | Uses Ruby YAML parsing and actionlint to inspect workflow definitions. | No PowerShell entrypoint; keep CI syntax orchestration in Actions/tooling rather than the Rust product binary. |
| `.github/workflows/mergeguard.yml` | Enforces PR identity, target, status, exact-head required checks and merge policy. | No PowerShell entrypoint. This is repository governance, not application logic. |

### 3.2 Dedicated package evidence workflows (22)

Each workflow is an independently triggered evidence job for a historical P0 package/family. The common shape is a script-fixture/syntax validation step followed by an `Invoke-*` package runner and an uploaded evidence directory. The runner generally orchestrates its archive exporter and pinned-source exporter; some multi-package/family runners also call their paired exporters' validation scripts.

| P0 | Workflow | Main runner | Scope |
|---|---|---|---|
| 88 | `p0-88-ident-case-evidence.yml` | `Invoke-IdentCaseEvidence.ps1` | `ident_case` |
| 89 | `p0-89-jni-0211-evidence.yml` | `Invoke-Jni0211Evidence.ps1` | `jni` |
| 90 | `p0-90-same-file-evidence.yml` | `Invoke-SameFile106Evidence.ps1` | `same-file` |
| 91 | `p0-91-walkdir-evidence.yml` | `Invoke-WalkDir251Evidence.ps1` | `walkdir` |
| 92 | `p0-92-version-check-evidence.yml` | `Invoke-VersionCheck095Evidence.ps1` | `version_check` |
| 93 | `p0-93-serde-urlencoded-evidence.yml` | `Invoke-SerdeUrlencoded071Evidence.ps1` | `serde_urlencoded` |
| 94 | `p0-94-unicode-vo-evidence.yml` | `Invoke-UnicodeVo010Evidence.ps1` | `unicode-vo` |
| 95 | `p0-95-winapi-family-evidence.yml` | `Invoke-WinapiFamilyEvidence.ps1` | WinAPI package family |
| 96 | `p0-96-slint-license-evidence.yml` | `Invoke-Slint1191LicenseEvidence.ps1` | Slint 1.19.1 custom references |
| 97 | `p0-97-bitflags-evidence.yml` | `Invoke-Bitflags132Evidence.ps1` | `bitflags` |
| 98 | `p0-98-filetime-evidence.yml` | `Invoke-Filetime0230Evidence.ps1` | `filetime` |
| 99 | `p0-99-minimal-lexical-evidence.yml` | `Invoke-MinimalLexical021Evidence.ps1` | `minimal-lexical` |
| 100 | `p0-100-cexpr-evidence.yml` | `Invoke-Cexpr060Evidence.ps1` | `cexpr` |
| 101 | `p0-101-cgl-evidence.yml` | `Invoke-Cgl032Evidence.ps1` | `cgl` |
| 102 | `p0-102-downcast-rs-evidence.yml` | `Invoke-DowncastRs121Evidence.ps1` | `downcast-rs` |
| 103 | `p0-103-foreign-types-evidence.yml` | `Invoke-ForeignTypes050Evidence.ps1` | `foreign-types` |
| 104 | `p0-104-foreign-types-internal-crates-evidence.yml` | `Invoke-ForeignTypesInternalsEvidence.ps1` | foreign-types macros/shared crates |
| 105 | `p0-105-plain-evidence.yml` | `Invoke-Plain023Evidence.ps1` | `plain` |
| 106 | `p0-106-quick-error-evidence.yml` | `Invoke-QuickError201Evidence.ps1` | `quick-error` |
| 107 | `p0-107-rustc-hash-evidence.yml` | `Invoke-RustcHash110Evidence.ps1` | `rustc-hash` |
| 108 | `p0-108-scoped-tls-evidence.yml` | `Invoke-ScopedTls101Evidence.ps1` | `scoped-tls` |
| 109 | `p0-109-scoped-tls-hkt-evidence.yml` | `Invoke-ScopedTlsHkt015Evidence.ps1` | `scoped-tls-hkt` |

The standalone workflow generally executes `Test-<package>EvidenceScripts.ps1` then `Invoke-<package>Evidence.ps1`. The generic Dependency License Inventory workflow also contains package-evidence steps for many of these historical records. Therefore, a migration must update both standalone and aggregate consumers; changing only a P0 workflow would leave the central inventory workflow calling the old scripts.

## 4. Script families and shared helper map

| Script family | Current role | Main dependencies / call pattern | Migration boundary |
|---|---|---|---|
| `Export-<package>ArchiveEvidence.ps1` | Resolve exact crate archive from Cargo registry cache, verify Cargo.lock checksum, enumerate package files and capture package-local license/notice candidates and hashes. | Usually called by matching `Invoke-<package>Evidence.ps1`; output is package-specific CSV plus extracted package tree. | Mostly portable archive/hash/file logic, but filesystem and archive safety need deterministic cross-platform treatment. |
| `Export-<package>SourceEvidence.ps1` / `Export-<package>UpstreamSourceEvidence.ps1` | Establish immutable upstream identity and crosswalk archive members to upstream files; capture source license/context probes and source evidence. | Commonly called by the matching `Invoke-*`; many import `PinnedGitSourceEvidence.psm1`. | Strong candidate for a shared library after archive/data contracts; Git API access, tree pagination, caching and symlink resolution must be specified. |
| `Invoke-<package>Evidence.ps1` | Package-specific orchestration, input checks, output folder creation, exporter sequencing and final assertions. | Calls matching archive/source `Export-*` scripts; selected family runners also call their corresponding `Test-*` validators. | Replace repeated orchestration with declarative package manifests only after preserving explicit checksums, commits, source paths and output paths. |
| `Test-<package>*Evidence.ps1` | Validate package fixtures, exact hashes, metadata, exporter behavior and/or PowerShell syntax. | Called by a dedicated P0 workflow, central workflow, or package orchestrator depending on the record. | Keep as regression oracle during migration; do not retire before equivalent Rust golden tests pass. |
| `Export-DependencyLicenseInventory.ps1` | Run Cargo metadata for both PoCs; enumerate package identity, license metadata and evidence files; collect broad and target-filtered native-build signals. | Feeds SPDX validation and the review queue; consumes Cargo metadata/registry cache. | Mixed portability: model/normalization can move to Rust; Cargo process orchestration and Windows-specific native metadata need explicit adapters. |
| `Validate-DependencyLicenseExpressions.ps1` | Parse SPDX expressions against a pinned SPDX license/exception catalogue and produce validation records. | Reads the inventory CSV and `scripts/windows/data/spdx-license-list-3.29.0.json`; produces `spdx-license-expression-validation.csv`. | Pure deterministic parser/validator; best first Rust component. |
| `New-PackageLicenseReviewQueue.ps1` | Join inventory, SPDX validation, evidence and native build records; classify priority/category/recommended action; sort deterministically. | Reads four upstream CSV files and outputs `package-license-review-queue.csv`. | Portable business logic, but classification semantics are high-risk; migrate only after exact golden-output parity. |
| `Export-NativeBinaryInventory.ps1` | Inspect executable imports and local DLLs using Windows PE/MSVC tooling. | Called by LiveKit and Slint Windows workflows after release builds. | Keep Windows-specific adapter; only normalize report schema in shared code if useful. |
| `Invoke-Phase0Acceptance.ps1` | Build PoCs, run preflight and device enumeration, prompt physical GUI/audio checks, write logs and a Markdown report. | Local operator workflow on a physical Windows 10/11 host; LiveKit validation uses the companion `test-env-preflight.ps1`. | Keep PowerShell. It is operator experience and physical Windows integration, not cross-platform business logic. |
| WebRTC `Export-*` / `Initialize-*` / `Test-*` | Capture native archives, static-library provenance, linker maps, selected source/build context and include paths. | LiveKit Windows workflow plus `Initialize-VerifiedWebRtcArchive.ps1`. | Keep native build capture Windows-specific; consider common manifest/hash serialization separately. |

### Existing shared module

`scripts/windows/PinnedGitSourceEvidence.psm1` is 335 lines and already centralizes reusable Git evidence primitives, including:
- Repository/commit/path input validation.
- Immutable commit and tree/blob lookup.
- Git blob SHA-1 calculation from bytes.
- Pinned source retrieval and transient transport failure classification.
- Git tree-entry lookup, symlink target resolution and source-store caching.

The Slint P0.96 runner imports this module directly; numerous source-evidence exporters also reference it. This is a real shared boundary already present in the repository, not a reason to create another helper framework. Its current API and tests in `Test-PinnedGitSourceEvidence.ps1` should be treated as an existing contract.

## 5. Artifact contracts to preserve

### 5.1 Dependency inventory pipeline

The generic workflow's stable data flow is:

`Export-DependencyLicenseInventory` → `Validate-DependencyLicenseExpressions` → `New-PackageLicenseReviewQueue` → `Test-PackageLicenseReviewQueue`.

| File | Producer | Key fields / contract |
|---|---|---|
| `dependency-license-inventory.csv` | `Export-DependencyLicenseInventory.ps1` | One row per project/package. Fields include `Project`, `Kind`, `Name`, `Version`, `Source`, raw `LicenseExpression`, declared/existing license-file flags, `LicenseStatus`, evidence file count/path summary, and `PackageId`. The package key is project + package identity, not name alone. |
| `dependency-license-evidence-files.csv` | `Export-DependencyLicenseInventory.ps1` | `Project`, `Package`, `Version`, `PackageId`, `Origin`, `RelativePath`, `ArtifactPath`, `SizeBytes`, `Sha256`. Captured bytes are copied into the evidence tree. |
| `native-build-footprint.csv` | `Export-DependencyLicenseInventory.ps1` | `Project`, `Package`, `Version`, `PackageId`, `Source`, `CargoLinks`, `HasBuildScript`, `BuildScriptTargets`, `NativeCrateTypes`, `TargetSummary`, `EnabledFeatures`, `Signals`. |
| `windows-x64-msvc-native-build-footprint.csv` | `Export-DependencyLicenseInventory.ps1` | Target-filtered native graph; includes the same package/signal fields plus target triple and feature-selection context. It must not be inferred from the all-targets table. |
| `spdx-license-expression-validation.csv` | `Validate-DependencyLicenseExpressions.ps1` | Package identity, original license expression, `ValidationStatus`, used license/exception IDs, custom LicenseRef/AdditionRef identifiers and diagnostics. |
| `package-license-review-queue.csv` | `New-PackageLicenseReviewQueue.ps1` | Joins the preceding inputs using project + PackageId; emits stable priority/category/action and human-review evidence context. Priority ordering is P0, P1, P2, P3. The queue is not a legal approval engine. |

Also preserve the copied per-project Cargo.lock snapshots, generated reports, evidence directory paths, UTF-8 CSV behavior, deterministic row ordering, package identities, hash casing/algorithm, and failure conditions for missing or malformed input. Before migration, record the full header row and representative byte-level golden files from a fixed artifact.

### 5.2 Package evidence artifacts

Package-specific evidence scripts emit multiple CSV manifests and an extracted package/source tree. The exact file names vary by P0 task, but common concepts include:
- Archive identity and checksum vs Cargo.lock.
- Published package file inventory and per-file hashes.
- Package-local license/notice candidates with path, size and hash.
- Cargo VCS metadata and immutable upstream repository/commit/subdirectory identity.
- Source crosswalk results, generated metadata classification, symlink resolution, license/path probes and source evidence hashes.
- Final package identity and evidence-integrity manifests.

These are historical evidence records. Do not force all historical schemas into a new generic format without a versioned mapping. Preserve their existing file names and meanings until each workflow is migrated independently.

### 5.3 Native executable and WebRTC evidence

`Export-NativeBinaryInventory.ps1` emits:
- `native-binary-executables.csv`: executable path/hash/size, direct import counts, local DLL count/names and import-tool identity.
- `native-binary-imports.csv`: executable identity, imported DLL, import/resolution kind, resolved path, size/hash and version metadata.
- `native-binary-local-dlls.csv`: executable, DLL name, relative path, size and hash.

The LiveKit path additionally emits a `native-webrtc-archive-members.csv` manifest and separate archive/static-library/linker-map/source-crosswalk/build-context/include reports. Preserve artifact names `meowcord-webrtc-provenance-audit` and `meowcord-native-payload-livekit`. These artifacts depend on the Windows MSVC/WebRTC build environment and should not be moved into a platform-neutral Rust library wholesale.

### 5.4 Physical acceptance report

`Invoke-Phase0Acceptance.ps1` writes `phase0-acceptance.md` and timestamped logs under a temporary `meowCord-phase0-*` directory. It includes host/target/commit metadata and the manual status of GUI, device, acoustic and two-client checks. It deliberately does not read or record LiveKit credentials. Keep this physical Windows operator workflow intact.

## 6. First Rust migration candidate: SPDX expression parser

### Why this component

`Validate-DependencyLicenseExpressions.ps1` contains approximately 377 lines. Its core is a deterministic expression parser and catalogue validator, not a Windows API integration. It reads the pinned `scripts/windows/data/spdx-license-list-3.29.0.json` (56,055 bytes at the audited tree; Git blob SHA-1 `6cd3d6ebf9167a45f07ba36237e0c9b620801744`) and parses each raw Cargo `LicenseExpression`.

The grammar supports:
- Parentheses.
- `AND` and `OR` precedence.
- `WITH` exceptions after a single license identifier.
- SPDX license and exception IDs, including deprecated-ID diagnostics.
- Custom `LicenseRef-...` and `AdditionRef-...` identifiers.
- Explicit `NON_STANDARD_SEPARATOR` classification for expressions containing slash.

### Proposed first vertical slice

Create a small Rust library/CLI component that accepts one raw expression plus the pinned SPDX 3.29.0 catalogue and returns a typed validation record. In the first iteration, retain PowerShell as the CSV reader/writer and adapter so the existing workflow and `spdx-license-expression-validation.csv` contract do not move at the same time.

The existing `serde` / `serde_json` crates are present in the PoC lockfiles, but making one a direct dependency still requires an explicit manifest change and dependency/license review. Do not assume transitive presence is a declared direct dependency or legal clearance. No new dependency is approved by this inventory.

### Required golden behavior

Capture existing output rows for representative expressions before implementation. The parity suite must include:
1. Simple valid identifiers (for example, `MIT`).
2. `AND` / `OR` precedence and nested parentheses.
3. Valid `WITH` exception forms and invalid parenthesized `WITH` forms.
4. Known and unknown license/exception identifiers.
5. Deprecated identifiers.
6. `LicenseRef-` and `AdditionRef-` custom references.
7. Empty/missing declarations.
8. Legacy slash values such as `MIT/Apache-2.0`, which must remain `NON_STANDARD_SEPARATOR`, not be silently rewritten to `OR`.
9. Malformed tokens, incomplete expressions, duplicate IDs and diagnostic ordering.
10. Exact output status, used-ID fields, diagnostics and deterministic CSV serialization.

The SPDX parser is only a syntax/identifier validator. It must not make legal compatibility decisions or change queue priorities/dispositions.

## 7. Migration order after testing resumes

1. Freeze golden fixtures from the current validator, pinned SPDX JSON and a known inventory CSV.
2. Implement and test the Rust parser as a standalone library/CLI; keep the PowerShell caller and CSV contract.
3. Run old and new validators against identical inputs; compare every output field and deterministic order.
4. Wire the Rust validator into the nested-license regression workflow behind the existing PowerShell adapter.
5. Validate on exact PR head and Windows MSVC, then verify uploaded artifact digests and queue parity.
6. Only after repeated parity and workflow migration may the old parser implementation be retired in a separate reviewed change.

Do not begin this migration while testing remains postponed. The next action is to approve/inspect the fixture set and migration shape, not to add code now.

## 8. Known gaps and follow-up inventory work

- The 6,515-line central inventory workflow is a major maintenance risk. It mixes path-trigger declarations, package-specific steps and generic inventory validation. Its generated/repeated sections should eventually be data-driven, but first preserve current workflow triggers and evidence output paths.
- A fully machine-generated edge list for every one of the 384 scripts has not yet been committed. This document records workflow callers for all 28 workflows and the recurring orchestration patterns; package-internal edges are traced from representative standard and multi-package runners, plus the shared module. A future script-level manifest should be generated and reviewed before deleting any file.
- Several package-specific `Invoke-*` scripts are specialized multi-crate workflows (for example, const-field-offset pairs, Khronos API, libseat, objc-sys, rspolib, Skia, SPIR-V, Taffy and vtable pairs); they are not safely replaceable by a generic two-exporter wrapper without a specific schema and fixture review.
- The physical Windows acceptance collector, PE/DLL inventory and WebRTC linker/build evidence are intentionally Windows-specific.
- P1 dependency license review states remain human-owned. A Rust migration does not change SPDX raw expressions, package classifications, legal review or redistribution approvals.

## 9. Scope and validation

This P0.115 change is documentation-only. No PowerShell/Rust source, Cargo manifest/lockfile, workflow YAML, output artifact, dependency version, license expression or review-queue disposition changed. No tests were run, no Actions workflow was started, and no PR was opened because testing remains postponed at the project owner's request.


## P0.116 SPDX parser contract follow-through

The recommended first Rust slice is specified in [`SPDX_VALIDATOR_RUST_PORT_SPEC.md`](SPDX_VALIDATOR_RUST_PORT_SPEC.md). The specification makes the existing PowerShell parser's grammar, pinned catalogue, result fields, diagnostic behavior, status precedence, strict-failure policy, and PowerShell adapter boundary explicit. Its G01–G20 matrix is behavior-derived from the current implementation and catalogue; it is not represented as executed test evidence. The first migration must preserve the current CSV contract and treat slash expressions as `NON_STANDARD_SEPARATOR`, never as `OR`.

No Rust code, PowerShell code, Cargo manifest/lockfile, dependency, workflow, or artifact schema changed in P0.116. The implementation and golden execution remain deferred until testing resumes.


## P0.117 standalone crate and inventory integration

The P0.116 parser contract is followed by the repository-specific packaging/inventory decision in [`SPDX_TOOLING_CRATE_INTEGRATION.md`](SPDX_TOOLING_CRATE_INTEGRATION.md). The proposed location is a separate, non-published `tools/spdx-validator` Cargo package. The two current app PoC manifests do not declare `serde_json`; both lockfiles resolve `serde_json 1.0.154` transitively with the same checksum. The inventory exporter and its two workflows currently enumerate only the Slint/Tokio and LiveKit PoC manifests, so a standalone parser crate requires an explicit third project target, lockfile/fetch and path-filter coverage, regression coverage, and dependency evidence capture.

The candidate deserialization dependency is `serde_json = 1.0.154`, using `serde_json::Value` to avoid an unnecessary direct `serde` dependency. This is not dependency approval. A P1 index search found no dedicated `serde_json` entry; that absence is not a license finding. No code, manifest, lockfile, workflow, dependency or artifact schema changed in P0.117.


## P0.118 testing resumption

The owner lifted the prior testing/CI/PR deferral on 2026-12-29. See [`TESTING_RESUMPTION_CHECKPOINT.md`](../TESTING_RESUMPTION_CHECKPOINT.md) for the authorization and validation sequence. The parser's current PowerShell implementation is the reference baseline: first execute full six-field G01–G20 assertions, then run the existing Windows regression and inventory workflows before beginning Rust work.


## P0.120 Rust parser core implementation

The first Rust slice now exists at `tools/spdx-validator` as a dependency-free library and batch binary. Its parser implements the P0.116 contract and contains the twenty golden assertions as test source, but they have not been executed for this crate. The pinned JSON catalogue is projected to a compact TSV checked into the crate; a PowerShell generator makes the projection reproducible without adding `serde_json`.

`Export-DependencyLicenseInventory.ps1` now enumerates `tools/spdx-validator/Cargo.toml` as a third project target. The full inventory and nested-license regression workflows include `tools/spdx-validator/**` in their path filters. The existing PowerShell validator has not yet been switched to the Rust batch binary; the framed-stream adapter and build invocation remain the next implementation task. No P0.120 build/test/CI/PR validation was run after the owner reinstated the testing pause.


## P0.121 SPDX validator adapter boundary

Validate-DependencyLicenseExpressions.ps1 remains the orchestration boundary while calling tools/spdx-validator/target/release/spdx-validator.exe once per batch. Input records are inventory-order expressions preceded by the twenty frozen golden cases. The binary boundary is length-prefixed UTF-8 over stdin/stdout and returns exactly six parser fields per input record, flushing each record for streaming.

The adapter owns frame validation, process lifecycle, mapping parser results to the existing package rows, six-field golden assertions, six-field Rust-vs-PowerShell row parity, and fail-closed behavior. CSV/report generation and strict-failure policy remain in PowerShell. The two inventory workflows build the standalone crate with --release --locked before invoking the adapter. This integration has not been executed because testing remains paused.


## P0.123 PowerShell adapter module boundary

The protocol module scripts/windows/SpdxValidatorProtocol.psm1 now owns the reusable frame reader/writer and six-field record decoder. Validate-DependencyLicenseExpressions.ps1 imports it and retains process startup/shutdown, framed batch orchestration, parser parity checks, inventory mapping, CSV/report generation, and strict-failure policy. scripts/windows/Test-SpdxValidatorProtocol.ps1 validates the protocol module through in-memory streams without a Rust binary; both inventory workflows run it as an offline pre-build step. The tests are committed source only and have not run.


## P0.124 Inventory result mapping boundary

scripts/windows/SpdxInventoryMapping.psm1 now owns the twelve-column validation CSV schema and deterministic construction of each inventory validation row. It accepts the original Cargo row identity and one six-field parser result, emits an ordered object, and rejects missing required properties. Validate-DependencyLicenseExpressions.ps1 calls the mapper after parity comparison and checks the property order before serialization. Test-SpdxInventoryMapping.ps1 verifies that mapping and in-memory CSV round trip independently of Rust; both inventory workflows run this test pre-build. It has not been executed.

## P0.125 SPDX report and policy boundary

The SPDX validation adapter now delegates report projection and strict-failure selection to `scripts/windows/SpdxValidationReport.psm1`. The module owns sorted status groups, the unchanged Markdown report lines, the existing strict-failure set (`INVALID_SYNTAX` and `UNKNOWN_IDENTIFIER`), and the first-ten diagnostic examples. The validator remains responsible for sequencing parity checks, CSV export, Markdown file writing, informational console output, and the final strict-failure exception.

The new `scripts/windows/Test-SpdxValidationReport.ps1` is an offline synthetic-data test and is path-filtered/run by both Windows inventory workflows before the Rust build. Its source has been authored but not executed under the active testing pause. No CSV columns, report wording, parser status behavior, or package dispositions were changed.

## P0.126 retained PowerShell parser boundary

The retained PowerShell SPDX parser is extracted from `Validate-DependencyLicenseExpressions.ps1` into `scripts/windows/SpdxPowerShellReferenceParser.psm1`. It owns module-private catalogue maps, tokenization/parser state, recursive-descent grammar helpers, and the full six-field reference result. The validator now imports the module, initializes it with the already-loaded pinned SPDX 3.29.0 JSON, and uses its exported parser function for G01-G20 and per-inventory-row parity checks against Rust.

The new `scripts/windows/Test-SpdxPowerShellReferenceParser.ps1` tests the reference module independently of the Rust executable using the pinned catalogue. Both Windows inventory workflows path-filter and run it before Cargo build. It is authored but not executed under the active pause. No golden contract or package/license disposition changed.

## P0.127 Rust process lifecycle boundary

The process invocation formerly embedded in `Validate-DependencyLicenseExpressions.ps1` now lives in `scripts/windows/SpdxRustBatchAdapter.psm1`. The module imports `SpdxValidatorProtocol.psm1`, takes explicit expression/executable/working-directory arguments, configures redirected standard streams, owns Rust child-process lifecycle and cleanup, and returns the six-field records in batch order. It preserves the existing little-endian requirement, 1 MiB input bound, 4 MiB response field bound, trailing-output check and nonzero-exit failure behavior.

The validator now orchestrates the batch adapter while keeping G01-G20 golden assertions, the retained PowerShell parser parity checks, inventory row mapping, CSV/report generation and strict-failure policy. `Test-SpdxRustBatchAdapter.ps1` checks process configuration and fail-fast preconditions without starting a process. Both Windows workflows path-filter and invoke it before Cargo build; execution remains deferred.

## P0.128 SPDX parser compatibility boundary

`scripts/windows/SpdxParserCompatibility.psm1` now owns the frozen G01-G20 parser fixtures, the ordered six-field result contract, and a shared field-by-field assertion helper. `Validate-DependencyLicenseExpressions.ps1` obtains its cases/schema from the module and delegates the three comparison sites to it: the retained PowerShell golden checks, the Rust golden checks, and the per-package Rust-versus-PowerShell parity gate.

Context-specific mismatch messages remain unchanged, including golden ID/expression and package identity. The validator still controls assertion order and fail-closed behavior before inventory-row mapping or artifact output. `Test-SpdxParserCompatibility.ps1` adds offline source coverage for fixture count/order, required fields, and exact mismatch diagnostics. Both Windows workflows invoke it before Cargo build; it has not been executed.


## P0.129 SPDX validation orchestration boundary

`Validate-DependencyLicenseExpressions.ps1` is now a thin workflow entrypoint. The Windows validation sequence is contained in `scripts/windows/SpdxValidatorOrchestration.psm1`, which imports the existing component modules once and exports only `Invoke-SpdxDependencyLicenseValidation`. It composes the parser/reference, batch-process, golden-compatibility, inventory-mapping and report-policy boundaries in the original order. The new offline test verifies the public function boundary and early invalid-input handling; both inventory workflows path-filter and invoke it before Rust release build. No validation is claimed while the owner-requested testing pause remains active.

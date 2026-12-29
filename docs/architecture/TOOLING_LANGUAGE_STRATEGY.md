# Rust-First Application and Tooling Language Strategy

**Decision recorded:** 2026-12-29  
**Status:** Target architecture agreed; migration not started  
**Scope:** Product code, reusable engineering tools, Windows-specific automation, and CI orchestration

## 1. Executive decision

meowCord remains a **Rust application**. Rust owns the product runtime, reusable application logic, and the future cross-platform core of developer tooling. PowerShell remains supported for tasks that genuinely depend on Windows host behavior, including MSVC/Windows SDK orchestration, interactive physical acceptance, and thin Windows adapters around shared tooling. GitHub Actions YAML remains the CI orchestration layer.

The current PowerShell-heavy file count is not the target architecture. It reflects a large historical dependency-provenance and Windows-validation effort accumulated while the actual product remains two small Rust proof-of-concepts. We will consolidate repeated logic gradually; we will **not** mechanically translate or delete hundreds of evidence scripts.

## 2. Repository snapshot

The inventory below was counted from the complete, non-truncated Git tree at P0.113 head `aec3bc92c792fef6caa296af0e0efaaa7c0956d7`. Counts are tracked-file counts, not lines of code or runtime-language percentages.

| Measure | Count | Interpretation |
|---|---:|---|
| Tracked files | 535 | Snapshot includes the stacked, unmerged documentation work through P0.113 |
| PowerShell `.ps1` files | 384 | 383 under `scripts/windows/`; one LiveKit PoC preflight script |
| Rust `.rs` files | 3 | LiveKit PoC main, Slint/Tokio PoC main, and Slint build script |
| PowerShell `.psm1` modules | 1 | Shared pinned Git source evidence module |
| GitHub workflow `.yml` files | 28 | CI and evidence workflows |
| Markdown files | 105 | Project, architecture, handoff, and evidence documentation |

PowerShell file roles by filename convention:

| Script role | Files |
|---|---:|
| `Export-*` | 167 |
| `Test-*` | 177 |
| `Invoke-*` | 36 |
| Other named entrypoints (`Initialize-*`, `New-*`, `Validate-*`, and lowercase PoC `test-*`) | 4 |
| **Total** | **384** |

A further 364 of the 384 PowerShell filenames contain `Evidence`. These are primarily audit/provenance collectors and validators, not 384 application features. The counts alone do not establish duplicated code; a full call-graph and behavior inventory is required before choosing what to merge.

Representative examples inspected:
- `Export-DependencyLicenseInventory.ps1`: approximately 690 lines; produces dependency/license inventory and Windows target-native metadata.
- `Invoke-Slint1191LicenseEvidence.ps1`: approximately 504 lines; performs package-specific P0.96 provenance capture.
- `Invoke-Phase0Acceptance.ps1`: approximately 338 lines; coordinates Windows builds, logs, interactive GUI checks, and physical voice acceptance.
- `PinnedGitSourceEvidence.psm1`: approximately 335 lines; already centralizes pinned Git identity, tree/blob reads, Git blob hashes, and symlink resolution.
- Per-package `Export-*`, `Test-*`, and `Invoke-*` scripts commonly preserve exact historical evidence inputs and assertions.

## 3. Target responsibility boundaries

### Rust: product and reusable core

Rust should own:
- The integrated desktop client, async runtime, media/session state, and security-sensitive application behavior.
- Backend services and protocol/domain logic.
- Reusable, deterministic tooling that parses Cargo lockfiles, verifies archive digests and archive contents, crosswalks source files to pinned Git objects, normalizes evidence, and generates inventory/review-queue data.
- Structured output contracts (JSON as the canonical machine format; CSV as a stable report/export format where current consumers require it).

A future CLI may use subcommands such as `inventory`, `crate-archive`, `upstream-source`, `native-inventory`, `review-queue`, and `verify`. These names are a proposed interface, not an implemented command contract.

### PowerShell: Windows adapter and operator experience

Keep PowerShell where Windows host integration is the actual job:
- Locate or validate Visual Studio Build Tools, Windows SDK, MSVC target and Windows-specific environment.
- Orchestrate Windows-only native build/link/import checks and tools whose authoritative output comes from the Windows host.
- Run interactive manual acceptance procedures, prompts and process lifecycle checks on a physical Windows machine.
- Provide thin compatibility wrappers for established workflow entrypoints while Rust implementations are introduced.

PowerShell should not become the home of new cross-platform business rules, archive/hash algorithms, Cargo parsing, or generic CSV transformation once a proven reusable Rust implementation exists.

### GitHub Actions: orchestration only

Workflows should select the platform/runner, install the supported toolchain, call a stable command or thin adapter, upload artifacts, and enforce required checks. Workflow YAML should not duplicate package parsing, hash verification, license classification, or other business logic.

## 4. What will not be rewritten

1. **Historical evidence generators remain available.** Existing P0 evidence scripts are part of the reproducibility trail for published artifacts and past decisions. Do not delete, rename, or rewrite them merely to improve language statistics.
2. **Package-specific fixtures stay explicit.** Exact package versions, checksums, upstream commits and evidence paths must remain reviewable. Consolidation must not hide them in opaque generated state.
3. **Existing artifact contracts stay stable during migration.** Preserve CSV column names, row identity, path conventions, hashes, output files, exit codes, and workflow artifact contents unless a separately reviewed schema migration is approved.
4. **No forced Rust replacement for Windows-only UI.** Physical acceptance must continue to run on Windows and retain clear manual prompts and credential-safety rules.

## 5. Recommended consolidation order

The migration is staged and gated. The first implementation target is the shared core that offers the most reuse, not an indiscriminate rewrite of all 384 files.

| Stage | Scope | Target |
|---|---|---|
| A. Baseline and contract inventory | Map scripts to workflows, artifacts, inputs, outputs and shared helpers | Documentation; no code changes |
| B. Shared verification core | Lockfile identity, SHA-256, safe archive enumeration, normalized file manifests and pinned Git tree/blob crosswalk | Rust library/CLI, subject to dependency review |
| C. Inventory and queue engine | Consolidate the generic inventory exporter and review-queue generation behind stable data contracts | Rust CLI; retain PowerShell wrapper initially |
| D. Package-specific historical runners | Keep completed P0 package runners as historical reproducers; use data-driven inputs for any new evidence task | No new one-off scripts by default |
| E. Windows-specific checks | MSVC discovery, PE/DLL/native link checks and physical acceptance | Thin PowerShell adapters calling common tooling where appropriate |
| F. Retirement | Remove only proven-redundant wrappers after all workflows and maintainers have migrated | Separate reviewed cleanup |

Do not start stage B/C by adding a large dependency stack. First inspect existing locked crates and available standard-library facilities. If new third-party crates are required, record the reason, package/license evidence, and human-review impact before adoption. Do not implement cryptographic primitives from scratch to avoid a dependency.

## 6. Migration acceptance gates

Testing is currently postponed at the project owner's request. Therefore this document is a design decision only; it authorizes no unvalidated replacement. When testing resumes, each migration must meet all of these gates:

1. Freeze representative golden inputs and outputs from the existing scripts, including normal, empty, malformed, failure, and Windows-target-specific cases.
2. Define and version the Rust tool's input/output schema, deterministic ordering, error model, exit codes, and artifact file names.
3. Unit-test parsing, archive path safety, digest verification, Git blob hashing, symlink handling, and CSV/JSON generation.
4. Run old and new implementations against the same fixtures and compare outputs exactly where byte stability is required, otherwise compare a documented semantic projection.
5. Run the Windows MSVC workflow and relevant cross-platform checks; verify the uploaded artifact digest and ZIP integrity where applicable.
6. Keep the PowerShell wrapper available until all workflow references and documented operator procedures have moved and the replacement has passed exact-head validation.
7. Only then deprecate or delete a wrapper in a separate change with a complete reference search and migration note.

A green unit test is not sufficient where Windows-native behavior or a physical manual acceptance step is involved.

## 7. P0.115 outcome and next engineering task

P0.115 completed the static call-graph and artifact-contract inventory. It maps all 28 workflows, the 22 standalone P0-88 through P0-109 evidence workflows, the central 6,515-line dependency inventory workflow, the generic inventory/SPDX/review-queue pipeline, the native/WebRTC audit path, the shared `PinnedGitSourceEvidence.psm1` module, and the main CSV/artifact contracts. See [Tooling Call Graph and Contract Inventory](TOOLING_CALLGRAPH_AND_CONTRACT_INVENTORY.md).

The smallest first Rust migration candidate is the deterministic SPDX expression parser currently in `Validate-DependencyLicenseExpressions.ps1`. It consumes the pinned SPDX 3.29.0 catalogue, has no Windows API dependency, and emits a stable validation record that can continue to be serialized by the existing PowerShell CSV adapter. Preserve legacy slash handling as `NON_STANDARD_SEPARATOR`; never normalize it to `OR`.

**P0.116, after testing resumes:** implement the parser as a small Rust library/CLI behind the existing PowerShell adapter. Freeze golden results first, compare every output field and ordering, and only then wire the Rust implementation into the regression workflow. No tooling code or dependency is changed in P0.115.

## 8. Explicit non-goals

- Rewriting all 384 PowerShell files.
- Removing PowerShell from a Windows-first project.
- Treating script counts as proof that the application itself is written in PowerShell.
- Changing product architecture, dependency versions, license expressions, or P1 queue dispositions.
- Changing current GitHub Actions behavior during the test deferral.
- Beginning production Phase 1 before Phase 0 acceptance gates are satisfied.

**Decision summary:** Rust owns meowCord and reusable cross-platform engineering logic. PowerShell is retained as a thin Windows-specific adapter and as a historical evidence-reproduction layer. Consolidation is incremental, contract-preserving, dependency-conscious, and test-gated.


## P0.116 parser-port contract

The first Rust migration candidate now has a behavior-level compatibility specification at [`SPDX_VALIDATOR_RUST_PORT_SPEC.md`](SPDX_VALIDATOR_RUST_PORT_SPEC.md). It pins the SPDX 3.29.0 catalogue identity, current grammar and status precedence, exact parser result fields, legacy slash handling, and a behavior-derived golden matrix. The Rust parser is not implemented; no dependency or Cargo manifest change is approved by this specification. Implementation remains gated on the owner's testing decision.


## P0.117 standalone tooling crate boundary

The repository-specific implementation boundary is recorded in [`SPDX_TOOLING_CRATE_INTEGRATION.md`](SPDX_TOOLING_CRATE_INTEGRATION.md). When implementation resumes, the parser belongs in a separate `tools/spdx-validator` crate, not in either application PoC. The existing Dependency License Inventory and regression paths must be extended to cover that third Cargo target, or its dependencies will remain outside the repository's established inventory. `serde_json = 1.0.154` is only a candidate direct dependency; its current transitive presence in both PoC lockfiles does not constitute approval. No crate, direct dependency, manifest, lockfile or workflow is added by this decision.


## P0.118 testing authorization

The owner lifted the prior blanket testing/CI/PR deferral on 2026-12-29. The authorization and current baseline plan are recorded in [`TESTING_RESUMPTION_CHECKPOINT.md`](../TESTING_RESUMPTION_CHECKPOINT.md). The first resumed slice validates the existing PowerShell SPDX parser against full P0.116 result goldens and the established Windows inventory/regression workflows before any Rust parser implementation. Historical task records describing the then-active deferral remain unchanged.


## P0.120 Rust parser core

Implemented the first standalone tooling component in `tools/spdx-validator`. It contains the pure SPDX expression parser, a six-field typed result, a batch binary with length-prefixed UTF-8 framing, and the P0.116 G01–G20 golden test source. It has zero third-party dependencies. The pinned SPDX 3.29.0 JSON catalogue is projected to a checked-in TSV file by `tools/spdx-validator/scripts/Export-SpdxCatalogue.ps1`.

The dependency inventory exporter now includes the tool as a third project target, and both inventory/regression workflow path filters cover `tools/spdx-validator/**`. The current PowerShell validator still uses its original parser; switching it to the Rust binary is the next implementation slice. The owner reinstated the testing pause during this work, so P0.120 has not been built or tested.


The owner reinstated the testing pause while P0.120 implementation proceeds. Do not build, format, test, run Clippy, start CI, or open another validation PR until explicitly authorized again. The P0.118 PowerShell regression result predates this pause and applies only to its tested PR head.


## P0.121 Rust parser integration

The SPDX parser's deterministic language core remains Rust, with the Windows PowerShell layer retaining inventory orchestration, CSV/report output, and policy. The adapter uses a bounded length-prefixed UTF-8 batch protocol, preserves package row order, and compares all six result fields to both the frozen Rust goldens and the retained PowerShell reference before accepting Rust results. The binary flushes each record to allow streaming without waiting for EOF. The two Windows workflows include a locked release build of the standalone crate. This implementation is not yet validated: the owner-requested testing pause remains active.


## P0.123 Extracted PowerShell protocol adapter

The remaining Windows-specific process and inventory orchestration stays in PowerShell, while its reusable framed protocol functions move into scripts/windows/SpdxValidatorProtocol.psm1. A no-Rust-executable test script validates framing/record mapping through in-memory streams and is invoked by both inventory workflows before the Rust build. This narrows the adapter boundary without attempting a wholesale PowerShell rewrite. No validation was run because the testing pause remains active.


## P0.124 PowerShell inventory result projection

The repository-specific twelve-column CSV projection is extracted into a small PowerShell module because it is coupled to the Windows inventory and report adapter, not the cross-platform expression parser. A no-Rust-executable in-memory test covers ordered schema, package/result mapping, row order, empty fields, CSV escaping, and missing properties. The same test is included in both Windows inventory workflows before Rust build. No test was run under the active pause.

## P0.125 SPDX adapter responsibility split

The Rust crate continues to own SPDX expression parsing. PowerShell remains the Windows inventory adapter, but its stable result mapping and report/policy projection are isolated in `SpdxInventoryMapping.psm1` and `SpdxValidationReport.psm1`. This keeps generic parser logic in Rust while preserving Windows workflow orchestration and the existing CSV/Markdown contracts. The P0.125 report-policy test is authored and wired into both inventory workflows; it has not been executed because testing remains paused.

## P0.126 PowerShell reference parser isolation

The Rust parser remains the intended deterministic language core. The legacy PowerShell implementation is retained only as a migration parity oracle and now lives in `SpdxPowerShellReferenceParser.psm1`, separate from process/inventory orchestration. This preserves a clear transition boundary: Rust parses, the PowerShell reference confirms six-field parity, and the adapter owns inventory and artifact orchestration. A standalone offline test for the reference module is authored and wired into both Windows inventory workflows; it has not been executed because testing remains paused.

## P0.127 Rust batch process adapter isolation

The validator's external Rust process boundary is now isolated in `SpdxRustBatchAdapter.psm1`. PowerShell remains the Windows process adapter: the module configures redirected streams, performs framed batch I/O, owns child-process cleanup and returns parser records. The top-level validator now focuses on golden/parity gates and inventory artifacts. The offline adapter test covers process-start configuration and preflight failures without launching a child process; it remains unexecuted under the active testing pause.

## P0.128 parser compatibility contract isolation

The Rust parser integration's frozen reference contract is now isolated in `SpdxParserCompatibility.psm1`: the G01-G20 fixtures, six-field output order, and reusable context-aware result comparison. The validator becomes orchestration over the compatibility module, Rust batch adapter, retained PowerShell parser, inventory mapper, and report-policy module. This keeps compatibility expectations in one reviewable place while preserving the existing fail-closed checks. The no-Rust-executable compatibility test is authored and wired to both Windows workflows but remains unexecuted under the testing pause.


## P0.129 SPDX validator orchestration boundary

The remaining Windows-side SPDX validation pipeline is now grouped in `scripts/windows/SpdxValidatorOrchestration.psm1`. It composes the existing reference parser, compatibility contract, Rust process adapter, inventory mapper and report-policy module, exporting only `Invoke-SpdxDependencyLicenseValidation`. The stable `Validate-DependencyLicenseExpressions.ps1` workflow entrypoint now owns only its existing parameters, strict error handling, orchestration-module import and delegation. This keeps the workflow boundary Windows-specific and does not move CSV/report orchestration into the Rust parser. Its offline test is wired into both inventory workflows, but remains unexecuted during the owner-requested testing pause.

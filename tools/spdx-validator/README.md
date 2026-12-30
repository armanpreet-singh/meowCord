# meowCord SPDX Validator

A standalone, unpublished Rust library for deterministic validation of Cargo SPDX license-expression metadata.

## Scope

The library owns only expression tokenization, parsing, exact-case identifier lookup, de-duplication, status selection, and the six parser result fields. It does not read Cargo metadata/CSV files, write the review queue, infer legal compatibility, resolve custom references to actual license texts, or make a package license decision.

The PowerShell inventory adapter remains authoritative for CSV row identity/order. `scripts/windows/SpdxPowerShellReferenceParser.psm1` encapsulates the retained PowerShell parser and pinned JSON catalogue lookup used as the six-field parity oracle. `scripts/windows/SpdxValidationReport.psm1` owns deterministic Markdown report projection and the existing strict-failure set (`INVALID_SYNTAX` and `UNKNOWN_IDENTIFIER`). `scripts/windows/SpdxRustBatchAdapter.psm1` owns Rust process startup/shutdown, redirected stream configuration, framed batch exchange and process error handling. The inventory adapter invokes that module once per batch. `scripts/windows/SpdxParserCompatibility.psm1` owns the canonical G01-G20 fixtures, ordered six-field contract, and context-specific comparison diagnostics. The validator checks every Rust golden and package result against those contracts before emitting CSV.

## Pinned data

- Canonical source: `../../scripts/windows/data/spdx-license-list-3.29.0.json`
- SPDX License List: 3.29.0
- Upstream repository: `https://github.com/spdx/license-list-data`
- Upstream tag: `v3.29.0`
- Upstream commit: `31ba1a50e5397e00a304dbadc76531740e89ee48`
- Canonical JSON Git blob SHA-1: `6cd3d6ebf9167a45f07ba36237e0c9b620801744`
- Projected catalogue: `data/spdx-license-list-3.29.0.tsv`
- Projected rows: 740 license identifiers and 86 exception identifiers.

The TSV is a deterministic projection of only `licenseListVersion`, each `licenses[].id/deprecated`, and each `exceptions[].id/deprecated`. It is generated from the pinned JSON, not downloaded independently. Regenerate it with `scripts/Export-SpdxCatalogue.ps1`. The Rust loader requires SPDX 3.29.0 and the exact 740-license/86-exception cardinality before reserving map capacity, then checks row structure, identifier validity, uniqueness and actual row counts. A malformed count header therefore cannot drive an arbitrary allocation.

## Dependency policy

This crate intentionally has zero third-party dependencies. The parser core therefore does not add `serde_json` (or any other crate) as a direct dependency. This avoids expanding the application dependency graph for a repository-only validator. A future CLI/inventory adapter must keep this property unless a separate reviewed decision approves dependencies.

## API

- `Catalogue::from_tsv` parses and validates the compact pinned catalogue.
- `pinned_catalogue` lazily loads the checked-in catalogue once per process.
- `validate_expression` validates one expression and returns `SpdxValidationRecord`.

The record preserves the PowerShell names' meaning. In particular, `used_license_ids` uses the legacy ` AND/OR ` separator and does not preserve operators/grouping; exception and custom-reference fields use semicolons with no spaces.

The `spdx-validator` binary reads a stream of expressions framed as a 4-byte little-endian unsigned byte length followed by that many UTF-8 bytes. For every input frame, it writes six consecutive frames in P0.116 order: status, used license IDs, used exception IDs, custom license refs, custom exception refs, diagnostics. Empty expressions are valid zero-byte frames. Input frames are limited to 1 MiB. A truncated frame, invalid UTF-8 input, catalogue error, or I/O failure exits non-zero; expression validation outcomes remain ordinary six-field output records.

## Golden coverage

P0.135 bounds `Catalogue::from_tsv` input to 65,536 UTF-8 bytes before header parsing. The checked-in SPDX 3.29.0 TSV is 17,713 bytes. Regression tests cover over-limit multibyte input (byte count, not character count), the exact 64 KiB boundary, and the pinned catalogue remaining under the cap. The limit does not change catalogue contents, parser grammar, status precedence, result fields, protocol, inventory schema, or licensing interpretation; Windows CI validation is pending.

The library contains the full twenty-case P0.116 parser golden matrix under #[cfg(test)]. The CLI contains protocol-level unit tests for clean EOF, zero-length and consecutive frames, fragmented/interrupted reads, truncated headers/payloads, invalid UTF-8, the 1 MiB input limit, UTF-8 output framing, and exact six-field response ordering. P0.132 added a 128-level parenthesis nesting guard with exact-boundary and deep-input tests, and wired the Rust unit suite into both Windows inventory workflows. Those tests and release builds passed on PR #163: nested regression [52519253302](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253302) and full Dependency License Inventory [52519253201](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253201) both passed on the exact PR head. P0.133 validates the SPDX 3.29.0 header's exact 740-license/86-exception cardinality before allocation and merged in PR [#164](https://github.com/armanpreet-singh/meowCord/pull/164). Both post-merge Windows workflows passed: full inventory [52529124097](https://github.com/armanpreet-singh/meowCord/actions/runs/52529124097) and nested regression [52529124020](https://github.com/armanpreet-singh/meowCord/actions/runs/52529124020). P0.134 rejects the first excess unique row before map growth. On exact implementation head `adfa95e67f0fab0ddd6b40bceda218c7a1c45efe`, full Dependency License Inventory [52533974856](https://github.com/armanpreet-singh/meowCord/actions/runs/52533974856), nested regression [52533974725](https://github.com/armanpreet-singh/meowCord/actions/runs/52533974725), LiveKit Windows [52533974687](https://github.com/armanpreet-singh/meowCord/actions/runs/52533974687), and MergeGuard [52533974591](https://github.com/armanpreet-singh/meowCord/actions/runs/52533974591) all passed.

## Build and test status

P0.120-P0.134 is implemented and validated on Windows CI. Both inventory workflows run the standalone Rust unit suite and release build before the existing end-to-end adapter, golden and six-field parity checks. The PowerShell adapter still uses the retained parser as a fail-closed parity oracle, and the inventory exporter includes this crate as a third Cargo project alongside the two application PoCs. P0.133 catalogue-count hardening is merged in PR [#164](https://github.com/armanpreet-singh/meowCord/pull/164), and P0.134 early row ceilings are merged in PR [#165](https://github.com/armanpreet-singh/meowCord/pull/165). P0.135 adds a 64 KiB serialized-catalogue input ceiling before TSV parsing; implementation is on `feat/p0-135-spdx-catalogue-byte-limit`, with Windows CI validation pending.


## P0.121 adapter integration

P0.121 wires spdx-validator.exe into scripts/windows/Validate-DependencyLicenseExpressions.ps1. The adapter uses the documented four-byte little-endian length-prefixed UTF-8 protocol, rejects truncated/oversized/malformed output and non-zero process exits, and validates the seven allowed status values. It batches the P0.116 G01-G20 golden expressions together with the complete inventory in row order.

The Rust result for each golden is checked against all six frozen expected fields. Each inventory row is then compared across all six fields with the retained PowerShell parser. Any difference stops the pipeline before CSV/report output. On parity, the Rust records populate the unchanged twelve-column CSV; PowerShell continues to own package identity, row order, Markdown reporting, and the strict-failure policy. The two established Windows workflows now build the tool with cargo build --release --locked --manifest-path tools/spdx-validator/Cargo.toml before invoking the adapter.

The CLI flushes each six-field response record before reading the next expression, preventing the streaming PowerShell adapter and Rust process from waiting on each other's buffers.

No build, test, formatting, Clippy, Actions run, or PR validation has been performed for P0.121. The adapter is implemented but unvalidated under the current owner-requested testing pause.


## P0.122 CLI protocol coverage

The binary's frame reader/writer and six-field record serializer now have source-level unit coverage in src/main.rs. The cases cover stream fragmentation and interruption handling as well as malformed input boundaries and output field order. These tests complement, rather than replace, the P0.116 expression-parser goldens. None have been executed.


## P0.123 PowerShell protocol module

The byte framing and six-field record decoder used by the process adapter are extracted into scripts/windows/SpdxValidatorProtocol.psm1. The validator imports that module rather than carrying a second embedded implementation. Run scripts/windows/Test-SpdxValidatorProtocol.ps1 to exercise zero-length and UTF-8 frames, sequential records, all six output fields, truncated headers/payloads, invalid UTF-8, size limits, and unsupported statuses using in-memory streams. The test does not require or launch spdx-validator.exe. The offline PowerShell test is wired into both dependency inventory workflows. It has not been run while testing remains paused.


## P0.124 inventory result mapping

The ordered inventory identity/parser-result mapping is extracted into scripts/windows/SpdxInventoryMapping.psm1. Get-SpdxInventoryCsvColumns is the single twelve-column schema source; New-SpdxInventoryValidationRow validates the six package identity columns and six parser result fields and emits an ordered object. Validate-DependencyLicenseExpressions.ps1 uses that mapper and checks the emitted property sequence against the fixed schema before CSV export.

scripts/windows/Test-SpdxInventoryMapping.ps1 tests mapping, empty-field preservation, source row order, the exact CSV header and round-trip escaping, and rejection of missing columns. It uses synthetic PSCustomObjects and ConvertTo-Csv/ConvertFrom-Csv in memory; it does not launch Rust or access Cargo metadata. Both Windows inventory workflows run it before the Rust build. The test has not been run.

## P0.125 report and policy boundary

The report-policy projection is extracted into `scripts/windows/SpdxValidationReport.psm1`. It owns status grouping/order, the unchanged Markdown report lines, strict-failure selection (only `INVALID_SYNTAX` and `UNKNOWN_IDENTIFIER`), and the existing first-ten example formatting. `Validate-DependencyLicenseExpressions.ps1` remains the orchestrator and writes the same CSV and Markdown artifact paths.

`scripts/windows/Test-SpdxValidationReport.ps1` uses synthetic rows and pinned-catalogue-shaped metadata to cover sorted status counts, exact Markdown wording/line order, strict-failure inclusion/exclusion, row-order preservation, the ten-example limit, and missing-property rejection. Both Windows inventory workflows include the offline test before the Rust build. Test source is authored but has not been executed while testing remains paused.

## P0.126 PowerShell reference parser module

The legacy parser is extracted into `scripts/windows/SpdxPowerShellReferenceParser.psm1`. The module initializes its private identifier maps from the pinned JSON catalogue and exports only `Initialize-SpdxPowerShellReferenceParser` and `Invoke-SpdxExpressionValidation`. The validator continues to use it as the retained six-field reference oracle while Rust results are checked.

`scripts/windows/Test-SpdxPowerShellReferenceParser.ps1` loads the same pinned catalogue and checks representative six-field results for standard expressions, exceptions, custom references, deprecated and unknown identifiers, invalid syntax, legacy slash handling, de-duplication, status precedence, and state reset. Both Windows inventory workflows path-filter and invoke this test before the Rust build. It has been authored but not run under the active testing pause.

## P0.127 Rust batch process adapter

The external-process boundary is extracted into `scripts/windows/SpdxRustBatchAdapter.psm1`. It imports `SpdxValidatorProtocol.psm1`, constructs a redirected `ProcessStartInfo`, owns the Rust process lifecycle, sends each expression as a length-prefixed UTF-8 frame, reads six-field result records, rejects trailing output, checks exit status, and disposes the process.

The adapter receives its executable path and working directory explicitly; it does not depend on caller script-scope variables. `Test-SpdxRustBatchAdapter.ps1` checks process-start configuration, required arguments and missing-executable fail-fast behavior without launching a process or a Rust binary. Both Windows inventory workflows path-filter and invoke this offline test before Cargo build. It has been authored but not executed while testing remains paused.

## P0.128 golden compatibility module

The frozen G01-G20 case definitions, six-field result order, and field-by-field assertion logic are extracted into `scripts/windows/SpdxParserCompatibility.psm1`. It exports `Get-SpdxParserGoldenCases`, `Get-SpdxParserResultFields`, and `Assert-SpdxParserResult`. The assertion helper preserves the existing diagnostic formats for PowerShell golden mismatches, Rust golden mismatches, and Rust-versus-PowerShell inventory parity failures.

`scripts/windows/Test-SpdxParserCompatibility.ps1` checks the case count and G01-G20 order, six-field schema, self-consistency of each frozen case, and the exact context-specific mismatch diagnostics. Both Windows inventory workflows watch and invoke this offline test before Cargo build. It has been authored but not executed under the active testing pause.


## P0.129 PowerShell orchestration boundary

The existing Windows inventory orchestration now lives in `scripts/windows/SpdxValidatorOrchestration.psm1`. The stable `Validate-DependencyLicenseExpressions.ps1` workflow entrypoint delegates to this module. It composes the Rust batch adapter, retained PowerShell reference parser, compatibility fixtures, inventory mapping and report-policy modules without changing the Rust parser's six-field contract or existing CSV/report formats. The offline orchestration test is wired into both Windows inventory workflows but remains unexecuted during the testing pause.


## P0.131 empty expression batch compatibility

The Windows batch adapter explicitly allows an empty string element in its ordered expression array. This preserves G01, whose empty input represents missing Cargo license metadata, and allows the established zero-length UTF-8 frame to reach the Rust parser. A preflight regression checks PowerShell parameter binding without starting the validator process.


## P0.129-P0.131 exact-head validation

On PR #161 source head `faddbd9fa788ca972e48342ad4b7e83df0d3c450`, both Windows inventory workflows passed the orchestration/component preflight suite, standalone SPDX Rust release build, all 20 PowerShell goldens, all 20 Rust goldens and six-field parity across all 840 package rows. The empty G01 expression is accepted by the PowerShell batch adapter and transmitted through the existing zero-length frame. Both full inventory and nested regression workflows completed successfully. The separate LiveKit Windows workflow also completed its format/check/test/smoke/Clippy/release-link and WebRTC provenance steps successfully.


## P0.120-P0.131 merged validation

PR #161 merged to `main` as `47f5890cf2ebd840f2780a5988a687e72340b7be`. On final PR head `31f000fcc0e7f5cad666042e725d175794b33c28`, the full inventory and nested regression both passed the twenty PowerShell and twenty Rust six-field golden cases, plus Rust/PowerShell parity for all 840 inventory rows. Empty G01 is transported as a zero-length frame. The policy test keeps native build/link signals required for the two Windows PoCs and exempts only the standalone pure Rust validator CLI. Workflow syntax/actionlint and LiveKit Windows validation also passed. SPDX parsing does not make legal license compatibility decisions.

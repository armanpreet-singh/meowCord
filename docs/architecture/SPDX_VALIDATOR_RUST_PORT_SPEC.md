# SPDX Validator Rust Port Contract

**Task:** P0.116  
**Status:** P0.120-P0.131 implemented, validated on Windows workflows and merged in PR #161  
**Baseline:** `docs/p0-115-tooling-callgraph-contract-inventory.md` (architecture inventory) and `scripts/windows/Validate-DependencyLicenseExpressions.ps1`  
**Catalogue:** `scripts/windows/data/spdx-license-list-3.29.0.json`

## 1. Purpose and migration boundary

The first Rust tooling slice is the deterministic SPDX expression parser currently embedded in `scripts/windows/Validate-DependencyLicenseExpressions.ps1`. This task freezes the observable behavior before any implementation is moved.

The first port must replace only expression parsing and identifier validation. Keep the PowerShell workflow adapter responsible for importing `dependency-license-inventory.csv`, preserving package identity and row order, mapping parser results into `spdx-license-expression-validation.csv`, writing the Markdown report, and applying the existing strict-failure policy. Do not migrate the entire dependency inventory pipeline as part of this slice.

This is a compatibility port, not an opportunity to reinterpret package metadata or SPDX licensing semantics. In particular:

- A slash is not an implicit `OR`. Any expression containing `/` is classified as `NON_STANDARD_SEPARATOR` before tokenization.
- A syntactically valid `LicenseRef-` or `AdditionRef-` does not resolve the underlying package license text and is not legal approval.
- Do not change package expressions, SPDX data, review-queue dispositions, CSV columns, or workflow triggers in this task.
- Preserve the current output quirks until downstream consumers have been deliberately migrated. The current `UsedLicenseIds` field joins unique identifiers with ` AND/OR `; it does not preserve the original operator tree.

## 2. Pinned catalogue contract

The current parser reads the repository-pinned SPDX JSON file and rejects a catalogue whose `licenseListVersion` is not exactly `3.29.0`.

| Property | Baseline |
|---|---|
| Repository path | `scripts/windows/data/spdx-license-list-3.29.0.json` |
| SPDX License List version | `3.29.0` |
| File size | 56,055 bytes |
| Git blob SHA-1 | `6cd3d6ebf9167a45f07ba36237e0c9b620801744` |
| License identifiers | 740 |
| Exception identifiers | 86 |
| Upstream repository | `https://github.com/spdx/license-list-data` |
| Upstream tag | `v3.29.0` |
| Upstream commit | `31ba1a50e5397e00a304dbadc76531740e89ee48` |

The catalogue supplies identifier spelling and each entry's `deprecated` flag. Lookup must be exact-case: an identifier that differs in case from the catalogue entry is unknown, even if a case-insensitive map implementation could find a similar key. The catalogue version must be checked before parsing any package expression.

The counts and identity above describe the checked-in baseline, not a request to refresh SPDX data during the parser port.

## 3. Supported grammar and token rules

The current recursive-descent parser implements this precedence, from tightest to loosest:

```text
Expression    := OrExpression
OrExpression  := AndExpression ( "OR" AndExpression )*
AndExpression := WithExpression ( "AND" WithExpression )*
WithExpression:= Primary ( "WITH" ExceptionIdentifier )?
Primary       := Identifier | "(" OrExpression ")"
```

The grammar is deliberately narrower than a complete general-purpose SPDX document parser. Match the existing implementation:

- Operators are the exact uppercase tokens `AND`, `OR`, and `WITH`.
- `WITH` can follow one license identifier, including a custom `LicenseRef-` identifier. It cannot follow a parenthesized expression.
- A standard license identifier must exist in the catalogue's `licenses` array. A standard exception must exist in `exceptions`.
- A custom license reference is accepted only when it matches `^LicenseRef-[A-Za-z0-9.-]+$`.
- A custom exception reference is accepted after `WITH` when it matches either `^LicenseRef-[A-Za-z0-9.-]+$` or `^AdditionRef-[A-Za-z0-9.-]+$`.
- `AdditionRef-` is not accepted as a primary license identifier.
- Parentheses group expressions. Nested groups are supported.
- Tokens are parentheses or strings matching `[A-Za-z0-9][A-Za-z0-9.+-]*`. Characters between tokens must be whitespace; any other character sequence is invalid syntax.
- Leading, trailing, and inter-token whitespace are accepted. A null/empty/whitespace-only value is handled before tokenization as `NO_LICENSE_DECLARATION`.
- The slash check is performed before lexing and wins over other syntax checks whenever the expression contains `/`.

The grammar above is a behavioral description of the existing implementation. Do not broaden it to include unsupported SPDX constructs as part of a parity port.

## 4. Validation result contract

The parser returns these exact status strings:

| Status | Meaning in the current implementation |
|---|---|
| `VALID` | Grammar is accepted; all standard identifiers are present and not deprecated; no custom references were used. |
| `VALID_WITH_CUSTOM_REFERENCE` | Grammar is accepted and at least one custom LicenseRef/AdditionRef was used. A human must still match it to package evidence. |
| `DEPRECATED_IDENTIFIER` | At least one recognized license or exception identifier is deprecated. |
| `UNKNOWN_IDENTIFIER` | At least one identifier is absent from the pinned catalogue or has incorrect case. |
| `INVALID_SYNTAX` | Tokenization or parsing failed. |
| `NON_STANDARD_SEPARATOR` | The raw expression contains a slash. |
| `NO_LICENSE_DECLARATION` | The expression is null, empty, or whitespace-only. |

For a successfully parsed expression, status precedence is:

1. `UNKNOWN_IDENTIFIER`
2. `DEPRECATED_IDENTIFIER`
3. `VALID_WITH_CUSTOM_REFERENCE`
4. `VALID`

Thus an expression containing both an unknown and a deprecated identifier reports `UNKNOWN_IDENTIFIER`, while diagnostics can mention both. Syntax errors return `INVALID_SYNTAX` regardless of identifiers already encountered.

The parser result must expose these ordered fields, matching the PowerShell object's meaning:

| Field | Required behavior |
|---|---|
| `ValidationStatus` | One of the seven exact status strings above. |
| `UsedLicenseIds` | Unique recognized standard license IDs, in first-seen order, joined with literal ` AND/OR `. This field does not retain actual operators or grouping. |
| `UsedExceptionIds` | Unique recognized standard exception IDs, in first-seen order, joined with `;` (semicolon, with no surrounding spaces). |
| `CustomLicenseRefs` | Unique custom license references, first-seen order, joined with `;`. |
| `CustomExceptionRefs` | Unique custom exception references, first-seen order, joined with `;`. |
| `Diagnostics` | Exact user-facing diagnostic text and ordering described below. |

For `INVALID_SYNTAX`, the PowerShell parser can return identifiers accumulated before the failure. Preserve these partial fields. For `NO_LICENSE_DECLARATION` and `NON_STANDARD_SEPARATOR`, all four identifier fields are empty.

Diagnostic compatibility:

- No declaration: `Cargo metadata does not declare a license expression.`
- Slash expression: `The expression contains '/'. Cargo package metadata commonly uses this legacy separator, but it is not SPDX AND/OR syntax and requires source-text review.`
- Unknown identifiers: `Unknown SPDX identifiers: <unique IDs in first-seen order>.`
- Deprecated identifiers: `Deprecated SPDX identifiers: <unique IDs in first-seen order>.`
- Custom references: `Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text.`
- If more than one of the unknown/deprecated/custom conditions applies, append those diagnostic sentences in that order, separated by one space.
- If none applies after a successful parse: `SPDX expression syntax and identifiers match the pinned SPDX License List.`
- On invalid syntax, preserve the parser's current error wording, including whether it reports a token, end-of-expression, or unexpected character sequence. The golden cases below lock representative messages.

The PowerShell consumer writes these parser fields alongside package identity fields in `spdx-license-expression-validation.csv`. Its column order is:

```text
Project,Kind,Name,Version,PackageId,LicenseExpression,ValidationStatus,UsedLicenseIds,UsedExceptionIds,CustomLicenseRefs,CustomExceptionRefs,Diagnostics
```

The consumer's strict-failure set is exactly `INVALID_SYNTAX` and `UNKNOWN_IDENTIFIER`. Do not silently make `DEPRECATED_IDENTIFIER`, `NON_STANDARD_SEPARATOR`, `NO_LICENSE_DECLARATION`, or `VALID_WITH_CUSTOM_REFERENCE` fatal in this port.

## 5. Behavior-derived golden case matrix

These expectations are derived by tracing the current PowerShell implementation and its pinned catalogue. **They have not been executed as a new test suite.** They are proposed frozen goldens for use when the owner lifts the testing deferral. The Rust implementation must match all result fields, not merely the status.

| ID | Input expression | Expected status | Expected non-empty identifier fields / notable result |
|---|---|---|---|
| G01 | empty string | `NO_LICENSE_DECLARATION` | All identifier fields empty; no-declaration diagnostic. |
| G02 | `"  \t "` | `NO_LICENSE_DECLARATION` | All identifier fields empty; same diagnostic as G01. |
| G03 | `MIT OR Apache-2.0` | `VALID` | `UsedLicenseIds = MIT AND/OR Apache-2.0`; valid diagnostic. |
| G04 | `(MIT OR Apache-2.0) AND Unicode-3.0` | `VALID` | `UsedLicenseIds = MIT AND/OR Apache-2.0 AND/OR Unicode-3.0`; checks grouping and precedence. |
| G05 | `Apache-2.0 WITH LLVM-exception` | `VALID` | `UsedLicenseIds = Apache-2.0`; `UsedExceptionIds = LLVM-exception`. |
| G06 | `LicenseRef-Slint-Royalty-free-2.0 OR MIT` | `VALID_WITH_CUSTOM_REFERENCE` | `UsedLicenseIds = MIT`; `CustomLicenseRefs = LicenseRef-Slint-Royalty-free-2.0`. |
| G07 | `MIT WITH AdditionRef-third-party` | `VALID_WITH_CUSTOM_REFERENCE` | `UsedLicenseIds = MIT`; `CustomExceptionRefs = AdditionRef-third-party`. |
| G08 | `MIT WITH LicenseRef-exception` | `VALID_WITH_CUSTOM_REFERENCE` | `UsedLicenseIds = MIT`; `CustomExceptionRefs = LicenseRef-exception`. |
| G09 | `AGPL-1.0` | `DEPRECATED_IDENTIFIER` | `UsedLicenseIds = AGPL-1.0`; deprecated diagnostic names `AGPL-1.0`. |
| G10 | `Apache-2.0 WITH Nokia-Qt-exception-1.1` | `DEPRECATED_IDENTIFIER` | `UsedLicenseIds = Apache-2.0`; `UsedExceptionIds = Nokia-Qt-exception-1.1`; deprecated diagnostic names the exception. |
| G11 | `Not-A-Real-SPDX-License` | `UNKNOWN_IDENTIFIER` | Unknown diagnostic names `Not-A-Real-SPDX-License`. |
| G12 | `mit` | `UNKNOWN_IDENTIFIER` | Lowercase identifier is not accepted as the exact-case `MIT` catalogue entry; unknown diagnostic names `mit`. |
| G13 | `Apache-2.0 AND` | `INVALID_SYNTAX` | `UsedLicenseIds = Apache-2.0`; diagnostic: `Expected a license identifier or opening parenthesis.` |
| G14 | `(MIT OR Apache-2.0) WITH LLVM-exception` | `INVALID_SYNTAX` | The two license IDs remain in `UsedLicenseIds`; diagnostic: `WITH may only follow a single license identifier, not a parenthesized expression.` |
| G15 | `MIT/Apache-2.0` | `NON_STANDARD_SEPARATOR` | All identifier fields empty; slash diagnostic. |
| G16 | `MIT OR MIT` | `VALID` | `UsedLicenseIds = MIT`; duplicates are removed in first-seen order. |
| G17 | `MIT:Apache-2.0` | `INVALID_SYNTAX` | Identifier fields empty because lexing fails before parsing; diagnostic: `Unexpected character sequence ':'.` |
| G18 | `MIT OR OR Apache-2.0` | `INVALID_SYNTAX` | `UsedLicenseIds = MIT`; diagnostic: `Expected a license identifier but found 'OR'.` |
| G19 | `AdditionRef-third-party` | `UNKNOWN_IDENTIFIER` | AdditionRef is not a primary license reference; unknown diagnostic names the identifier. |
| G20 | `AGPL-1.0 OR Not-A-Real-SPDX-License` | `UNKNOWN_IDENTIFIER` | `UsedLicenseIds = AGPL-1.0`; diagnostics mention unknown first and deprecated second. |

When converting this table into machine-readable fixtures, record the full six-field parser result for every case, including exact diagnostics and empty strings. The current inline PowerShell smoke tests assert only expected status for seven expressions; they do not establish complete record parity.

## 6. Rust boundary and staged integration

The Rust core should be a deterministic library boundary, conceptually:

```text
validate_expression(expression, pinned_catalogue) -> SpdxValidationRecord
```

The record should use a typed status enum and ordered collections internally. Formatting into the legacy PowerShell fields happens at the adapter boundary, using the exact separators and diagnostics above. Keep parsing independent of filesystem discovery, CSV I/O, Windows APIs, network access, and workflow orchestration.

Required implementation sequence after testing resumes:

1. **Freeze goldens:** Convert G01–G20 into machine-readable fixtures containing every result field and exact diagnostic. Confirm any catalogue-dependent expectation from the pinned JSON.
2. **Implement the pure parser:** Load only the pinned catalogue version; implement the grammar, case sensitivity, status precedence, partial-result behavior and deterministic first-seen de-duplication.
3. **Prove parser parity:** Run the Rust goldens and compare each full result to the frozen PowerShell reference output.
4. **Integrate behind the adapter:** Keep PowerShell CSV import/export, package identity mapping, report writing and strict-failure policy unchanged. Invoke the Rust boundary once per expression or through a documented batch interface.
5. **Prove repository-level parity:** On the same input inventory, compare all rows and all twelve CSV columns in order, compare status counts and strict-failure examples, and require zero unexplained differences before making Rust authoritative.
6. **Retire old parser code only after parity:** Preserve the PowerShell adapter and historical evidence workflow until exact-head Windows validation and the established regression workflow prove the new path.

A failure to load the pinned catalogue, a catalogue-version mismatch, or a Rust process failure must fail closed. It must never turn into `VALID`, an empty successful result, or a silent fallback that changes status.

## 7. Dependency and legal-review gate

This document does not approve a Rust crate or a third-party dependency. A direct dependency must be declared and reviewed even when the same crate appears transitively in an unrelated PoC lockfile. The repository-specific crate-placement, `serde_json` candidate, and third-target dependency-inventory decision is recorded in [`SPDX_TOOLING_CRATE_INTEGRATION.md`](SPDX_TOOLING_CRATE_INTEGRATION.md). Do not add or update Cargo manifests/lockfiles in this documentation task.

## 8. Explicit non-goals

- No Rust source, CLI, Cargo manifest, lockfile, dependency, PowerShell script, workflow, artifact schema, or package expression changes.
- No SPDX catalogue refresh or upstream network lookup at runtime.
- No automatic conversion of slash-separated expressions to `OR`.
- No inference that syntax validation resolves a LicenseRef, determines the applicable source license, establishes compatibility, or grants legal approval.
- No tests, Actions runs, CI jobs, or pull request creation while the owner-requested testing deferral remains active.

## 9. Exit criteria for P0.116

P0.116 is complete when this contract is linked from the tooling strategy, call-graph inventory, roadmap and development handoff; the active branch contains only the documentation changes described above; and no validation or PR-triggered workflow has been started. Rust implementation remains a later task gated on the owner's testing decision.


## P0.120 implementation status

The parser core is implemented in `tools/spdx-validator/src/lib.rs`. The crate uses a deterministic TSV projection of the canonical pinned SPDX 3.29.0 JSON catalogue, generated by `tools/spdx-validator/scripts/Export-SpdxCatalogue.ps1`, so the first implementation has zero third-party dependencies. The batch binary uses length-prefixed UTF-8 frames and returns the six fields in this document's order.

Historical P0.120 checkpoint: the twenty P0.116 goldens were authored but had not yet been run. P0.121 subsequently connected the PowerShell adapter to the Rust batch binary, and P0.132 enabled the Rust unit suite in both Windows inventory workflows. On PR #163 exact head, nested inventory regression [52519253302](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253302) and full inventory [52519253201](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253201) both passed, including the locked Rust unit tests, release build, parser goldens and six-field parity across all 840 inventory rows.


## P0.121 Rust adapter integration status

The PowerShell adapter now calls the standalone batch executable using the framing protocol defined in SPDX_TOOLING_CRATE_INTEGRATION.md. It batches G01-G20 followed by every inventory expression, validates exactly six output fields per input, and fails closed on malformed frames, process errors, unsupported statuses, or trailing output.

The adapter checks the Rust implementation against all six frozen fields for every golden. It also compares all six fields for every package row against the retained PowerShell implementation before allowing Rust results to populate the unchanged CSV schema. On P0.132 PR #163 exact head, both inventory workflows completed this gate successfully for all 840 rows. This validates parity for the tested inventory snapshot, not legal compatibility or approval.

The two established Windows inventory workflows now include a cargo build --release --locked step for tools/spdx-validator/Cargo.toml. The CLI flushes after each record so the adapter can stream safely. No workflow was started for P0.121, no PR was created, and no build/test/format/Clippy result is claimed.


## P0.122 CLI protocol coverage

The batch CLI now contains unit-test source for the framing contract: clean EOF between records, zero-length frames, multiple frames in order, one-byte fragmented reads, retry after an interrupted first read, truncated length/payload rejection, invalid UTF-8 rejection, the 1 MiB input limit, UTF-8 output framing, and exact six-field output ordering including standard and custom identifier fields.

These tests exercise the transport/serialization layer separately from the P0.116 expression parser goldens. They have been authored but not executed. Testing remains deferred; no validation result is implied.


## P0.123 PowerShell protocol adapter module

The PowerShell byte-framing boundary is now implemented in scripts/windows/SpdxValidatorProtocol.psm1 and imported by Validate-DependencyLicenseExpressions.ps1. The module exposes frame read/write and six-field record-read functions; process creation, inventory row mapping, and exit-code handling remain in the validator script.

A separate scripts/windows/Test-SpdxValidatorProtocol.ps1 uses in-memory streams to cover zero-length and UTF-8 frames, sequential frame order, six-field record mapping, truncated headers/payloads, invalid UTF-8, input/output size limits, and unsupported status rejection. It does not require a compiled Rust executable. Both Windows inventory workflows include this offline PowerShell test before the Rust build. The test has been authored, not executed.


## P0.124 Inventory mapping and CSV schema boundary

The PowerShell package-row mapping is now implemented in scripts/windows/SpdxInventoryMapping.psm1. The module declares the twelve CSV columns in one ordered list and joins six package identity columns to the six parser result fields without altering values. Missing source fields are rejected. The validator imports the module and verifies the constructed row's property order against the schema before Export-Csv.

The offline test script scripts/windows/Test-SpdxInventoryMapping.ps1 verifies package identity/result field mapping, preservation of empty values, row order, exact twelve-column CSV header, CSV round-trip escaping, and missing-field failures. It does not need the Rust executable. Tests are authored but unexecuted.

## P0.125 PowerShell report-policy extraction

The adapter boundary is now split into small PowerShell modules. `SpdxInventoryMapping.psm1` preserves the twelve-column inventory row projection. `SpdxValidationReport.psm1` preserves the status grouping/order, Markdown report text, strict-failure set (`INVALID_SYNTAX` and `UNKNOWN_IDENTIFIER`), and first-ten example formatting. The validator continues to orchestrate the Rust/PowerShell parity gate, CSV export, report file writing, and the final fail-closed exception.

`Test-SpdxValidationReport.ps1` covers the report lines and strict-failure policy with synthetic data. It is included in both inventory workflows before the Rust build, but has not been executed. The extraction is a responsibility-boundary change only; it does not alter SPDX semantics, CSV/report filenames, status precedence, or licensing review decisions.

## P0.126 retained PowerShell reference parser extraction

The behavior-preserving PowerShell parser has moved from the top-level validator script into `scripts/windows/SpdxPowerShellReferenceParser.psm1`. Catalogue initialization is explicit through `Initialize-SpdxPowerShellReferenceParser -SpdxData $spdxData`; per-expression evaluation remains `Invoke-SpdxExpressionValidation`. Parser helper functions and mutable token/result state are private to the module. The adapter still runs the frozen G01-G20 full-result assertions and compares all six fields for each inventory row against this reference before accepting Rust output.

The independent `Test-SpdxPowerShellReferenceParser.ps1` uses the pinned JSON catalogue and covers representative grammar, catalogue, diagnostic and state-reset behavior without requiring a Rust executable. Both Windows inventory workflows include its path filters and invoke it before the Rust build. Test source is authored but unexecuted. No parser grammar, status precedence, diagnostic wording, CSV/report contract, or strict-failure policy was intentionally changed.

## P0.127 Rust process adapter extraction

The process boundary is now isolated in `scripts/windows/SpdxRustBatchAdapter.psm1`. Its exported `Invoke-SpdxRustValidationBatch` takes three explicit inputs: the ordered expression array, Rust executable path, and working directory. `New-SpdxRustProcessStartInfo` centralizes the redirected standard-stream settings. The module imports the existing protocol module and owns process start, framed request/response exchange, trailing-byte rejection, exit-code handling, kill-on-error cleanup, and disposal.

The top-level validator no longer contains the process lifecycle implementation or directly imports the framing module. It calls the adapter module and retains golden assertions, six-field parity comparisons, package-row projection, CSV/report orchestration and strict-failure policy. The 1 MiB request limit, 4 MiB response-field limit and six-field ordering are unchanged.

`Test-SpdxRustBatchAdapter.ps1` checks process-start configuration, argument validation and missing-executable fail-fast behavior without launching any process. Both inventory workflows include it before the Rust build. The source has not been executed; no process-level runtime validation is claimed.

## P0.128 golden compatibility boundary

The parser compatibility contract is now centralized in `scripts/windows/SpdxParserCompatibility.psm1`. It returns the canonical G01-G20 input/expected-result objects, exposes the ordered six-field result schema, and performs the field-by-field comparison used for the retained PowerShell golden assertions, Rust golden assertions, and per-inventory Rust/PowerShell parity gate.

The helper preserves each existing mismatch diagnostic, including the golden ID/expression, exact field, and package ID where applicable. The validator remains responsible for running comparisons in the established order and stopping before inventory CSV/report output when a mismatch occurs.

`Test-SpdxParserCompatibility.ps1` checks the frozen fixture count/order, the six-field contract, case completeness, and exact mismatch messages for all three contexts. Both Windows workflows include it before Cargo build. Test source is authored but not executed; no Rust parser behavior or SPDX golden expectation was changed.


## P0.129 PowerShell orchestration boundary

`scripts/windows/SpdxValidatorOrchestration.psm1` now owns the existing Windows-side validation sequence and composes the specialized modules. It preserves the established order of pinned-catalogue initialization, PowerShell full-result goldens, Rust batch execution, Rust full-result goldens, per-package six-field parity, inventory projection, twelve-column schema assertion, CSV/Markdown output and strict-failure reporting. The production entrypoint retains its two parameters and delegates to the module.

`Test-SpdxValidatorOrchestration.ps1` covers the exported surface and early input failures without building or launching the Rust validator. Both established Windows inventory workflows invoke it before release build. The test is authored but unexecuted. No parser grammar, result fields, CSV/report contracts, SPDX package disposition or direct dependency changed.


## P0.131 zero-length input expression binding

The frozen G01 case uses an empty SPDX expression to represent missing Cargo license metadata. The PowerShell adapter must preserve that empty string as one batch element rather than dropping or rejecting it. `Invoke-SpdxRustValidationBatch` now marks its `[string[]]$Expressions` parameter with both `AllowEmptyCollection` and `AllowEmptyString`. The existing protocol writer encodes an empty expression as a valid four-byte zero-length frame; the Rust parser returns the existing `NO_LICENSE_DECLARATION` six-field result. The adapter preflight regression verifies that an array containing an empty string passes parameter binding and reaches executable-path validation without launching the child process. Runtime parity remains gated on the exact-head Windows regression.


## P0.129-P0.131 final validation and merge result

PR #161 merged to `main` as `47f5890cf2ebd840f2780a5988a687e72340b7be`. Final PR head was `31f000fcc0e7f5cad666042e725d175794b33c28`.

The final nested inventory regression and full Dependency License Inventory both passed all twenty PowerShell reference goldens and all twenty Rust goldens. The Rust implementation matched the retained PowerShell parser for all 840 inventory rows across the six-field result contract. The empty G01 expression survived PowerShell parameter binding and the zero-length UTF-8 batch frame. Inventory projection, twelve-column CSV schema, Markdown reporting, strict-failure behavior, native-signal policy and package review queue all passed. The policy test preserves required native evidence for the Slint/Tokio and LiveKit application targets and exempts only the standalone pure Rust CLI.

Final-head run links: regression [52513621613](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621613); full inventory [52513621743](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621743); workflow syntax/actionlint [52513621636](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621636); LiveKit Windows [52513621969](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621969); MergeGuard [52513621737](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621737). All completed successfully.

This is parser and dependency-evidence validation only. It does not infer legal compatibility or approve the remaining P1 human license reviews.


## P0.132 parser depth limit and Windows Rust test execution

PR [#163](https://github.com/armanpreet-singh/meowCord/pull/163) merged as `09c76eaf8b4098061b300c4374d57971251d7c71`. The Rust parser now caps nested parenthesized groups at 128 and returns a deterministic `INVALID_SYNTAX` result beyond that boundary. Both Windows inventory workflows execute `cargo test --locked` before the standalone release build.

The exact PR-head nested regression [52519253302](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253302), full Dependency License Inventory [52519253201](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253201), workflow syntax/actionlint [52519253358](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253358), LiveKit Windows [52519253183](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253183), and MergeGuard [52519253191](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253191) all passed. The added nesting boundary/stress tests ran successfully in both inventory workflows. This does not satisfy physical two-client voice acceptance.

## P0.133 bounded pinned catalogue cardinality

The supported SPDX 3.29.0 TSV projection is fixed at 740 license identifiers and 86 exception identifiers. `Catalogue::from_tsv` now verifies these exact declared counts before calling `HashMap::with_capacity`, preventing malformed or corrupted header counts from triggering arbitrary reservations. Regression tests cover the loaded pinned cardinalities, `usize::MAX` in either count field, and off-by-one count mismatches.

This change does not alter catalogue contents, parsing grammar, identifier status, output fields, adapter protocol, inventory schema or licensing interpretation. P0.133 was merged in PR #164; post-merge full inventory [52529124097](https://github.com/armanpreet-singh/meowCord/actions/runs/52529124097) and nested regression [52529124020](https://github.com/armanpreet-singh/meowCord/actions/runs/52529124020) both passed.


## P0.133-P0.134 current catalogue input hardening

P0.133 merged in PR [#164](https://github.com/armanpreet-singh/meowCord/pull/164) as `302219477ff17f446fd85074cee67b0284089955`. It requires the exact SPDX 3.29.0 projection cardinality of 740 license identifiers and 86 exception identifiers before using header counts as map capacities. The post-merge full inventory [52529124097](https://github.com/armanpreet-singh/meowCord/actions/runs/52529124097) and nested regression [52529124020](https://github.com/armanpreet-singh/meowCord/actions/runs/52529124020) both passed.

P0.134 adds per-category row ceilings during TSV parsing. After validating the header and row syntax, the loader preserves duplicate-identifier diagnostics, then rejects any new license or exception row when its category map already contains the declared maximum number of entries. Thus excess unique rows are rejected before insertion and cannot grow either map past the fixed supported cardinality. Regression coverage includes an excess license row, an excess exception row, and duplicate-ID diagnostic precedence. No pinned catalogue row, parser grammar, identifier result, six-field output, process protocol, or inventory schema changes. Exact implementation head `adfa95e67f0fab0ddd6b40bceda218c7a1c45efe` passed full Dependency License Inventory [52533974856](https://github.com/armanpreet-singh/meowCord/actions/runs/52533974856), nested regression [52533974725](https://github.com/armanpreet-singh/meowCord/actions/runs/52533974725), LiveKit Windows [52533974687](https://github.com/armanpreet-singh/meowCord/actions/runs/52533974687), and MergeGuard [52533974591](https://github.com/armanpreet-singh/meowCord/actions/runs/52533974591).


## P0.135 serialized catalogue byte limit

`Catalogue::from_tsv` rejects an input larger than 65,536 UTF-8 bytes before reading the header or allocating lookup maps. The pinned SPDX 3.29.0 TSV is 17,713 bytes, leaving room for ordinary catalogue maintenance while bounding malformed or corrupted source input. Unit regressions verify that the limit is measured in bytes (including multibyte UTF-8), that an input of exactly 65,536 bytes reaches normal content validation, and that the pinned catalogue remains within the cap. This is an input-resource guard only: it does not alter the pinned data, catalogue cardinalities, parser grammar, validation statuses, six-field record, batch protocol, inventory schema, or legal interpretation. Exact-head Windows validation is pending.

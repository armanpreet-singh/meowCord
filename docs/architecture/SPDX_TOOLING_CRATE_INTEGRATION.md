# SPDX Tooling Crate and Dependency-Inventories Integration Decision

**Task:** P0.117  
**Status:** Packaging and inventory integration specified; crate implementation not started  
**Depends on:** P0.115 workflow/artifact inventory and P0.116 parser behavior contract  
**Canonical parser contract:** [`SPDX_VALIDATOR_RUST_PORT_SPEC.md`](SPDX_VALIDATOR_RUST_PORT_SPEC.md)

## 1. Decision

When implementation is authorized, place the SPDX validator in a **standalone repository tooling crate** at:

```text
tools/spdx-validator/
  Cargo.toml
  Cargo.lock
  src/
    lib.rs
    main.rs
```

The crate is a developer/CI utility, not a product dependency. Keep it outside both application PoCs and outside their dependency trees. Set `publish = false`. The Rust library owns deterministic catalogue loading, tokenization, parsing, identifier/status evaluation and typed results. A thin CLI provides a batch interface to the existing PowerShell adapter.

The PowerShell adapter continues to own Cargo inventory CSV import, original package identity and row-order preservation, final CSV serialization, Markdown reporting and the strict-failure policy. The tool must process the complete input batch before PowerShell applies the current strict-failure set (`INVALID_SYNTAX` and `UNKNOWN_IDENTIFIER`).

This layout avoids coupling the application PoCs to a repository audit utility and gives the validator its own lockfile, package identity, build entrypoint and inventory row.

## 2. Repository facts behind the decision

The current repository has two intentionally isolated Rust manifests:

| Project | Manifest | Direct dependencies |
|---|---|---|
| Slint/Tokio PoC | `poc/slint-tokio-windows/Cargo.toml` | `slint = 1.19.1`, `tokio` and build dependency `slint-build = 1.19.1` |
| LiveKit Windows PoC | `poc/livekit-windows/Cargo.toml` | `livekit = 0.12.2`, `tokio` |

Neither manifest declares `serde_json` directly. Both lockfiles contain the same transitive `serde_json 1.0.154` package record and checksum:

```text
version: 1.0.154
checksum: e7e9cc8b1b85264074fbcc02a88680c4096b1e47df8f739dceb03bf482f04bd6
dependencies: itoa, memchr, serde, serde_core, zmij
```

The two lockfiles also contain matching records for those listed dependency versions and checksums. This establishes that the package version is already present in both resolved PoC graphs. It does **not** make it a declared direct dependency of either PoC, and it does not authorize copying it into a new crate without the appropriate package-level provenance and license/notice review.

A search of the current `docs/P1_HUMAN_LICENSE_REVIEW_INDEX.md` found no dedicated `serde_json` row. That absence is not a license finding, approval, or proof that all evidence requirements are complete. The new tooling project must be represented in the generated dependency inventory and go through the same evidence and classification process as any other Cargo project.

## 3. Deserialization dependency choice

The preferred initial implementation uses the `serde_json` crate's `Value` API to read the pinned catalogue and serialize the batch CLI protocol. This can keep the new manifest to one direct third-party dependency:

```toml
[dependencies]
serde_json = "=1.0.154"
```

This is a **candidate manifest shape**, not an approved dependency addition. The exact version is selected as a reuse candidate because that version and checksum already occur in both current lockfiles. Before adoption, the package's published archive, package-local license/notice files, checksum and resolved dependency closure still need to be captured or linked to adequate existing evidence and reviewed under the repository's normal process. Do not add a separate direct `serde` dependency merely to derive data structures; the proposed approach can use `serde_json::Value` and explicit field validation.

Do not replace JSON deserialization with an ad-hoc hand-written JSON parser to avoid dependency review. The catalogue is structured data; a bespoke partial JSON parser would add a second parser implementation and a new correctness risk. Conversely, do not assume `serde_json` is legally cleared merely because it is transitively present in the PoC locks.

## 4. Required inventory integration

The inventory exporter currently hard-codes two Cargo targets in `scripts/windows/Export-DependencyLicenseInventory.ps1`: `slint-tokio` and `livekit-windows`. It runs `cargo metadata --all-features --locked` and target-filtered Windows metadata for each target, then writes package identity, license/evidence and native-build rows. The two relevant workflows also enumerate these same two manifests/lockfiles explicitly.

A separate tooling crate will otherwise be invisible to the established inventory and regression process. Before the parser depends on it, the implementation change must update all of the following:

| Integration point | Required change |
|---|---|
| Inventory target list | Add a third isolated target, with a distinct project key such as `spdx-validator`, manifest `tools/spdx-validator/Cargo.toml`, and package name fixed by the new manifest. |
| Dependency License Inventory workflow | Add the tooling manifest/lockfile and crate source paths to both relevant push and pull-request path filters. Add a locked `cargo fetch` step for the tooling manifest. |
| Inventory generation | Ensure the exporter runs locked Cargo metadata for the third manifest and carries its packages through the existing license/evidence and native-footprint output generation. Do not fold its dependencies into either application project's package identity. |
| Regression workflow | Add the new manifest/lockfile path filters and locked fetch/inventory coverage so the parser dependency graph cannot drift without the existing regression pipeline noticing. |
| Rust validation workflow/step | Add a Windows MSVC check/test/build step for the standalone tool when testing resumes. This is separate from the LiveKit and Slint product PoC builds. |
| Evidence/review queue | Capture package archive/license/notice evidence for newly introduced dependency rows; preserve the existing project + `PackageId` join semantics and leave all human dispositions human-owned. |
| Documentation | Update the dependency inventory report's “two isolated PoCs” description to distinguish the two app PoCs from the standalone tooling project. |

The main dependency inventory workflow currently has long, package-specific evidence sections tied to the two PoC lockfiles. The new tool project must not be assumed covered merely because the workflow trigger watches its manifest. The generated inventory, evidence capture, SPDX validation and review-queue regression must actually consume its third target. Any special evidence exporter needed for a package should be added only after inspecting the generated row and missing evidence, not preemptively.

The new project's native-build rows must remain tagged with the tooling project key. They are metadata about building the validator utility, not proof that those dependencies are shipped in the meowCord application.

## 5. CLI adapter contract

The initial CLI should be batch-oriented so PowerShell launches it once per inventory, not once per package row. Proposed protocol:

- CLI argument identifies the repository-pinned SPDX catalogue path.
- Standard input carries UTF-8 JSON Lines. Each line contains an integer `ordinal` and the raw `expression` string (empty string when the CSV field is null).
- Standard output emits exactly one UTF-8 JSON Lines record for each input record, in the same order, carrying the ordinal and all six parser result fields from P0.116.
- The Rust process loads and validates the catalogue once for the batch.
- An expression-level result such as `INVALID_SYNTAX`, `UNKNOWN_IDENTIFIER`, `NON_STANDARD_SEPARATOR` or `NO_LICENSE_DECLARATION` is ordinary output data, not a CLI process crash.
- Catalogue read/parse failure, wrong catalogue version, invalid input record, output write failure or an internal process error produces a non-zero process exit. It must never silently return `VALID` or fall back to a different catalogue.
- PowerShell verifies every input ordinal has exactly one corresponding output record before writing its existing CSV. It then applies the existing strict-failure policy.

This boundary keeps package names, versions, project labels, package IDs and CSV schema out of the parser. It also preserves the current output order and ensures parser results can be compared one-for-one with the P0.116 goldens and current PowerShell implementation.

The final field names and JSON spelling should be fixed in the CLI implementation before the first adapter integration. They must map losslessly to the P0.116 six-field `SpdxValidationRecord`; do not create a second source of status or diagnostic semantics.

## 6. Build, reproducibility and platform boundaries

- Keep the tooling crate independent of the product application manifests. Do not add it to either PoC's `[dependencies]`.
- Check in its `Cargo.lock` and use `--locked` in every automation invocation.
- Do not introduce a root Cargo workspace as a side effect of this migration.
- The parser/library code must remain cross-platform and free of Windows APIs. A Windows MSVC job is still required for repository-level acceptance because the existing dependency inventory and release evidence run on Windows.
- Use only the checked-in SPDX 3.29.0 catalogue at runtime. The executable must not fetch SPDX data over the network.
- Keep the PowerShell adapter until full parser parity and artifact/queue parity are established. Do not remove the current parser or its historical smoke cases in the first integration.
- Do not claim the CLI is a shipping application binary or include it in public product distribution.

## 7. Gates before implementation

1. Owner lifts the existing testing/CI deferral.
2. Confirm the exact `serde_json` archive/checksum/license/notice evidence and complete any required human review. Reuse of an existing locked version is not itself approval.
3. Create the standalone crate and its locked dependency graph; add it as a third target in the inventory pipeline and regression workflow.
4. Freeze and execute all P0.116 goldens against the existing PowerShell implementation; store the full result records.
5. Implement the Rust library and batch CLI; execute the same goldens and compare every field and diagnostic.
6. Integrate the CLI behind the unchanged PowerShell CSV/report adapter.
7. Compare all package rows, the twelve existing CSV columns, row order, status counts, strict-failure examples, review-queue rows and artifact hashes on identical inventory inputs.
8. Only after exact-head Windows validation and repeated parity may the Rust parser become authoritative. Retiring the PowerShell parser is a separate reviewed step.

## 8. Explicit non-goals for P0.117

- No Rust source or CLI created.
- No `Cargo.toml` or `Cargo.lock` created or edited.
- No direct dependency added or dependency version updated.
- No application PoC manifest, lockfile or workflow changed.
- No change to PowerShell parser logic, CSV fields, artifact schemas, package license expressions or P1/P2/P3 review dispositions.
- No claim that `serde_json` or any other third-party package is approved for use.
- No tests, builds, Actions runs or PR creation while the owner-requested testing deferral remains in force.

## 9. Exit criteria

P0.117 is complete when this standalone-crate and inventory-integration decision is linked from the P0.116 parser contract, tooling strategy, call-graph inventory, roadmap and development handoff; the active branch contains documentation-only changes; and no code, dependency, build, test or PR workflow has been started.


## P0.118 testing deferral lifted

The owner explicitly lifted the previous testing/CI/PR deferral on 2026-12-29. The current validation sequence is recorded in [`TESTING_RESUMPTION_CHECKPOINT.md`](../TESTING_RESUMPTION_CHECKPOINT.md). This supersedes the earlier planning assumption that P0.116 golden execution must remain postponed; the dependency and legal-review gates in this document remain in force.

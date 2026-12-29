# meowCord SPDX Validator

A standalone, unpublished Rust library for deterministic validation of Cargo SPDX license-expression metadata.

## Scope

The library owns only expression tokenization, parsing, exact-case identifier lookup, de-duplication, status selection, and the six parser result fields. It does not read Cargo metadata/CSV files, write the review queue, infer legal compatibility, resolve custom references to actual license texts, or make a package license decision.

The PowerShell inventory adapter remains authoritative for CSV row identity/order, report generation, and the existing strict-failure set (`INVALID_SYNTAX` and `UNKNOWN_IDENTIFIER`). The batch CLI and PowerShell handoff are a separate integration step.

## Pinned data

- Canonical source: `../../scripts/windows/data/spdx-license-list-3.29.0.json`
- SPDX License List: 3.29.0
- Upstream repository: `https://github.com/spdx/license-list-data`
- Upstream tag: `v3.29.0`
- Upstream commit: `31ba1a50e5397e00a304dbadc76531740e89ee48`
- Canonical JSON Git blob SHA-1: `6cd3d6ebf9167a45f07ba36237e0c9b620801744`
- Projected catalogue: `data/spdx-license-list-3.29.0.tsv`
- Projected rows: 740 license identifiers and 86 exception identifiers.

The TSV is a deterministic projection of only `licenseListVersion`, each `licenses[].id/deprecated`, and each `exceptions[].id/deprecated`. It is generated from the pinned JSON, not downloaded independently. The Rust loader checks its version, row structure, uniqueness, and exact declared counts before accepting it.

## Dependency policy

This crate intentionally has zero third-party dependencies. The parser core therefore does not add `serde_json` (or any other crate) as a direct dependency. This avoids expanding the application dependency graph for a repository-only validator. A future CLI/inventory adapter must keep this property unless a separate reviewed decision approves dependencies.

## API

- `Catalogue::from_tsv` parses and validates the compact pinned catalogue.
- `pinned_catalogue` lazily loads the checked-in catalogue once per process.
- `validate_expression` validates one expression and returns `SpdxValidationRecord`.

The record preserves the PowerShell names' meaning. In particular, `used_license_ids` uses the legacy ` AND/OR ` separator and does not preserve operators/grouping; exception and custom-reference fields use semicolons with no spaces.

## Golden coverage

The crate contains the full twenty-case P0.116 golden matrix under `#[cfg(test)]`. These tests have been authored but have **not** been run, in accordance with the current testing pause. No build, format, test, Clippy, CI, or PR validation has been performed for this implementation branch.

## Build and test status

Not validated. Testing/CI is currently deferred by owner instruction.

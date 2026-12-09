# P0.59 objc2-core-text 0.3.2 archive and source evidence

**Status:** In progress. Four package-specific PowerShell scripts and six Windows dependency-inventory gates have been added on `audit/p0-59-objc2-core-text-0-3-2-evidence`. Final Windows execution and artifact verification are pending.

## Selected dependency identity

P0.59 covers both matching P0.17 standard-SPDX rows for `objc2-core-text 0.3.2`:

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `0cde0dfb48d25d2b4862161a4d5fcc0e3c24367869ad306b0c9ec0073bfed92d` |
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `0cde0dfb48d25d2b4862161a4d5fcc0e3c24367869ad306b0c9ec0073bfed92d` |

The two lockfile rows identify one registry archive and share the same checksum. The P0.17 native-build signal is not recorded for either row. This task does not modify Cargo.lock, Cargo manifests or package-review disposition.

## License and source provenance

- Crate: `objc2-core-text`, version `0.3.2`.
- Published manifest SPDX expression: `Zlib OR Apache-2.0 OR MIT`.
- Upstream repository: `madsmtm/objc2`.
- Immutable upstream commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`.
- Package path: `framework-crates/objc2-core-text`.
- Package manifest inherits `license.workspace = true`, `version.workspace = true`, and `repository.workspace = true`.
- Root workspace defaults provide version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and `license-file = "LICENSE.md"`.
- The package does not declare `license-file.workspace = true`; the workspace license-file default is not inherited.
- Pinned root `LICENSE.md` places Core Text in the all-other-crates trio-license group and preserves the Apple SDK/Xcode-derived-works caveat.

Core Text must not be described as MIT-only. That would incorrectly carry over the separate direct-MIT exception used by `objc2-foundation`.

## Implementation

Four package-specific PowerShell scripts were added:

- `scripts/windows/Export-Objc2CoreText032CrateArchiveEvidence.ps1`
- `scripts/windows/Test-Objc2CoreText032CrateArchiveEvidence.ps1`
- `scripts/windows/Export-Objc2CoreText032WorkspaceSourceEvidence.ps1`
- `scripts/windows/Test-Objc2CoreText032WorkspaceSourceEvidence.ps1`

The archive exporter reconciles both lockfiles to one exact registry archive, validates checksum/package/SPDX identity, inspects archive entry types and safe paths, captures Cargo VCS metadata, and records license/notice candidates with size and SHA-256 manifests.

The source exporter verifies archive-derived VCS metadata against the immutable upstream commit/path before capturing the package manifest, root workspace manifest and root `LICENSE.md`. It records Git blob SHA-1, byte size and SHA-256 values, and checks the workspace inheritance boundary.

Fixture tests cover shared-checksum reconciliation, archive safety, inherited versus direct package license metadata, workspace defaults, Apple SDK/Xcode caveat retention, Git blob mutation and VCS path traversal. Six Windows workflow stages cover archive capture, archive fixtures, archive verification, pinned-source capture, source fixtures and pinned-source verification. The workflow syntax-parses all four scripts.

## Verification state

- GitHub Actions: pending.
- Windows PowerShell syntax and fixture execution: pending.
- Exact archive checksum, embedded Cargo VCS metadata and archive entry-type inventory: pending Windows run.
- Pinned upstream Git blob verification: pending Windows run.
- Both P0.17 target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.

This evidence task does not grant license clearance, redistribution approval or a project license decision.

## Exact next action

Run the P0.59 Windows dependency-license inventory workflow. Fix any failing script or gate, independently inspect the resulting artifact ZIP and every file-manifest size/SHA-256 entry, then record measured archive/source metrics and the queue result here and in `docs/DEVELOPMENT_HANDOFF.md`. Do not open or merge a pull request without explicit owner authorization.

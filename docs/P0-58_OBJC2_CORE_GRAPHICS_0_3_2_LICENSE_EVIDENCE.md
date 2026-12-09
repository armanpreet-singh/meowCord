# P0.58 objc2-core-graphics 0.3.2 archive and source evidence

**Status:** In progress. Four package-specific PowerShell scripts and six Windows dependency-inventory gates have been added on `audit/p0-58-objc2-core-graphics-0-3-2-evidence`. Final Windows execution and artifact verification are pending.

## Selected dependency identity

P0.58 covers both matching P0.17 standard-SPDX rows for `objc2-core-graphics 0.3.2`:

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `e022c9d066895efa1345f8e33e584b9f958da2fd4cd116792e15e07e4720a807` |
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `e022c9d066895efa1345f8e33e584b9f958da2fd4cd116792e15e07e4720a807` |

The two Cargo.lock rows identify one registry archive and share the same checksum. The recorded P0.17 native-build signal is `NO_P0_17_SIGNAL_RECORDED`. This task does not modify either lockfile, Cargo manifest or package-review disposition.

## License and source provenance

- Crate: `objc2-core-graphics`, version `0.3.2`.
- Published manifest SPDX expression: `Zlib OR Apache-2.0 OR MIT`.
- Upstream repository: `madsmtm/objc2`.
- Immutable upstream commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`.
- Package path: `framework-crates/objc2-core-graphics`.
- Package manifest inherits `license.workspace = true`, `version.workspace = true`, and `repository.workspace = true`.
- The root workspace defaults provide version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and `license-file = "LICENSE.md"`.
- The package does not declare `license-file.workspace = true`; the workspace license-file default is not inherited.
- The pinned root `LICENSE.md` places Core Graphics in the all-other-crates trio-license group and records the Apple SDK/Xcode-derived-works caveat.

Core Graphics must not be described as MIT-only. That would incorrectly carry over the direct-MIT exception of the separate `objc2-foundation` crate.

## Implementation

Four package-specific PowerShell scripts were added:

- `scripts/windows/Export-Objc2CoreGraphics032CrateArchiveEvidence.ps1`
- `scripts/windows/Test-Objc2CoreGraphics032CrateArchiveEvidence.ps1`
- `scripts/windows/Export-Objc2CoreGraphics032WorkspaceSourceEvidence.ps1`
- `scripts/windows/Test-Objc2CoreGraphics032WorkspaceSourceEvidence.ps1`

The archive exporter reconciles both lockfiles to one exact registry archive, validates the checksum, package identity and SPDX expression, inspects archive entry types and safe paths, captures Cargo VCS metadata, and records package/license/notice candidates with size and SHA-256 manifests.

The source exporter verifies archive-derived VCS metadata against the immutable upstream commit/path before capturing the package manifest, root workspace manifest and root `LICENSE.md`. It records Git blob SHA-1, byte size and SHA-256 values, and checks the workspace inheritance boundary.

Fixture tests cover checksum reconciliation, archive safety, inherited versus direct license metadata, workspace defaults, the Apple SDK/Xcode caveat, Git blob mutation and VCS path traversal. Six Windows workflow stages cover archive capture, archive fixtures, archive verification, pinned-source capture, source fixtures and pinned-source verification. The workflow also syntax-parses all four scripts.

## Verification state

- GitHub Actions: pending.
- Windows PowerShell syntax and fixtures: pending the P0.58 workflow.
- Exact archive checksum, embedded Cargo VCS metadata and archive entry-type inventory: pending Windows run.
- Pinned upstream Git blob verification: pending Windows run.
- Package review queue: both P0.17 target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN until evidence and review justify a change.

This evidence task does not grant license clearance, redistribution approval or a project license decision.

## Exact next action

Run the P0.58 Windows dependency-license inventory workflow. Fix any failing script or gate, independently inspect the resulting artifact ZIP and every file-manifest size/SHA-256 entry, then record measured archive/source metrics and the queue result here and in `docs/DEVELOPMENT_HANDOFF.md`. Do not open or merge a pull request without owner authorization.

# P0.60 objc2-encode 4.1.0 archive and source evidence

**Status:** In progress. Four package-specific PowerShell archive/source exporters and fixture tests are committed, with six Windows dependency-inventory stages and syntax parsing wired into the workflow. Final Windows execution and artifact verification are pending.

## Selected dependency identity

P0.60 covers both P0.17 standard-SPDX rows for `objc2-encode 4.1.0`:

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 4.1.0 | `ef25abbcd74fb2609453eb695bd2f860d389e457f67dc17cafc8b8cbc89d0c33` |
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 4.1.0 | `ef25abbcd74fb2609453eb695bd2f860d389e457f67dc17cafc8b8cbc89d0c33` |

The two lockfile rows identify one registry archive and share the same checksum. The P0.17 native-build signal is not recorded for either row. This task does not modify either Cargo.lock, Cargo manifests or package-review disposition.

## License and source provenance

- Crate: `objc2-encode`, version `4.1.0`.
- Published manifest SPDX expression: `MIT`.
- Upstream repository: `madsmtm/objc2`.
- Immutable upstream release commit: `8d214f5477365ffcbcbb7de058c86ed9a518efb7`, resolved from the annotated `objc-encode-4.1.0` tag.
- Package path: `crates/objc2-encode`.
- Package manifest explicitly declares `version = "4.1.0"` and `license = "MIT"`; repository is inherited via `repository.workspace = true`.
- The direct MIT declaration has the upstream comment that future contributions are licensed under `Zlib OR Apache-2.0 OR MIT`.
- The root workspace defaults are version `0.3.0`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and `license-file = "LICENSE.md"`.
- The package does not inherit workspace version, license or license-file. The root `LICENSE.md` separately lists `objc2-encode` among the crates currently licensed under MIT and preserves the Apple SDK/Xcode derived-works caveat.

Do not collapse this package's direct MIT declaration into the framework-crate trio-license group. Equally, the future-contributions comment does not change the current package's declared MIT SPDX expression.

## Implementation

Four package-specific PowerShell scripts were added:

- `scripts/windows/Export-Objc2Encode410CrateArchiveEvidence.ps1`
- `scripts/windows/Test-Objc2Encode410CrateArchiveEvidence.ps1`
- `scripts/windows/Export-Objc2Encode410WorkspaceSourceEvidence.ps1`
- `scripts/windows/Test-Objc2Encode410WorkspaceSourceEvidence.ps1`

The archive exporter reconciles both lockfiles to one exact registry archive, validates checksum/package/SPDX/repository identity, inspects archive entry types and safe paths, captures Cargo VCS metadata and records license/notice candidates with size and SHA-256 manifests.

The source exporter verifies archive-derived VCS metadata against the immutable release commit/path before capturing the package manifest, root workspace manifest and root `LICENSE.md`. It records Git blob SHA-1, byte size and SHA-256 values, and checks the explicit version/direct MIT/inherited repository boundary against the separate workspace defaults.

Fixture tests cover shared-checksum reconciliation, archive-member safety, direct MIT package metadata, explicit package version, workspace defaults, the future-contributions comment, the MIT family entry in root LICENSE, Apple SDK/Xcode caveat retention, Git blob mutation and VCS path traversal.

Six Windows workflow stages cover archive capture, archive fixture, archive verification, pinned-source capture, source fixture and pinned-source verification. The workflow syntax-parses all four scripts.

## Verification state

- GitHub Actions: pending.
- Windows PowerShell syntax and fixture execution: pending.
- Exact archive checksum, embedded Cargo VCS metadata and archive entry-type inventory: pending Windows run.
- Pinned upstream Git blob verification: pending Windows run.
- Both P0.17 target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.

This evidence task does not grant license clearance, redistribution approval or a project license decision.

## Exact next action

Run the P0.60 Windows dependency-license inventory workflow. Fix any failing script or gate, independently inspect the resulting artifact ZIP and every file-manifest size/SHA-256 entry, then record measured archive/source metrics and the queue result here and in `docs/DEVELOPMENT_HANDOFF.md`. Do not open or merge a pull request without explicit owner authorization.

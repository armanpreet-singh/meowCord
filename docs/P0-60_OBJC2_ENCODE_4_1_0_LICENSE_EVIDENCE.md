# P0.60 objc2-encode 4.1.0 archive and source evidence

**Status:** Complete. All six P0.60 archive/source stages and the full Windows dependency inventory passed on final tested branch head `9176ae7e1ddc928a9c5f3b2bb99807fe86058314`.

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

## Verified Windows CI and artifact results

- **Workflow:** [48357951330](https://github.com/armanpreet-singh/meowCord/actions/runs/48357951330), branch `audit/p0-60-objc2-encode-4-1-0-evidence`, final tested head `9176ae7e1ddc928a9c5f3b2bb99807fe86058314`.
- **Result:** success, 209/209 job steps, zero failed steps. All six P0.60 stages passed: archive capture, archive fixture, archive verification, pinned-source capture, source fixture and pinned-source verification. PowerShell syntax validation, pinned Git transport tests, SPDX validation, captured source-license validation, native-build inventory and package-review queue tests also passed.
- **Artifact:** [16311641993](https://github.com/armanpreet-singh/meowCord/actions/runs/48357951330/artifacts/16311641993), 10,044,366 bytes, GitHub digest `sha256:a5efde98c05a81f4170d97a0c3609b4736ad8cc57cda554fd9cc536b91061529`. The downloaded ZIP SHA-256 matched the GitHub digest; ZIP integrity check reported no corrupt members.
- **Independent manifest verification:** 64 SHA-256 manifests and 506/506 file entries passed exact size and SHA-256 checks, with zero missing files or mismatches.
- **Published archive:** 21,004 bytes; SHA-256 `ef25abbcd74fb2609453eb695bd2f860d389e457f67dc17cafc8b8cbc89d0c33`, matching both Cargo.lock records. It contains 12 regular entries, zero non-regular entries and zero license/notice candidates.
- **Identity/VCS:** one archive reconciles the `livekit-windows` and `slint-tokio` lockfile rows. Manifest SPDX is directly declared `MIT`; normalized package license-file is empty. Embedded VCS metadata matches `madsmtm/objc2` commit `8d214f5477365ffcbcbb7de058c86ed9a518efb7` and path `crates/objc2-encode`.
- **Pinned source Git blobs:** package manifest `23b775fc8c647005b853e1aa48c5452d776a2cde`; workspace Cargo.toml `30507042e5e378b730c76c6b6ab4b2d8ba14e736`; root LICENSE.md `540ae4c81adb5f64a9f61e222b688880da24300e`. Each was independently recomputed from artifact bytes using Git blob framing and matched its expected/recorded ID; file sizes and SHA-256 values also matched the source manifest.
- **Manifest distinction:** package version `4.1.0` and `MIT` are explicit; repository is inherited. Workspace version is `0.3.0` and workspace SPDX default is `Zlib OR Apache-2.0 OR MIT`. The future-contributions trio-license note is a preceding comment, not the package's current SPDX declaration.
- **Review queue:** 839/839 package-review rows remain OPEN. Both P0.17 target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN, with zero archive license/notice candidates and no recorded P0.17 native-build signal.

This task records package/source license evidence only. It does not resolve the upstream Apple SDK/Xcode-derived-works caveat, select a project license, establish legal compatibility or approve redistribution. No Cargo manifest or lockfile was changed.

## Exact next action

Select P0.61 by reviewing the remaining OPEN standard-SPDX package rows across both current Cargo.lock files and the P0.17 appendix. Confirm the next package/version/checksum and immutable upstream source identity before creating a new branch from P0.60 tested head `9176ae7e1ddc928a9c5f3b2bb99807fe86058314`. Keep all package-review rows OPEN unless separate evidence and owner-approved review justify a status change. Do not open or merge a pull request without explicit owner authorization.

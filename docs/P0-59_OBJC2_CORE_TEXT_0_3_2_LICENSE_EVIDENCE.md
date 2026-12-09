# P0.59 objc2-core-text 0.3.2 archive and source evidence

**Status:** Complete. All six P0.59 archive/source stages and the full Windows dependency inventory passed on tested head `e53c2b8601bf389a3357e87d77387603a5686f6e`.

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

## Verified Windows CI and artifact results

- **Workflow:** [48349417710](https://github.com/armanpreet-singh/meowCord/actions/runs/48349417710), branch `audit/p0-59-objc2-core-text-0-3-2-evidence`, tested head `e53c2b8601bf389a3357e87d77387603a5686f6e`.
- **Result:** success, 203/203 job steps, zero failed steps. All six P0.59 stages passed: archive capture, archive fixture, archive verification, pinned-source capture, source fixture and pinned-source verification. PowerShell syntax validation, SPDX validation, captured source-license validation, native-build inventory and package-review queue tests also passed.
- **Artifact:** [16308846282](https://github.com/armanpreet-singh/meowCord/actions/runs/48349417710/artifacts/16308846282), 10,010,758 bytes, GitHub digest `sha256:50c03e981c3977a9ac1fd4d52a2f58c171a7d687ef610938cfcc725f7f97123b`. Downloaded ZIP SHA-256 matched the digest; ZIP integrity check reported no corrupt members.
- **Independent manifest verification:** 62 SHA-256 manifests and 494/494 file entries passed exact size and SHA-256 checks, with zero missing files or mismatches.
- **Published archive:** 96,485 bytes; SHA-256 `0cde0dfb48d25d2b4862161a4d5fcc0e3c24367869ad306b0c9ec0073bfed92d`, matching both Cargo.lock records. It contains 30 regular entries, zero non-regular entries and zero license/notice candidates.
- **Identity/VCS:** one archive reconciles the `livekit-windows` and `slint-tokio` lockfile rows. Manifest SPDX is `Zlib OR Apache-2.0 OR MIT`; normalized package license-file is empty. Embedded VCS metadata matches `madsmtm/objc2` commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b` and path `framework-crates/objc2-core-text`.
- **Pinned source Git blobs:** package manifest `47344d5232daeaa7eba1f1147126e9ca93443fc3`; workspace Cargo.toml `2ebd2c878fc38565ec58ee7593352319344d3c37`; root LICENSE.md `540ae4c81adb5f64a9f61e222b688880da24300e`. Each was independently recomputed from artifact bytes using Git blob framing and matched its expected/recorded ID; file sizes and SHA-256 values also matched the source manifest.
- **Review queue:** 839/839 rows remain OPEN. Both P0.17 target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN, each with zero archive license/notice candidates and no P0.17 native-build signal.

This task records package/source license evidence only. It does not resolve the upstream Apple SDK/Xcode-derived-works caveat, select a project license, establish legal compatibility or approve redistribution. No Cargo manifest or lockfile was changed.

## Exact next action

Inspect the remaining OPEN standard-SPDX rows across both current lockfiles and the P0.17 appendix, select the next non-duplicated exact package/version, verify its checksum and immutable upstream source identity, then start the next audit task from P0.59 tested head. Do not open or merge a pull request without explicit owner authorization.

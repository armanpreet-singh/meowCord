# P0.58 objc2-core-graphics 0.3.2 archive and source evidence

**Status:** Complete. All six P0.58 archive/source stages and the full Windows dependency inventory passed on tested head `9bd9c28ba07bfe1c28ad0527ff7920f62b9b7d93`.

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

## Verified Windows CI and artifact results

- **Workflow:** [48346967031](https://github.com/armanpreet-singh/meowCord/actions/runs/48346967031), branch `audit/p0-58-objc2-core-graphics-0-3-2-evidence`, tested head `9bd9c28ba07bfe1c28ad0527ff7920f62b9b7d93`.
- **Result:** success, 197/197 job steps, zero failed steps. All six P0.58 stages passed: archive capture, archive fixture, archive verification, pinned-source capture, source fixture and pinned-source verification. PowerShell syntax validation, SPDX validation, captured source-license validation, native-build inventory and package-review queue tests also passed.
- **Artifact:** [16305984812](https://github.com/armanpreet-singh/meowCord/actions/runs/48346967031/artifacts/16305984812), 9,896,068 bytes, GitHub digest `sha256:2ac5cdc4602e791ba63ef5edd2fbc4858e9940403c7026e07015d84696e66b4e`. The downloaded ZIP SHA-256 matched the digest; ZIP integrity check reported no corrupt members.
- **Independent manifest verification:** 60 SHA-256 manifests and 482/482 file entries passed exact size and SHA-256 checks, with zero missing files or mismatches.
- **Published archive:** 84,981 bytes; SHA-256 `e022c9d066895efa1345f8e33e584b9f958da2fd4cd116792e15e07e4720a807`, matching both Cargo.lock records. It contains 61 regular entries, zero non-regular entries and zero license/notice candidates.
- **Identity/VCS:** one archive reconciles the `livekit-windows` and `slint-tokio` lockfile rows. Manifest SPDX is `Zlib OR Apache-2.0 OR MIT`; normalized package license-file is empty. Embedded VCS metadata matches `madsmtm/objc2` commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b` and path `framework-crates/objc2-core-graphics`.
- **Pinned source Git blobs:** package manifest `7383b6d2ee946101e93508ab57da77b9a2595427`; workspace Cargo.toml `2ebd2c878fc38565ec58ee7593352319344d3c37`; root LICENSE.md `540ae4c81adb5f64a9f61e222b688880da24300e`. Each was independently recomputed from artifact bytes using Git blob framing and matched its expected/recorded ID; file sizes and SHA-256 values also matched the source manifest.
- **Review queue:** 839/839 rows remain OPEN. Both P0.17 target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN, each with zero archive license/notice candidates and no P0.17 native-build signal.

This task records package/source license evidence only. It does not resolve the upstream Apple SDK/Xcode-derived-works caveat, select a project license, establish legal compatibility or approve redistribution. No Cargo manifest or lockfile was changed.

## Exact next action

Inspect the remaining OPEN standard-SPDX package rows in the queue and both current lockfiles, identify the next unprocessed shared package/version, then start the next numbered audit task from the verified P0.58 implementation base. Preserve the OPEN queue state until separate evidence and review justify a change. Do not open or merge a pull request without explicit owner authorization.

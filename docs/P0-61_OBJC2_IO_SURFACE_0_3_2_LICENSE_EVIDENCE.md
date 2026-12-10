# P0.61 objc2-io-surface 0.3.2 archive and source evidence

**Status:** Complete and merged through PR [#72](https://github.com/armanpreet-singh/meowCord/pull/72) as commit `f4799c265ae5caf1e469b3c99ba5ce384c7cfa8a`.

## Selected dependency identity

P0.61 covers both P0.17 standard-SPDX rows for `objc2-io-surface 0.3.2`:

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `180788110936d59bab6bd83b6060ffdfffb3b922ba1396b312ae795e1de9d81d` |
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `180788110936d59bab6bd83b6060ffdfffb3b922ba1396b312ae795e1de9d81d` |

The two lockfile rows identify one registry archive and share the same checksum. The recorded P0.17 native-build signal is absent for these target rows. This task does not modify either Cargo.lock, Cargo manifests or package-review disposition.

## License and source provenance

- Crate: `objc2-io-surface`, version `0.3.2`.
- Published manifest SPDX expression: `Zlib OR Apache-2.0 OR MIT`.
- Upstream repository: `madsmtm/objc2`.
- Immutable upstream commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`.
- Package path: `framework-crates/objc2-io-surface`.
- Package manifest inherits `version.workspace = true`, `repository.workspace = true`, and `license.workspace = true`.
- Root workspace defaults provide version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and `license-file = "LICENSE.md"`.
- The package does not declare `license-file.workspace = true`; the workspace license-file default is not inherited.
- The pinned root `LICENSE.md` places IO Surface in the all-other-crates trio-license group and retains the Apple SDK/Xcode-derived-works caveat.

IO Surface must not be categorized as an MIT-only exception. Its package inherits the workspace trio SPDX expression, distinct from the direct-MIT exceptions for `objc2`, `block2`, `objc2-foundation`, and `objc2-encode`.

## Implementation

Four package-specific PowerShell scripts were added:

- `scripts/windows/Export-Objc2IoSurface032CrateArchiveEvidence.ps1`
- `scripts/windows/Test-Objc2IoSurface032CrateArchiveEvidence.ps1`
- `scripts/windows/Export-Objc2IoSurface032WorkspaceSourceEvidence.ps1`
- `scripts/windows/Test-Objc2IoSurface032WorkspaceSourceEvidence.ps1`

The archive exporter reconciles both lockfiles to one exact registry archive, verifies the pinned SHA-256, package identity and SPDX expression, inspects archive entry types and safe paths, captures Cargo VCS metadata, and records package/license/notice candidates with size and SHA-256 manifests.

The source exporter verifies archive-derived VCS metadata against the immutable upstream commit/path before capturing the package manifest, root workspace manifest and root `LICENSE.md`. It records Git blob SHA-1, byte size and SHA-256 values, and checks the workspace inheritance boundary.

Fixture tests cover shared-checksum reconciliation, archive safety, inherited versus direct package license metadata, workspace defaults, Apple SDK/Xcode caveat retention, Git blob mutation and VCS path traversal. Six Windows workflow stages cover archive capture, archive fixture, archive verification, pinned-source capture, source fixture and pinned-source verification. The workflow syntax-parses all four scripts.

## Verification state

- Exact-head Dependency license inventory [48493848059](https://github.com/armanpreet-singh/meowCord/actions/runs/48493848059) passed all 215/215 steps on `792462d92e473f8107b28aa4dfb1dbd050087f40`.
- Exact-head LiveKit Windows Audio PoC [48493847979](https://github.com/armanpreet-singh/meowCord/actions/runs/48493847979) passed all 31/31 steps.
- MergeGuard [48493871550](https://github.com/armanpreet-singh/meowCord/actions/runs/48493871550) completed successfully; PR #72 merged into `main` as `f4799c265ae5caf1e469b3c99ba5ce384c7cfa8a`.
- Post-merge main Dependency inventory [48495611612](https://github.com/armanpreet-singh/meowCord/actions/runs/48495611612) passed all 215/215 steps.
- Exact-head PR artifact [16376506297](https://github.com/armanpreet-singh/meowCord/actions/runs/48493848059/artifacts/16376506297): 10,073,295 bytes; GitHub-reported SHA-256 `8705636d78320e5653d04dee040d17581b962c5f6f83bbea3fb515ce3f6751bb`.
- Post-merge main artifact [16376393394](https://github.com/armanpreet-singh/meowCord/actions/runs/48495611612/artifacts/16376393394): 10,073,295 bytes; GitHub-reported SHA-256 `e591f4fbcb6ac64122ac70cf4b258b285a1027b06e74a2634b0e9c68e258816e`.
- Artifacts were uploaded, but their ZIP contents and internal manifests were not independently downloaded and re-audited in this record.
- Both P0.17 target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN.
- No Cargo manifest, Cargo.lock, dependency version, runtime code or product build configuration changed.
- Evidence capture does not establish license clearance or redistribution approval; Apple SDK/Xcode-derived-work questions remain unresolved.

This evidence task does not grant license clearance, redistribution approval or a project license decision.

## Exact next action

P0.61 is integrated. Proceed to P0.62 by capturing the single `livekit-windows / objc2-cloud-kit 0.3.2` row. Keep its P0.17 review record OPEN unless evidence and a separate review justify a disposition change.

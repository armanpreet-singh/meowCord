# P0.57 objc2-core-foundation 0.3.2 archive and source evidence

**Status:** In progress. The package-specific capture scripts, fixture tests and Windows workflow gates are committed on `audit/p0-57-objc2-core-foundation-0-3-2-evidence-p056`. Exact Windows CI execution and artifact verification are pending.

## Selected dependency identity

P0.57 covers the two matching P0.17 standard-SPDX rows for `objc2-core-foundation 0.3.2`:

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `2a180dd8642fa45cdb7dd721cd4c11b1cadd4929ce112ebd8b9f5803cc79d536` |
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `2a180dd8642fa45cdb7dd721cd4c11b1cadd4929ce112ebd8b9f5803cc79d536` |

The two lockfile rows identify one registry archive and share the same checksum. The recorded P0.17 native-build signal is `NO_P0_17_SIGNAL_RECORDED`. The task does not modify either lockfile, Cargo manifest, package metadata or review-queue disposition.

## License and source provenance

- Crate: `objc2-core-foundation`, version `0.3.2`.
- Published manifest SPDX expression: `Zlib OR Apache-2.0 OR MIT`.
- Upstream repository: `madsmtm/objc2`.
- Immutable upstream commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`.
- Package path: `framework-crates/objc2-core-foundation`.
- Package manifest declares `license.workspace = true`, `version.workspace = true`, and `repository.workspace = true`.
- The root workspace package defaults provide version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX expression `Zlib OR Apache-2.0 OR MIT`, and `license-file = "LICENSE.md"`.
- The package does not declare `license-file.workspace = true`; the workspace license-file default is not inherited by this package.
- The pinned root `LICENSE.md` places Core Foundation in the all-other-crates trio-license group. It separately records uncertainty about distributing works derived from Apple SDKs/Xcode.

The Core Foundation crate must not be described as MIT-only. That would incorrectly carry over the separate, direct-MIT exception used by `objc2-foundation`.

## Implementation

Four package-specific PowerShell scripts were added:

- `scripts/windows/Export-Objc2CoreFoundation032CrateArchiveEvidence.ps1`
- `scripts/windows/Test-Objc2CoreFoundation032CrateArchiveEvidence.ps1`
- `scripts/windows/Export-Objc2CoreFoundation032WorkspaceSourceEvidence.ps1`
- `scripts/windows/Test-Objc2CoreFoundation032WorkspaceSourceEvidence.ps1`

The archive exporter reconciles both lockfiles to one exact registry archive, validates the archive checksum, package identity and SPDX expression, inspects archive entry types and safe paths, captures Cargo VCS metadata, and records license/notice candidates with size and SHA-256 manifests.

The source exporter verifies the archive-derived VCS commit/path before capturing the package manifest, root workspace manifest and root `LICENSE.md` from that immutable commit. It records Git blob SHA-1, byte size and SHA-256 values, and checks the workspace inheritance boundary.

The fixture tests cover shared and conflicting lockfile checksums, archive-member/license-candidate classification, inherited versus direct package license metadata, workspace defaults, the Apple SDK/Xcode caveat, Git blob mutation and VCS path traversal.

The dependency-license workflow contains six package-specific stages: archive capture, archive fixture, archive verification, pinned-source capture, source fixture and source verification. The existing full inventory, SPDX and review-queue checks remain in the workflow.

## Verification state

- GitHub Actions: pending for the final branch head.
- Windows PowerShell syntax and fixture execution: pending GitHub Actions.
- Exact crate archive checksum and embedded Cargo VCS metadata: pending Windows run.
- Archive/source manifest size and SHA-256 verification: pending Windows run.
- Pinned upstream Git blob verification: pending Windows run.
- Package review queue: 839/839 rows remain OPEN; both P0.17 target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.

No license clearance, distribution route, project license selection or redistribution approval is implied by this source-evidence task.

## Exact next action

Run the dependency-license inventory workflow on the final P0.57 branch head. Fix any failing PowerShell fixture or evidence assertion, then independently inspect the resulting workflow artifact and record its ZIP digest and per-file manifest checks here and in `docs/DEVELOPMENT_HANDOFF.md`. Do not open or merge a pull request without owner authorization.

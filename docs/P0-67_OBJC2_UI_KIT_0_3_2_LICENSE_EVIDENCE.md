# P0.67 objc2-ui-kit 0.3.2 archive and workspace-license evidence

**Status:** Implementation staged on `audit/p0-67-objc2-ui-kit-0-3-2-evidence`. The exact-head Windows Dependency License Inventory run is pending; no validation result or artifact audit is claimed yet.

## Selected dependency identity

P0.67 captures both P0.17 standard-SPDX rows for `objc2-ui-kit 0.3.2`, one in each Windows PoC lockfile. Both rows share the same Cargo registry checksum.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `d87d638e33c06f577498cbcc50491496a3ed4246998a7fbba7ccb98b1e7eab22` |
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `d87d638e33c06f577498cbcc50491496a3ed4246998a7fbba7ccb98b1e7eab22` |

The SPDX expression is `Zlib OR Apache-2.0 OR MIT`, inherited through workspace metadata. P0.17 records no native-build signal for this row. The separate `objc2-ui-kit 0.2.2` Slint identity was covered by P0.53 and is not conflated with this 0.3.2 identity.

## Pinned upstream and license scope

- Repository: `madsmtm/objc2`.
- Immutable source commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, resolved from the `frameworks-0.3.2` release source. The annotated tag is not claimed to be cryptographically signed.
- Package path: `framework-crates/objc2-ui-kit`.
- Package manifest Git blob: `a6551788374a9e98cb23df1b9b9f7862d49ff4a3`.
- Workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package inherits version, repository and SPDX license via `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. It does not inherit the workspace `license-file = "LICENSE.md"` default.
- Root `LICENSE.md` places UIKit in the all-other-crates Zlib/Apache-2.0/MIT group and retains the Apple SDK/Xcode-derived-works caveat.

These are provenance facts, not legal advice, license compatibility clearance or redistribution approval.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Objc2UIKit032CrateArchiveEvidence.ps1`
- `Test-Objc2UIKit032CrateArchiveEvidence.ps1`
- `Export-Objc2UIKit032WorkspaceSourceEvidence.ps1`
- `Test-Objc2UIKit032WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source/license verification. The workflow syntax-parses all four scripts.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Disposition

- Both selected P0.17 target rows remain `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not clear any license or authorize redistribution.
- Slint distribution licensing and the Apple SDK/Xcode-derived-works question remain unresolved.

## Next action

Run exact-head Windows validation, independently inspect the uploaded archive, then open a PR stacked on P0.66 PR #79. Do not merge without the required repository-owner authorization.

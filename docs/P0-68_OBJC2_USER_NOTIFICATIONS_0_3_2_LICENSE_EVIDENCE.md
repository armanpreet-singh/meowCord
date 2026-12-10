# P0.68 objc2-user-notifications 0.3.2 archive and workspace-license evidence

**Status:** Implementation staged on `audit/p0-68-objc2-user-notifications-0-3-2-evidence`. Exact-head Windows Dependency License Inventory validation is pending; no successful run or artifact audit is claimed yet.

## Selected dependency identity

P0.68 captures the single P0.17 standard-SPDX row for `livekit-windows / objc2-user-notifications 0.3.2`.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `9df9128cbbfef73cda168416ccf7f837b62737d748333bfe9ab71c245d76613e` |

The license expression is `Zlib OR Apache-2.0 OR MIT`, inherited through workspace metadata. P0.17 records no native-build signal for this row. The separate `slint-tokio / objc2-user-notifications 0.2.2` identity was captured by P0.55 and is not conflated with the 0.3.2 LiveKit record.

## Pinned upstream and license scope

- Repository: `madsmtm/objc2`.
- Immutable source commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, resolved from the `frameworks-0.3.2` release source. The annotated tag is not claimed to be cryptographically signed.
- Package path: `framework-crates/objc2-user-notifications`.
- Package manifest Git blob: `2b511a77a5a411ed2bb57ffbad60f27c893aad7f`.
- Workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package inherits version, repository and SPDX license through `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. It does not inherit the workspace `license-file = "LICENSE.md"` default.
- Root `LICENSE.md` places User Notifications in the all-other-crates Zlib/Apache-2.0/MIT group and retains the Apple SDK/Xcode-derived-works caveat.

These are provenance facts, not legal advice, license compatibility clearance or redistribution approval.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Objc2UserNotifications032CrateArchiveEvidence.ps1`
- `Test-Objc2UserNotifications032CrateArchiveEvidence.ps1`
- `Export-Objc2UserNotifications032WorkspaceSourceEvidence.ps1`
- `Test-Objc2UserNotifications032WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source/license verification. The workflow syntax-parses all four scripts.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Disposition

- The selected P0.17 target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not clear any license or authorize redistribution.
- Slint distribution licensing and the Apple SDK/Xcode-derived-works question remain unresolved.

## Next action

Run exact-head Windows inventory checks and independently inspect the uploaded archive. Then open a PR stacked on P0.67 PR #80. Do not merge without the required repository-owner authorization.

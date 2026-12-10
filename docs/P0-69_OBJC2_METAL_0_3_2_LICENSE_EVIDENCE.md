# P0.69 objc2-metal 0.3.2 archive and workspace-license evidence

**Status:** Implementation staged on `audit/p0-69-objc2-metal-0-3-2-evidence-mainline`. Exact-head Windows Dependency License Inventory validation is pending; no successful run or artifact audit is claimed yet.

## Selected dependency identity

P0.69 captures the single P0.17 standard-SPDX row for `slint-tokio / objc2-metal 0.3.2`.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `a0125f776a10d00af4152d74616409f0d4a2053a6f57fa5b7d6aa2854ac04794` |

The license expression is `Zlib OR Apache-2.0 OR MIT`, inherited through workspace metadata. P0.17 records no native-build signal for this row. The distinct `objc2-metal 0.2.2` Slint identity was covered by P0.50 and is not conflated with this 0.3.2 row.

## Pinned upstream and license scope

- Repository: `madsmtm/objc2`.
- Immutable source commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, resolved from the `frameworks-0.3.2` release source. The annotated tag is not claimed to be cryptographically signed.
- Package path: `framework-crates/objc2-metal`.
- Package manifest Git blob: `595142580c7bb7712a196bf45e55ec456a52454d`.
- Workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package inherits version, repository and SPDX license through `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. It does not inherit the workspace `license-file = "LICENSE.md"` default.
- Root `LICENSE.md` places Metal in the all-other-crates Zlib/Apache-2.0/MIT group and retains the Apple SDK/Xcode-derived-works caveat.

These are provenance facts, not legal advice, license compatibility clearance or redistribution approval.

## Archive-level candidate evidence

The published `objc2-metal 0.3.2` archive contains one license candidate, `LICENSE-APACHE`. The exporter and fixtures must retain this file as evidence and avoid misclassifying Rust source files such as `copying.rs` as license texts. The presence of an Apache license file does not itself select an SPDX option or close the P0.17 review row.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Objc2Metal032CrateArchiveEvidence.ps1`
- `Test-Objc2Metal032CrateArchiveEvidence.ps1`
- `Export-Objc2Metal032WorkspaceSourceEvidence.ps1`
- `Test-Objc2Metal032WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source/license verification. The workflow syntax-parses all four scripts.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Disposition

- The selected P0.17 target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not clear any license or authorize redistribution.
- Slint distribution licensing and the Apple SDK/Xcode-derived-works question remain unresolved.

## Next action

Run exact-head Windows inventory checks and independently inspect the uploaded artifact. Then open a PR against `main`. Do not merge without the required repository-owner authorization.

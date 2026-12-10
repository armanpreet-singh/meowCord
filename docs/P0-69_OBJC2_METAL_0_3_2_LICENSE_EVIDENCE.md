# P0.69 objc2-metal 0.3.2 archive and workspace-license evidence

**Status:** The implementation and package-specific gates are staged on `audit/p0-69-objc2-metal-0-3-2-evidence-mainline`. A baseline branch-head inventory passed 251/251 and its artifact was independently audited. The clean-mainline exact-head rerun [48655487815](https://github.com/armanpreet-singh/meowCord/actions/runs/48655487815) is in progress; no clean-mainline CI pass is claimed yet.

## Selected dependency identity

P0.69 captures the single P0.17 standard-SPDX row for `slint-tokio / objc2-metal 0.3.2`.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `a0125f776a10d00af4152d74616409f0d4a2053a6f57fa5b7d6aa2854ac04794` |

The SPDX expression is `Zlib OR Apache-2.0 OR MIT`, inherited through workspace metadata. P0.17 records no native-build signal for this row. The distinct `objc2-metal 0.2.2` Slint identity was covered by P0.50 and is not conflated with this 0.3.2 row.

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

## Published archive and fixture disposition

The published `objc2-metal 0.3.2` crate is 226,999 bytes and matches the Slint Cargo.lock checksum exactly. Its archive manifest reports 116 regular files, zero non-regular entries, zero unsafe paths and **zero** license/notice candidates. The archive evidence row remains `OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE`.

The positive archive fixture separately creates a synthetic `LICENSE-APACHE` candidate to verify the detector retains a real license file. It also ensures Rust source files such as `copying.rs` are not misclassified as license candidates. That fixture candidate is not present in the published crate and must not be reported as archive evidence.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Objc2Metal032CrateArchiveEvidence.ps1`
- `Test-Objc2Metal032CrateArchiveEvidence.ps1`
- `Export-Objc2Metal032WorkspaceSourceEvidence.ps1`
- `Test-Objc2Metal032WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source/license verification. The workflow syntax-parses all four scripts and asserts exactly one `slint-tokio` crosswalk row.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Baseline CI and artifact audit

The earlier P0.69 implementation branch run [48645954266](https://github.com/armanpreet-singh/meowCord/actions/runs/48645954266) passed all 251 workflow steps, including all six Metal gates. This is baseline evidence only; the clean-mainline rerun must complete before PR creation.

Artifact [16456002566](https://github.com/armanpreet-singh/meowCord/actions/runs/48645954266/artifacts/16456002566) is 11,141,380 bytes with SHA-256 `3d651a04710aebf1b446ac065908cc6fa200740d306f11205232b2adda161683`. Independent inspection confirmed ZIP integrity across 2,056 entries, zero unsafe paths, and all 590 file entries across 78 compact manifests passed size and SHA-256 checks. The 226,999-byte crate matched the selected Cargo.lock checksum. Package, workspace and root LICENSE Git blob identities matched their pinned values.

## Disposition

- The selected P0.17 target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not clear any license or authorize redistribution.
- Slint distribution licensing and the Apple SDK/Xcode-derived-works question remain unresolved.

## Next action

Finish the clean-mainline exact-head inventory and independently audit its uploaded artifact. Then open a PR against `main`; do not merge without the required repository-owner authorization.

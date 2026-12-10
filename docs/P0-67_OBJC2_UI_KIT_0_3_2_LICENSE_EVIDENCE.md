# P0.67 objc2-ui-kit 0.3.2 archive and workspace-license evidence

**Status:** Implementation and exact PR-head dependency inventory are complete on `audit/p0-67-objc2-ui-kit-0-3-2-evidence`. The inventory passed 239/239 and its artifact passed independent integrity verification. PR [#80](https://github.com/armanpreet-singh/meowCord/pull/80) is open stacked on PR #79. The LiveKit Windows MSVC check remains in progress at Release link.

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

## Verified CI and artifact audit

Exact PR-head Dependency License Inventory [48641061729](https://github.com/armanpreet-singh/meowCord/actions/runs/48641061729) passed all 239 workflow steps. All six P0.67 archive/source gates passed, as did the inherited P0.65/P0.66 gates, SPDX validation, source-license integrity, native build-footprint validation and the 839-row review-queue tests.

Artifact [16452883414](https://github.com/armanpreet-singh/meowCord/actions/runs/48641061729/artifacts/16452883414) is 10,862,879 bytes with SHA-256 `d2060b5d9668425bef3312d4304c88ecf7d47f80cdbd272e95fc1e67ed1eb91a`. Independent inspection confirmed:
- Downloaded artifact digest matched GitHub.
- ZIP integrity passed across 2,026 entries.
- All 74 embedded manifests and all 566 file entries passed size and SHA-256 checks.
- No missing, unsafe or mismatched manifest paths were found.
- The published 551,453-byte crate archive matched both Cargo.lock checksums exactly and contained 459 regular files, zero non-regular entries, zero unsafe paths and zero license/notice candidates.
- The exact two-project crosswalk contains one `livekit-windows` row and one `slint-tokio` row with the same package checksum.
- All three pinned source Git blob IDs match the upstream identities.

PR-head LiveKit Windows run [48641062160](https://github.com/armanpreet-singh/meowCord/actions/runs/48641062160) has passed format, check, test, environment smoke preflight and Clippy. Its Release link step remains in progress; the job has reported no failures. MergeGuard [48641061989](https://github.com/armanpreet-singh/meowCord/actions/runs/48641061989) completed successfully. PR #80 remains open and unmerged.

## Disposition

- Both selected P0.17 target rows remain `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not clear any license or authorize redistribution.
- Slint distribution licensing and the Apple SDK/Xcode-derived-works question remain unresolved.

## Next action

Finish the PR-head LiveKit Windows release-link and WebRTC evidence stages. Keep PR #80 stacked on PR #79, and do not merge without the required repository-owner authorization.

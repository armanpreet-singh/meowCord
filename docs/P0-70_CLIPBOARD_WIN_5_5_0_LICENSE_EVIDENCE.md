# P0.70 clipboard-win 5.5.0 archive and repository-license evidence

**Status:** Implementation staged on `audit/p0-70-clipboard-win-5-5-0-evidence-mainline`, based on P0.69 PR #82 merge `a95fdaad9c8ebcf7f62a40ece630bc48a469912a`. Exact-head Windows Dependency License Inventory validation is pending; no successful run or artifact audit is claimed yet.

## Selected dependency identity

P0.70 captures the single P0.17 standard-SPDX row for `slint-tokio / clipboard-win 5.5.0`.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 5.5.0 | `9b76efc7832e7f5d7c01ab24ca5cd8041a47dd58e2f6054bfb53a815a2b4bf6f` |

The declared license is `BSL-1.0`. P0.17 records no native-build signal for this row.

## Pinned upstream and package include scope

- Repository: `DoumanAsh/clipboard-win`.
- Immutable release commit: `a71229f8eab05000491982a0e6b4b3e66b3e0c6c`, commit message `5.5.0`.
- Package manifest Git blob: `1838018b0357334a15971f3754f7209bc4beab23`.
- Repository `LICENSE` Git blob: `36b7cd93cdfbac762f5be4c6ce276df2ea6305c2`.
- Repository `README.md` Git blob: `5d455b43274b7acaeb825ce599a75deb10c320cb`.
- The package manifest declares `license = "BSL-1.0"` and repository `https://github.com/DoumanAsh/clipboard-win`.
- Its `include` allowlist is exactly `["**/*.rs", "Cargo.toml", "README.md"]`. The repository-level `LICENSE` is therefore not part of the declared crate package contents; this is kept distinct from the source repository's license text.
- The source `LICENSE` begins with Boost Software License, Version 1.0.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-ClipboardWin550CrateArchiveEvidence.ps1`
- `Test-ClipboardWin550CrateArchiveEvidence.ps1`
- `Export-ClipboardWin550WorkspaceSourceEvidence.ps1`
- `Test-ClipboardWin550WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source verification. The workflow syntax-parses all four scripts and verifies that the only crosswalk row is `slint-tokio`.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Disposition

- The selected P0.17 target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not grant license clearance or redistribution approval.
- The repository license text is pinned separately because the declared package include list excludes `LICENSE`; the actual published archive must be inspected to confirm the archive's exact contents.

## Next action

Run exact-head Windows inventory checks and independently audit the uploaded archive. Then open a PR stacked on P0.69 PR #82. Do not merge without the required repository-owner authorization.

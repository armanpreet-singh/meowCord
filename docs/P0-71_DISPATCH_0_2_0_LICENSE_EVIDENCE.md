# P0.71 dispatch 0.2.0 archive and pinned source-tree evidence

**Status:** Implementation is staged on `audit/p0-71-dispatch-0-2-0-evidence`. Exact-head Dependency License Inventory validation is pending; no successful CI result or artifact audit is claimed yet.

## Selected dependency identity

P0.71 captures the single P0.17 standard-SPDX row for `slint-tokio / dispatch 0.2.0`. This is a different package from `dispatch2 0.3.1`, which was covered by P0.37.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.2.0 | `bd0c93bb4b0c6d9b77f4435b0ae98c24d17f1c45b2ff844c6151a07256ca923b` |

The published package manifest directly declares SPDX `MIT`. P0.17 records no native-build signal for this row.

## Pinned upstream and repository-tree scope

- Repository: `SSheldon/rust-dispatch`.
- Immutable upstream commit: `f540a2d8ccaebf0e87f5805033b9e287e8d01ba5`.
- Commit message: `Update code samples in README`, authored January 19, 2020.
- Root Git tree SHA: `6bd26acc457aa3054b5608abc4e685fd614b916a`.
- Package manifest Git blob: `8cc82a81526484217820b15c59af4bae8fb924fd`.
- README Git blob: `42bda2e1210a5871243830c4a59254ced898b766`.
- Rust source blob IDs are pinned for `src/lib.rs`, `src/ffi.rs`, `src/group.rs`, `src/once.rs`, `src/queue.rs` and `src/sem.rs`; the example source `examples/main.rs` is also captured.
- Cargo.toml directly declares `license = "MIT"` and repository `http://github.com/SSheldon/rust-dispatch`.
- The complete pinned root tree contains 14 tracked paths. It contains no root `LICENSE`, `LICENCE`, `COPYING`, `COPYRIGHT`, `NOTICE`, `PATENTS` or `UNLICENSE` path. The evidence records the absence from the immutable Git tree, rather than inventing or substituting a license-text file.
- Cargo VCS metadata is required to match the archive-derived commit and root package path (empty `path_in_vcs`).

These are provenance facts, not legal advice, license compatibility clearance or redistribution approval.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Dispatch020CrateArchiveEvidence.ps1`
- `Test-Dispatch020CrateArchiveEvidence.ps1`
- `Export-Dispatch020UpstreamSourceEvidence.ps1`
- `Test-Dispatch020UpstreamSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source/tree fixture and pinned source/tree verification. The workflow syntax-parses all four scripts.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Disposition

- The selected P0.17 target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- The manifest's MIT declaration and missing root license file remain separate, explicitly documented facts.
- Archive/source capture does not clear any license or authorize redistribution.
- Apple SDK/Xcode-derived-work licensing and Slint distribution licensing remain unresolved.

## Next action

Run exact-head Windows validation, independently inspect the uploaded archive and open PR #84 stacked on P0.70 PR #83. Do not merge without the required repository-owner authorization.

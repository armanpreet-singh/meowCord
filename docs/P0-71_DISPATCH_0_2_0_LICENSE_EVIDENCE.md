# P0.71 dispatch 0.2.0 archive and upstream-license evidence

**Status:** Implementation validated on `audit/p0-71-dispatch-0-2-0-evidence-mainline`. Exact-head Windows Dependency License Inventory [48761411904](https://github.com/armanpreet-singh/meowCord/actions/runs/48761411904) passed 263/263 steps on `9edd5c2f9f0f0496f8cd9e6a6f19597c04c841ac`. Artifact [16509418553](https://github.com/armanpreet-singh/meowCord/actions/runs/48761411904/artifacts/16509418553), 11,195,443 bytes, SHA-256 `8c01d3d6331a5ff17d6f7eb1aeb5812d1b15c83c6f96d49b8cdc41eb15e18fde`, passed independent ZIP integrity and all 613/613 manifest file checks across 82 manifests. The dispatch source CSV records the seven confirmed absence paths. PR [#84](https://github.com/armanpreet-singh/meowCord/pull/84) is open and unmerged; PR-head checks are pending verification after this documentation update.

## Selected dependency identity

P0.71 captures the single P0.17 standard-SPDX row for `slint-tokio / dispatch 0.2.0`. This is a separate package from `dispatch2 0.3.1`, whose two-project records were previously handled by P0.37.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.2.0 | `bd0c93bb4b0c6d9b77f4435b0ae98c24d17f1c45b2ff844c6151a07256ca923b` |

The package manifest directly declares SPDX `MIT`. P0.17 records no native-build signal for this row. The LiveKit Cargo.lock does not contain `dispatch 0.2.0`; the archive crosswalk is scoped to the single Slint record.

## Pinned upstream and license scope

- Repository: `SSheldon/rust-dispatch`.
- Release tag: `0.2.0`, resolving to immutable commit `82d6c7a5b75dc0c71c3f46f87bb6c16a476f7748`.
- Commit tree: `709703d9e804416ef7b9156164b1b134d5228a73`.
- The release commit is unsigned; no cryptographic signature claim is made.
- Package manifest path: `Cargo.toml`, Git blob `8cc82a81526484217820b15c59af4bae8fb924fd`.
- README path: `README.md`, Git blob `2a6d1a4bb64a4014061265b2337f164bbe7799a0`.
- The package manifest declares `name = "dispatch"`, `version = "0.2.0"`, `license = "MIT"`, repository `http://github.com/SSheldon/rust-dispatch`, and `readme = "README.md"`. It does not declare `license-file`.
- The complete pinned tag tree has no root `LICENSE`, `LICENSE-MIT`, `LICENSE.txt`, `COPYING`, `COPYRIGHT`, `NOTICE` or `UNLICENSE` file. The source exporter independently probes these paths by immutable Git commit. The published crate archive is independently scanned for candidate license/notice files.

The MIT declaration is recorded as upstream metadata, while the absent license text is a separate evidence gap. Neither finding constitutes legal advice, compatibility clearance or redistribution approval.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Dispatch020CrateArchiveEvidence.ps1`
- `Test-Dispatch020CrateArchiveEvidence.ps1`
- `Export-Dispatch020UpstreamSourceEvidence.ps1`
- `Test-Dispatch020UpstreamSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source/license-absence verification. The workflow syntax-parses all four scripts.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Disposition

- The selected P0.17 target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source evidence capture does not select a license option or authorize redistribution.
- The absence of upstream license text remains an explicit evidence gap for review.

## Next action

Run exact-head Windows validation, independently audit the uploaded artifact, then open a PR against `main`. Do not merge without the required repository-owner authorization.

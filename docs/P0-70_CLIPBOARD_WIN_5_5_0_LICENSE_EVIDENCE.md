# P0.70 clipboard-win 5.5.0 archive and repository-license evidence

**Status:** Exact-head Windows Dependency License Inventory passed 256/256 on `audit/p0-70-clipboard-win-5-5-0-evidence-mainline`. The uploaded artifact passed independent ZIP, manifest and crate verification. PR preparation is next; no merge is implied.

## Selected dependency identity

P0.70 captures the single P0.17 standard-SPDX row for `slint-tokio / clipboard-win 5.5.0`.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 5.5.0 | `9b76efc7832e7f5d7c01ab24ca5cd8041a47dd58e2f6054bfb53a815a2b4bf6f` |

The published package manifest directly declares `BSL-1.0`. P0.17 records no native-build signal for this row.

## Pinned upstream and package include scope

- Repository: `DoumanAsh/clipboard-win`.
- Immutable release commit: `a71229f8eab05000491982a0e6b4b3e66b3e0c6c`.
- Package manifest Git blob: `1838018b0357334a15971f3754f7209bc4beab23`.
- Repository `LICENSE` Git blob: `36b7cd93cdfbac762f5be4c6ce276df2ea6305c2`.
- Repository `README.md` Git blob: `5d455b43274b7acaeb825ce599a75deb10c320cb`.
- The package manifest declares `license = "BSL-1.0"` and repository `https://github.com/DoumanAsh/clipboard-win`.
- Its `include` allowlist is exactly `["**/*.rs", "Cargo.toml", "README.md"]`. Repository `LICENSE` is therefore outside the declared package include set.
- The pinned repository `LICENSE` begins with Boost Software License, Version 1.0. This source-repository license is preserved separately from the published crate contents.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-ClipboardWin550CrateArchiveEvidence.ps1`
- `Test-ClipboardWin550CrateArchiveEvidence.ps1`
- `Export-ClipboardWin550WorkspaceSourceEvidence.ps1`
- `Test-ClipboardWin550WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source verification. The workflow syntax-parses all four scripts and verifies the exact one-row `slint-tokio` crosswalk.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Verified CI

Exact-head Dependency License Inventory [run 48743437170](https://github.com/armanpreet-singh/meowCord/actions/runs/48743437170) passed all 256 workflow steps. All six P0.70 gates passed, as did inherited archive/source checks, SPDX validation, source-license integrity, native build-footprint validation and the 839-row package-review queue test.

## Artifact audit

GitHub artifact [16500436984](https://github.com/armanpreet-singh/meowCord/actions/runs/48743437170/artifacts/16500436984) is 11,176,435 bytes with SHA-256 `99e8dc641f077cffb7f0a0d500d53449039c292529f1d5bbc2f501079a4145fa`.

Independent inspection confirmed:
- Downloaded artifact digest matched GitHub.
- ZIP integrity passed across 2,070 entries.
- All 80 compact manifests and all 602 file entries passed independent size and SHA-256 checks.
- No missing, unsafe or mismatched manifest paths were found.
- The published `.crate` archive is 23,906 bytes and matches the Slint Cargo.lock checksum exactly.
- The crate contains 18 regular files, zero non-regular entries, zero unsafe paths and zero license/notice candidates.
- The archive VCS commit identifies the same pinned `DoumanAsh/clipboard-win` release commit.
- The pinned package manifest, repository LICENSE and README Git blob identities all match.

The published crate's lack of a license/notice file remains distinct from the upstream repository's BSL-1.0 LICENSE evidence. This is a provenance finding, not a legal clearance or redistribution approval.

## Disposition

- The selected P0.17 target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not grant license clearance or authorize redistribution.
- Review of BSL-1.0 obligations and the overall Slint distribution license remains open.

## Next action

Open PR #83 against the P0.69 mainline history, validate exact PR-head inventory and LiveKit Windows checks, then proceed to P0.71. Do not merge without the required repository-owner authorization.

# P0.50 objc2-metal 0.2.2 Evidence Target

## 1. Exact dependency identity

P0.50 selects the single `slint-tokio` lockfile entry from the P0.17 Appendix A queue.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-metal` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `dd0cba1276f6023976a406a14ffa85e1fdd19df6b0f737b063b95f6c8c7aadd6` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No |

The separate `slint-tokio / objc2-metal 0.3.2` record has checksum `a0125f776a10d00af4152d74616409f0d4a2053a6f57fa5b7d6aa2854ac04794` and is a different dependency identity. It is explicitly out of scope. The archive fixture includes this second lockfile version and asserts that it is excluded from the 0.2.2 crosswalk. No Cargo manifest, lockfile, dependency, feature, SPDX declaration, or build configuration is changed by P0.50.

## 2. Immutable upstream source pin

The source repository is `madsmtm/objc2`, pinned to commit `e282618be4c3a3b9542957e0c8540e9588472ce8`. The package source path is `framework-crates/objc2-metal`.

Verified Git tree blob identities:
- Package `Cargo.toml`: `ae58d092be07fb06a02d86c040e8d68b77e36947`
- Workspace root `Cargo.toml`: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

The package manifest at this immutable commit identifies `objc2-metal` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and a direct `MIT` license declaration. The root workspace uses `framework-crates/*` membership and does not provide inherited workspace license metadata.

## 3. Evidence still required

The following work must be established from the exact published crate archive and Windows CI, not inferred from the source manifest:

1. Download the exact crates.io archive and verify its SHA-256 against the selected Cargo.lock record.
2. Validate archive paths, file types, package identity, and full SPDX metadata.
3. Extract embedded Cargo VCS metadata from the archive and prove its commit and package path match the immutable source pin.
4. Capture package manifest, workspace manifest, and root license from the archive-derived source commit, then compare Git blob IDs and byte hashes.
5. Run positive and negative Windows PowerShell fixtures, including checksum mismatch, wrong package metadata, unsafe archive paths, mutable source refs, altered source bytes, and explicit exclusion of the separate 0.3.2 lock row.
6. Independently inspect the CI artifact manifest and verify the original 92 Appendix A records and all 839 generated package-review records remain OPEN.

## 4. Current status

<badge>In progress</badge> P0.50 scope, package-specific capture scripts, and six Windows archive/source workflow gates are implemented. Exact-head CI and independent artifact verification are pending.

## 5. Review boundary

The upstream MIT declaration is source evidence only. It does not establish complete notices, resolve Apple SDK-derived materials, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.

## 6. P0.50 capture implementation

Four package-specific PowerShell scripts implement archive capture, pinned source capture, and positive/negative fixtures. The archive fixture also includes the distinct `objc2-metal 0.3.2` Cargo.lock record and confirms that only the 0.2.2 target enters the P0.50 evidence crosswalk. The Windows workflow includes four syntax checks and six archive/source capture, fixture, and verification stages. Exact-head CI and artifact inspection are pending.

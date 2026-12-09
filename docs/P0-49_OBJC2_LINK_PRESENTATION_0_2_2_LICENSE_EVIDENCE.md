# P0.49 objc2-link-presentation 0.2.2 Evidence Target

## 1. Exact dependency identity

P0.49 selects the single `slint-tokio` lockfile entry from the P0.17 Appendix A queue.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-link-presentation` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `a1a1ae721c5e35be65f01a03b6d2ac13a54cb4fa70d8a5da293d7b0020261398` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No |

This is the `objc2-link-presentation 0.2.2` record from `poc/slint-tokio-windows/Cargo.lock`. Other objc2 packages and version lines are separate dependency identities and are not included. No Cargo manifest, lockfile, dependency, feature, SPDX declaration, or build configuration is changed by P0.49.

## 2. Immutable upstream source pin

The source repository is `madsmtm/objc2`, pinned to commit `e282618be4c3a3b9542957e0c8540e9588472ce8`. The package source path is `framework-crates/objc2-link-presentation`.

Verified Git tree blob identities:
- Package `Cargo.toml`: `69544664383abf2c4d75cb3bdd1f0e58717797e8`
- Workspace root `Cargo.toml`: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

The package manifest at this immutable commit identifies `objc2-link-presentation` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and a direct `MIT` license declaration. The root workspace uses the `framework-crates/*` member pattern and has no `[workspace.package]` license inheritance block.

## 3. Evidence still required

The following work must be established from the exact published crate archive and Windows CI, not inferred from the source manifest:

1. Download the exact crates.io archive and verify its SHA-256 against the selected Cargo.lock record.
2. Validate archive paths, file types, package identity, and full SPDX metadata.
3. Extract embedded Cargo VCS metadata from the archive and prove its commit and package path match the immutable source pin.
4. Capture package manifest, workspace manifest, and root license from the archive-derived source commit, then compare Git blob IDs and byte hashes.
5. Run positive and negative Windows PowerShell fixtures, including checksum mismatch, wrong package metadata, unsafe archive paths, mutable source refs, and altered source bytes.
6. Independently inspect the CI artifact manifest and verify the original 92 Appendix A records and all 839 generated package-review records remain OPEN.

## 4. Current status

<badge>In progress</badge> P0.49 is scoped and pinned. Archive-derived VCS provenance, archive candidate count, Windows capture/test results, and independent artifact verification are pending.

## 5. Review boundary

The upstream MIT declaration is source evidence only. It does not establish complete notices, resolve Apple SDK-derived materials, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.

## 6. P0.49 capture implementation

Four package-specific PowerShell scripts implement archive capture, source capture, and positive/negative fixtures. The Windows workflow includes four syntax checks and six archive/source capture, fixture, and verification stages. Exact-head CI and artifact inspection are pending.

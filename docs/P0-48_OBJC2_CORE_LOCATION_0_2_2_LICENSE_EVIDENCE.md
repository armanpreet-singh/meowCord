# P0.48 objc2-core-location 0.2.2 Evidence Target

## 1. Exact dependency identity

P0.48 selects the single `slint-tokio` lockfile entry from the P0.17 Appendix A queue.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-core-location` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `000cfee34e683244f284252ee206a27953279d370e309649dc3ee317b37e5781` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No |

The similarly named `livekit-windows / objc2-core-location 0.3.2` lock entry has checksum `ca347214e24bc973fc025fd0d36ebb179ff30536ed1f80252706db19ee452009` and is a separate dependency identity. It is explicitly out of scope. No Cargo manifest, lockfile, dependency, feature, SPDX declaration, or build configuration is changed by P0.48.

## 2. Immutable upstream source pin

The source repository is `madsmtm/objc2`, pinned to commit `e282618be4c3a3b9542957e0c8540e9588472ce8`. The package source path is `framework-crates/objc2-core-location`.

Verified Git tree blob identities:
- Package `Cargo.toml`: `353861c70ff6873c94212b9735d28f417f6094ea`
- Workspace root `Cargo.toml`: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

The package manifest at this immutable commit identifies `objc2-core-location` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and a direct `MIT` license declaration.

## 3. Evidence still required

The following work is not complete and must not be inferred from the source-tree pin:

1. Download the exact crates.io archive and verify its SHA-256 against the selected Cargo.lock record.
2. Validate archive paths, file types, package identity, and full SPDX metadata.
3. Extract embedded Cargo VCS metadata from the archive and prove its commit and package path match the immutable source pin.
4. Capture package manifest, workspace manifest, and root license from the archive-derived source commit, then compare Git blob IDs and byte hashes.
5. Run positive and negative Windows PowerShell fixtures, including checksum mismatch, wrong package metadata, unsafe archive paths, mutable source refs, and altered source bytes.
6. Independently inspect the CI artifact manifest and verify the original 92 Appendix A records and all 839 generated package-review records remain OPEN.

## 4. Current status

<badge>In progress</badge> P0.48 is scoped and pinned. Archive-derived VCS provenance, package archive candidate count, Windows capture/test results, and artifact verification are pending.

## 5. Review boundary

The upstream MIT declaration is source evidence only. It does not establish complete notices, resolve Apple SDK-derived materials, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.


## 6. P0.48 capture implementation

Four package-specific PowerShell scripts now implement archive capture, source capture, and positive/negative fixtures. The Windows workflow adds four syntax checks and six archive/source capture, fixture and verification stages.

The source exporter and workflow pin the package manifest Git blob `353861c70ff6873c94212b9735d28f417f6094ea`, workspace manifest blob `101da673b2274b0824e2225bc2333c86a0c7da12`, and root MIT license blob `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`.

Archive-derived VCS capture, Windows execution and independent artifact-manifest inspection remain pending. Do not mark P0.48 complete until exact-head CI passes and all evidence manifests are reconciled.

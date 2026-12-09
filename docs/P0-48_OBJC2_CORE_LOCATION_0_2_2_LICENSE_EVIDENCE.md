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

The push-triggered Windows dependency-inventory run completed successfully and executed the P0.48 archive/source stages. Independent artifact inspection confirmed:

1. The exact 13,100-byte crates.io archive SHA-256 matches the selected Cargo.lock checksum.
2. Archive structure, package identity, MIT SPDX metadata, and embedded Cargo VCS commit/path passed workflow verification.
3. The three pinned source files match their expected Git blob IDs and recorded SHA-256/size values.
4. Positive and negative PowerShell fixtures passed, including archive checksum mismatch and pinned-source metadata/path checks.
5. All 361 entries across 40 artifact SHA-256 manifests were independently verified by size and SHA-256.
6. The generated review queue contains 839 OPEN rows, including 92 OPEN P2 records; the selected P0.17 row remains OPEN with zero package archive license/notice candidates.

The final pull-request event workflows still need terminal verification on the exact PR head.

## 4. Current status

<badge color="success">Push evidence verified</badge> P0.48 archive/source capture and artifact verification passed on push run [48251258391](https://github.com/armanpreet-singh/meowCord/actions/runs/48251258391). Exact-head PR inventory and LiveKit Windows checks remain pending on the current draft PR.

## 5. Review boundary

The upstream MIT declaration is source evidence only. It does not establish complete notices, resolve Apple SDK-derived materials, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.


## 6. P0.48 capture implementation

Four package-specific PowerShell scripts now implement archive capture, source capture, and positive/negative fixtures. The Windows workflow adds four syntax checks and six archive/source capture, fixture and verification stages.

The source exporter and workflow pin the package manifest Git blob `353861c70ff6873c94212b9735d28f417f6094ea`, workspace manifest blob `101da673b2274b0824e2225bc2333c86a0c7da12`, and root MIT license blob `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`.

The push workflow passed its six P0.48 stages. Artifact [16259345823](https://github.com/armanpreet-singh/meowCord/actions/runs/48251258391/artifacts/16259345823), digest `sha256:3d1b2a9832c7e777266c5bef0c88b92edf7d472b9fba69ac450aed1958d87b61`, was independently inspected: all 361 manifest entries passed size/SHA-256 verification. Exact-head PR dependency-inventory and LiveKit Windows workflows must still reach success before P0.48 is considered complete. PR #66 remains OPEN and DRAFT; do not merge without explicit owner authorization.

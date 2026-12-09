# P0.51 objc2-quartz-core 0.2.2 Evidence Target

## 1. Exact dependency identity

P0.51 selects exactly one P0.17 Appendix A record.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-quartz-core` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `e42bee7bff906b14b167da2bac5efe6b6a07e6f7c0a21a7308d40c960242dc7a` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No recorded signal |

The separate `objc2-quartz-core 0.3.2` lock identities are out of scope. The Slint 0.3.2 checksum is `96c1358452b371bf9f104e21ec536d37a650eb10f7ee379fff67d2e08d537f1f`; the distinct LiveKit Windows 0.3.2 row is also excluded. The archive fixture carries the Slint 0.3.2 row and asserts that the P0.51 0.2.2 crosswalk contains only the selected Slint record.

No Cargo manifest or lockfile, dependency declaration, feature, SPDX expression, build configuration, or application source is changed by this audit task.

## 2. Immutable upstream source pin

The source repository is `madsmtm/objc2`, pinned to immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`. The package source path is `framework-crates/objc2-quartz-core`.

Verified Git tree blob identities:

- Package `Cargo.toml`: `e5374dca9c2059ab7db2d2d7ba87d2da2cefe0cc`
- Workspace root `Cargo.toml`: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

The package manifest at this immutable commit identifies `objc2-quartz-core` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and a direct `MIT` declaration. The root workspace includes `framework-crates/*` and does not provide inherited workspace license metadata.

## 3. Capture implementation

Four package-specific PowerShell scripts implement exact archive capture, archive fixture validation, archive-derived immutable source capture, and pinned-source fixture validation. The Windows dependency-inventory workflow includes four PowerShell syntax validations and six package-specific capture, fixture, and verification stages.

The archive fixture deliberately includes the separate Slint `objc2-quartz-core 0.3.2` lock identity and verifies that it does not enter the 0.2.2 evidence crosswalk. The LiveKit Windows 0.3.2 identity remains explicitly outside the task scope.

## 4. Current status

<badge>In progress</badge> Implementation is committed on `audit/p0-51-objc2-quartz-core-0-2-2-evidence`. Exact-head Windows CI and independent artifact inspection are pending.

## 5. Review boundary

The upstream MIT declaration is source evidence only. It does not by itself establish complete third-party notices, resolve Apple SDK-derived materials, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.

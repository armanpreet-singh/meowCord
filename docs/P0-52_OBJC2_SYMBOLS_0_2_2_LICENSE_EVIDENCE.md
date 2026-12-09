# P0.52 objc2-symbols 0.2.2 Evidence Target

## 1. Exact dependency identity

P0.52 selects exactly one P0.17 Appendix A record.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-symbols` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `0a684efe3dec1b305badae1a28f6555f6ddd3bb2c2267896782858d5a78404dc` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No recorded signal |

The separate `objc2-quartz-core 0.2.2` record is an unrelated package identity and is included in the archive fixture as a negative crosswalk case. P0.52's final crosswalk must contain only the selected `objc2-symbols 0.2.2` row.

No Cargo manifest or lockfile, dependency declaration, feature, SPDX expression, build configuration, or application source is changed by this audit task.

## 2. Immutable upstream source pin

The source repository is `madsmtm/objc2`, pinned to immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`. The package source path is `framework-crates/objc2-symbols`.

Verified Git tree blob identities:

- Package `Cargo.toml`: `f7ec0c1e734e9db6de488c8a8043eb7efd4703b8`
- Workspace root `Cargo.toml`: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

The immutable package manifest directly declares version 0.2.2, repository `https://github.com/madsmtm/objc2`, and MIT. The root workspace includes `framework-crates/*` and does not provide inherited package license metadata.

## 3. Capture implementation

Four package-specific PowerShell scripts implement exact archive capture, archive fixture validation, archive-derived immutable source capture, and pinned-source fixture validation. The Windows dependency-inventory workflow includes four PowerShell syntax validations and six package-specific capture, fixture, and verification stages.

The archive fixture includes the separate `objc2-quartz-core 0.2.2` lock identity and verifies that it does not enter the `objc2-symbols 0.2.2` crosswalk.

## 4. Current status

<badge>In progress</badge> Package identity and immutable source pins are verified. Archive capture, Windows CI and independent artifact inspection are pending.

## 5. Review boundary

The upstream MIT declaration is source evidence only. It does not by itself establish complete third-party notices, resolve Apple SDK-derived materials, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.

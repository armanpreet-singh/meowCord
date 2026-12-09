# P0.52 objc2-symbols 0.2.2 License Evidence

## 1. Exact dependency identity

P0.52 captures the single P0.17 Appendix A record `slint-tokio / objc2-symbols 0.2.2`.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-symbols` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `0a684efe3dec1b305badae1a28f6555f6ddd3bb2c2267896782858d5a78404dc` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No signal recorded |

The unrelated `objc2-quartz-core 0.2.2` package identity was included in the negative archive fixture and excluded from the P0.52 crosswalk. The crosswalk contains only the selected Symbols record.

No Cargo manifest or lockfile, dependency declaration, feature, SPDX expression, build configuration, or application source is changed by this audit task.

## 2. Immutable upstream source provenance

The published crate records immutable source `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-symbols`.

| Source | Expected Git blob SHA-1 | Captured Git blob SHA-1 |
|---|---|---|
| Package `Cargo.toml` | `f7ec0c1e734e9db6de488c8a8043eb7efd4703b8` | Exact match |
| Workspace root `Cargo.toml` | `101da673b2274b0824e2225bc2333c86a0c7da12` | Exact match |
| Root `LICENSE.txt` | `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad` | Exact match |

The package manifest directly declares the exact name/version, repository `https://github.com/madsmtm/objc2`, and MIT. The root workspace includes `framework-crates/*` and does not provide inherited workspace package license metadata. The pinned root `LICENSE.txt` contains the MIT grant and conditions.

## 3. Windows CI and independent artifact verification

<badge>Done</badge> Exact implementation-head Windows workflow [48265499304](https://github.com/armanpreet-singh/meowCord/actions/runs/48265499304) completed successfully with **161/161 steps** and no failed steps. All six P0.52-specific archive/source capture, fixture, and verification stages passed.

Artifact [16265487869](https://github.com/armanpreet-singh/meowCord/actions/runs/48265499304/artifacts/16265487869) was downloaded and independently inspected:

- Artifact ZIP: 9,185,079 bytes; digest `sha256:91af51fca1085f80d6aeb0b6df2bbccf3287d6517427ce04d9f867709bcd389d`. The downloaded ZIP SHA-256 matches the GitHub artifact digest.
- Published crate archive: 3,626 bytes; SHA-256 `0a684efe3dec1b305badae1a28f6555f6ddd3bb2c2267896782858d5a78404dc`, matching the single selected Cargo.lock row.
- Archive structure: 8 regular members, zero directories and zero non-regular members, all under `objc2-symbols-0.2.2/`.
- Archive metadata: normalized package identity, direct MIT declaration, and repository match; embedded VCS commit/path match the immutable source pin.
- Archive license/notice candidates: zero. The archive review disposition therefore remains `OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE`.
- Project/lock crosswalk: exactly one row for `slint-tokio / objc2-symbols 0.2.2`; the unrelated Quartz Core package identity is not included.
- Compact manifest verification: all 8 archive entries and all 4 upstream source entries independently matched their recorded file sizes and SHA-256 values.
- All three captured source records match their expected Git blob SHA-1 identities.

## 4. P0.17 queue disposition

The generated package-review queue contains 839 records, and all **839 remain OPEN**. The target row is still:

- Priority: `P2`
- Category: `STANDARD_ID_MISSING_EVIDENCE`
- State: `OPEN`
- Declared Cargo license file: none
- File candidate count: `0`
- Native-build signal: none recorded

The P0.17 Appendix A still has 92 records, all OPEN. This task captures exact archive and source provenance; it does not close the legal-review queue item.

## 5. Review boundary

The upstream MIT SPDX declaration and pinned root license are source evidence only. They do not establish the full scope of generated/native materials, select meowCord's distribution license, or authorize redistribution. No package-review status or Cargo metadata was changed.

## 6. Implementation

Implementation commit: `7fac9a38ca07e695d46709209fee25c444845d37` on `audit/p0-52-objc2-symbols-0-2-2-evidence`. Four package-specific PowerShell scripts, four syntax validations, and six workflow gates were added. Changes are limited to audit tooling and documentation. No Cargo manifests/lockfiles, dependencies, features, build configuration, or application source were changed.

An intermediate workflow wiring commit `d55dfcc16d7f79d42293009943889c3ae4d0ebc1` was pushed before the four new script files had been added and its run [48265452456](https://github.com/armanpreet-singh/meowCord/actions/runs/48265452456) stopped at inventory script syntax validation. That incomplete commit was superseded by the complete implementation commit above, whose exact-head workflow passed all 161 steps.

No PR was opened and no merge was performed.

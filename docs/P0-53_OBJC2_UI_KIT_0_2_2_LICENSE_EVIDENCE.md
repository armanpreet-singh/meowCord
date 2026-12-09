# P0.53 objc2-ui-kit 0.2.2 License Evidence

## 1. Exact dependency identity

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-ui-kit` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `b8bb46798b20cd6b91cbd113524c490f1686f4c4e8f49502431415f3512e2b6f` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No signal recorded |

The separate `objc2-ui-kit 0.3.2` lock row has checksum `d87d638e33c06f577498cbcc50491496a3ed4246998a7fbba7ccb98b1e7eab22` and is not part of this task. The fixture also excludes unrelated `objc2-quartz-core 0.2.2` from the target crosswalk.

No Cargo manifest/lockfile, dependency, feature, SPDX expression, build configuration, or application source is changed.

## 2. Immutable upstream source pin

The package identifies `madsmtm/objc2`, pinned to commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-ui-kit`.

| Source | Expected Git blob SHA-1 |
|---|---|
| Package `Cargo.toml` | `714cd03a421ea80c45289e9149e8556a1eb733b9` |
| Workspace root `Cargo.toml` | `101da673b2274b0824e2225bc2333c86a0c7da12` |
| Root `LICENSE.txt` | `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad` |

The package manifest declares version 0.2.2, repository and MIT. These are source-provenance facts, not a redistribution determination.

## 3. Implementation

Four package-specific PowerShell scripts implement exact archive capture, archive fixture validation, pinned-source capture and source fixture validation. The Windows dependency inventory workflow adds syntax validation and six archive/source capture, fixture and verification stages.

The archive fixture contains the separate `objc2-ui-kit 0.3.2` lock row and unrelated `objc2-quartz-core 0.2.2` row. Only `slint-tokio / objc2-ui-kit 0.2.2` may appear in the target crosswalk.

## 4. Verification status

**Windows CI pending.** PowerShell parsing, fixture execution, exact crate checksum/VCS proof, and independent artifact verification must pass before P0.53 is complete.

The P0.17 target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.

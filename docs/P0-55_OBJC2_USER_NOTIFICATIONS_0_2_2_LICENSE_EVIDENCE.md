# P0.55 objc2-user-notifications 0.2.2 Archive and Pinned Source Evidence

## 1. Exact dependency identity

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Package | `objc2-user-notifications` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `76cfcbf642358e8689af64cee815d139339f3ed8ad05103ed5eaf73db8d84cb3` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No signal recorded |

The selected identity is the single `slint-tokio` 0.2.2 lockfile row. The separate `livekit-windows / objc2-user-notifications 0.3.2` row has checksum `9df9128cbbfef73cda168416ccf7f837b62737d748333bfe9ab71c245d76613e` and SPDX expression `Zlib OR Apache-2.0 OR MIT`. It is a distinct project/version identity and is explicitly excluded. No Cargo manifest, lockfile, dependency, feature, SPDX expression, or build configuration is changed.

## 2. Immutable upstream source pin

The upstream repository is `madsmtm/objc2`, pinned to immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, package path `framework-crates/objc2-user-notifications`.

| Source | Expected Git blob SHA-1 |
|---|---|
| Package `Cargo.toml` | `78c48933ebb37464dbf605e32027925dfc66d5cb` |
| Workspace root `Cargo.toml` | `101da673b2274b0824e2225bc2333c86a0c7da12` |
| Root `LICENSE.txt` | `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad` |

The pinned package manifest declares package `objc2-user-notifications` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and a direct `MIT` license expression. The workspace includes `framework-crates/*` and has no `[workspace.package]` license inheritance section.

## 3. Evidence required for completion

1. Capture the published `objc2-user-notifications-0.2.2.crate` archive and verify its SHA-256 against the selected Slint Cargo.lock record.
2. Validate archive paths, entry types, package identity, normalized manifest metadata, and package license/notice candidates.
3. Extract embedded Cargo VCS metadata and verify the immutable commit and package source path.
4. Capture the package manifest, upstream workspace manifest, and root MIT license from that archive-derived commit.
5. Verify all three Git blob identities, file sizes, and SHA-256 values.
6. Execute positive and negative PowerShell fixtures, including archive checksum mismatch, invalid metadata/path, the separate LiveKit 0.3.2 identity, and an unrelated 0.2.2 crate identity.
7. Independently inspect the resulting CI artifact and verify the 92 P0.17 Appendix A rows and 839 generated package-review rows remain OPEN.

## 4. Current implementation status

P0.55 scope, lockfile checksum, and immutable source pins are verified. Four package-specific PowerShell scripts and six Windows workflow gates are committed on `audit/p0-55-objc2-user-notifications-0-2-2-evidence`. Archive-derived VCS provenance, package archive candidate count, Windows fixture execution, exact-head CI, and artifact reconciliation are pending. Do not mark P0.55 complete until all gates pass on the exact PR head.

## 5. Review boundary

The upstream MIT declaration is source-provenance evidence only. It does not resolve all third-party/native materials, select meowCord's distribution license, authorize redistribution, or constitute legal approval. Keep the P0.17 target row `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`. All 839 generated package-review records remain OPEN.

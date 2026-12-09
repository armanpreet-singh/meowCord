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

## 3. Captured and verified evidence

1. The exact published `objc2-user-notifications-0.2.2.crate` archive is 9,600 bytes and its SHA-256 matches the single Slint Cargo.lock record: `76cfcbf642358e8689af64cee815d139339f3ed8ad05103ed5eaf73db8d84cb3`.
2. The archive contains 22 regular entries and no symlinks or other non-regular entries. The package-level license/notice candidate collector found zero candidates.
3. The archive's embedded Cargo VCS metadata identifies `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8` and package path `framework-crates/objc2-user-notifications`.
4. The normalized manifest reports package identity `objc2-user-notifications 0.2.2`, direct license `MIT`, and repository `https://github.com/madsmtm/objc2`.
5. The pinned package manifest, workspace root manifest, and root `LICENSE.txt` match their expected Git blob SHA-1 values: `78c48933ebb37464dbf605e32027925dfc66d5cb`, `101da673b2274b0824e2225bc2333c86a0c7da12`, and `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`.
6. Positive and negative archive/source fixtures passed, including checksum mismatch, invalid metadata/path, an unrelated 0.2.2 lock identity, and the separate LiveKit 0.3.2 identity.
7. The exact-head Windows dependency inventory [48315710991](https://github.com/armanpreet-singh/meowCord/actions/runs/48315710991) passed 179/179 steps. Artifact [16292456401](https://github.com/armanpreet-singh/meowCord/actions/runs/48315710991/artifacts/16292456401) is 9,563,977 bytes, digest `sha256:ea9d74c5a0513c2d85f1ffddc0b1e4b08a2351c3fbd05b2dfe08edcfaedcb467`; ZIP integrity passed, and all 445 entries across 54 compact manifests matched recorded sizes and SHA-256 values.
8. The generated package-review queue contains 839 rows, all OPEN (2 P0, 45 P1, 92 P2, 700 P3). The selected P0.17 record remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`, zero candidate evidence, and no native-build signal.

## 4. Completion status

<badge color="success">Evidence capture and CI verified</badge> P0.55 is complete on `audit/p0-55-objc2-user-notifications-0-2-2-evidence`. The verified CI tree was reconciled with main and owner-authorized MergeGuard in merge commit `f98524af2d12cd5b76e2626ec171f9250e9f37ba`. The P0.17 review row deliberately remains OPEN; zero candidates is not license clearance.

## 5. Review boundary

The upstream MIT declaration is source-provenance evidence only. It does not resolve all third-party/native materials, select meowCord's distribution license, authorize redistribution, or constitute legal approval. Keep the P0.17 target row `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`. All 839 generated package-review records remain OPEN.

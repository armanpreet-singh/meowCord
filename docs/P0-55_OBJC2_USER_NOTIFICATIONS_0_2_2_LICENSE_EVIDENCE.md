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

## 3. Verified archive and source evidence

1. Capture the published `objc2-user-notifications-0.2.2.crate` archive and verify its SHA-256 against the selected Slint Cargo.lock record.
2. Validate archive paths, entry types, package identity, normalized manifest metadata, and package license/notice candidates.
3. Extract embedded Cargo VCS metadata and verify the immutable commit and package source path.
4. Capture the package manifest, upstream workspace manifest, and root MIT license from that archive-derived commit.
5. Verify all three Git blob identities, file sizes, and SHA-256 values.
6. Execute positive and negative PowerShell fixtures, including archive checksum mismatch, invalid metadata/path, the separate LiveKit 0.3.2 identity, and an unrelated 0.2.2 crate identity.
7. Independently inspect the resulting CI artifact and verify the 92 P0.17 Appendix A rows and 839 generated package-review rows remain OPEN.

## 4. Verified CI and artifact results

The exact-head push workflow [48315710991](https://github.com/armanpreet-singh/meowCord/actions/runs/48315710991) passed all **179/179 steps**, including all six P0.55 archive/source capture, fixture and verification gates.

- Workflow artifact [16292456401](https://github.com/armanpreet-singh/meowCord/actions/runs/48315710991/artifacts/16292456401) is 9,563,977 bytes; downloaded ZIP SHA-256 matched GitHub's published digest `sha256:ea9d74c5a0513c2d85f1ffddc0b1e4b08a2351c3fbd05b2dfe08edcfaedcb467`, and ZIP integrity validation passed.
- The published `objc2-user-notifications-0.2.2.crate` is 9,600 bytes, matching the single Slint Cargo.lock checksum exactly. It has 22 regular members, no non-regular members and zero package-level license/notice candidates.
- Archive-derived Cargo VCS provenance matches `madsmtm/objc2`, commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-user-notifications`.
- Independent ZIP inspection verified all 8 archive manifest entries and all 4 pinned-source manifest entries by byte size and SHA-256. All three canonical Git blob SHA-1 identities match the pinned package manifest, workspace manifest and root `LICENSE.txt`.
- The archive crosswalk contains exactly one record: `slint-tokio / objc2-user-notifications 0.2.2`. The distinct `livekit-windows / objc2-user-notifications 0.3.2` record remains excluded from P0.55 scope.
- The P0.17 Appendix A remains 92/92 OPEN. The generated package-review queue remains 839/839 OPEN. The selected row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero archive candidates and no recorded native-build signal.

P0.55 implementation is complete on `audit/p0-55-objc2-user-notifications-0-2-2-evidence`. No PR has been opened and no merge was performed for P0.55.
## 5. Review boundary

The upstream MIT declaration is source-provenance evidence only. It does not resolve all third-party/native materials, select meowCord's distribution license, authorize redistribution, or constitute legal approval. Keep the P0.17 target row `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`. All 839 generated package-review records remain OPEN.

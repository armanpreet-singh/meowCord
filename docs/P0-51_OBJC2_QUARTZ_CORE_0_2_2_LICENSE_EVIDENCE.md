# P0.51 objc2-quartz-core 0.2.2 License Evidence

## 1. Exact dependency identity

P0.51 captures the single P0.17 Appendix A record `slint-tokio / objc2-quartz-core 0.2.2`.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-quartz-core` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `e42bee7bff906b14b167da2bac5efe6b6a07e6f7c0a21a7308d40c960242dc7a` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No signal recorded |

The separate `objc2-quartz-core 0.3.2` lock identities were excluded. The Slint 0.3.2 checksum was included in the negative archive fixture and explicitly excluded from the P0.51 crosswalk. The distinct LiveKit Windows 0.3.2 record also remains outside this task.

## 2. Immutable upstream source provenance

The published crate records immutable source `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-quartz-core`.

| Source | Expected Git blob SHA-1 | Captured Git blob SHA-1 |
|---|---|---|
| Package `Cargo.toml` | `e5374dca9c2059ab7db2d2d7ba87d2da2cefe0cc` | Exact match |
| Workspace root `Cargo.toml` | `101da673b2274b0824e2225bc2333c86a0c7da12` | Exact match |
| Root `LICENSE.txt` | `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad` | Exact match |

The package manifest directly declares name/version, repository `https://github.com/madsmtm/objc2`, and MIT. The workspace includes `framework-crates/*` and does not provide inherited workspace license metadata. The pinned root `LICENSE.txt` contains the MIT grant and conditions.

## 3. Windows CI and independent artifact verification

<badge>Done</badge> Exact implementation-head Windows workflow [48263503465](https://github.com/armanpreet-singh/meowCord/actions/runs/48263503465) completed successfully with **155/155 steps** and no failed steps. All six P0.51-specific archive/source capture, fixture, and verification stages passed.

Artifact [16264620923](https://github.com/armanpreet-singh/meowCord/actions/runs/48263503465/artifacts/16264620923) was downloaded and independently inspected:

- Artifact ZIP: 9,169,555 bytes; digest `sha256:c5847e181f4552e3c32f4820303f37b58410ad03017135b19918d567cf57e72c`. The downloaded ZIP SHA-256 matches the GitHub artifact digest.
- Published crate archive: 21,306 bytes; SHA-256 `e42bee7bff906b14b167da2bac5efe6b6a07e6f7c0a21a7308d40c960242dc7a`, matching the selected Cargo.lock row.
- Archive structure: 38 regular members, zero directories and zero non-regular members, all under `objc2-quartz-core-0.2.2/`.
- Archive metadata: normalized package identity and MIT declaration match; embedded VCS commit/path match the immutable source pin.
- Archive license/notice candidates: zero. The archive review disposition therefore remains `OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE`.
- Project/lock crosswalk: exactly one row for `slint-tokio / objc2-quartz-core 0.2.2`; the separate 0.3.2 identity is not included.
- Compact manifest verification: all 8 archive entries and all 4 upstream source entries independently matched recorded file sizes and SHA-256 values.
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

Implementation commit: `db96e960eeb231bfb75a48368b0ab9fdd882bf47` on `audit/p0-51-objc2-quartz-core-0-2-2-evidence`. Four package-specific PowerShell scripts, four syntax validations, and six workflow stages were added. Changes are limited to audit tooling and documentation. No Cargo manifests/lockfiles, dependencies, features, build configuration, or application source were changed.

No PR was opened and no merge was performed.

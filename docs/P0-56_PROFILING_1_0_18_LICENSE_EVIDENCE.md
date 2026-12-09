# P0.56 profiling 1.0.18 Archive and Pinned Source Evidence

## 1. Exact dependency identity

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Package | `profiling` |
| Version | `1.0.18` |
| Cargo.lock SHA-256 | `3d595e54a326bc53c1c197b32d295e14b169e3cfeaa8dc82b529f947fba6bcf5` |
| Cargo SPDX declaration | `MIT OR Apache-2.0` |
| P0.17 native-build signal | No signal recorded |

The selected identity is the single `slint-tokio` 1.0.18 lockfile row. No `profiling` row exists in the `livekit-windows` lockfile. The full SPDX expression `MIT OR Apache-2.0` must remain unchanged; do not simplify or select one license option. No Cargo manifest, lockfile, dependency, feature, SPDX expression, or build configuration is changed by P0.56.

## 2. Immutable upstream release source pin

The upstream repository is `aclysma/profiling`, pinned to release commit `8271551172eb6fa4cba47369aedd93790c623df9` (commit message: `Release 1.0.18`). The package source path is `profiling`.

| Source | Expected Git blob SHA-1 |
|---|---|
| Package `profiling/Cargo.toml` | `f1a1a97cfa6e3b1bcafc6f53c91671cecf319f43` |
| Workspace root `Cargo.toml` | `8e089ad85fc2ed9a59bad17a08fc10ab762a5251` |
| Root `LICENSE-MIT` | `6a84e059ad8b43e03c2b06bc2af4dc1d8442808d` |
| Root `LICENSE-APACHE` | `139dce95d473c201a8561ef17536314d8b8cda65` |

The immutable package manifest declares version `1.0.18`, repository `https://github.com/aclysma/profiling`, and a direct `MIT OR Apache-2.0` expression. The upstream workspace manifest contains no `[workspace.package]` license inheritance section. Both upstream license files are separately pinned because the manifest declares the full dual-license option.

## 3. Captured and independently verified evidence

- Exact-head Windows workflow [48328289717](https://github.com/armanpreet-singh/meowCord/actions/runs/48328289717) passed all 185 steps on branch implementation head `9feaaf0b571ea65cdf3ee079201eeb76c203cab9`. The run includes the six P0.56 archive/source stages, SPDX validation, source-license validation, native-build footprint verification, and package-review queue tests.
- Published archive: 11,931 bytes; SHA-256 `3d595e54a326bc53c1c197b32d295e14b169e3cfeaa8dc82b529f947fba6bcf5`, matching the exact Slint Cargo.lock checksum. It has 13 regular archive members and zero non-regular members.
- Embedded `.cargo_vcs_info.json` matches commit `8271551172eb6fa4cba47369aedd93790c623df9` and path `profiling`. The archive manifest directly declares `MIT OR Apache-2.0`; no native-build signal is recorded.
- The published crate contains **zero** license/notice candidate files. The package archive therefore does not close the P0.17 evidence gap. The separately captured upstream `LICENSE-MIT` and `LICENSE-APACHE` files are source-provenance evidence, not archive-contained notices.
- All four immutable upstream Git blob identities matched. Captured file sizes were package manifest 1,582 bytes, workspace manifest 111 bytes, MIT license 1,093 bytes, and Apache license 10,818 bytes. Each file also matched its exported byte-size and SHA-256 manifest record.
- CI artifact [16297457273](https://github.com/armanpreet-singh/meowCord/actions/runs/48328289717/artifacts/16297457273) is 9,591,547 bytes with digest `sha256:9d914e078a16e5c433bfb9e34edcbb9142fdf0022620bc2f6742021b1405365e`. Independent ZIP integrity passed. All 56 compact SHA-256 manifests and all 458 referenced file size/SHA-256 checks passed with zero missing files and zero mismatches.
- The artifact contains 839 dependency inventory rows and 839 package-review queue rows. Every queue row remains OPEN. The exact target row is P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN, with zero package-level license/notice candidates.

## 4. Completion status

P0.56 implementation and evidence capture are complete on `audit/p0-56-profiling-1-0-18-evidence`. The six P0.56 stages passed on implementation head `9feaaf0b571ea65cdf3ee079201eeb76c203cab9`; artifact `16297457273` was independently inspected as recorded above. Exact-head Windows CI and independent artifact reconciliation passed. The branch has not been merged into `main`.

## 5. Review boundary

The upstream dual-license declaration is source-provenance evidence only. It does not establish completeness of notices in the published package, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`; preserve all 839 generated package-review records as OPEN.

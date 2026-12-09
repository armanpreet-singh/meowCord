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

## 3. Evidence required for completion

1. Capture the published `profiling-1.0.18.crate` and verify its SHA-256 against the Slint Cargo.lock record.
2. Validate archive paths, entry types, package identity, normalized manifest, and candidate license/notice files.
3. Extract embedded Cargo VCS metadata and prove its commit/path match the immutable release source pin.
4. Capture package manifest, root workspace manifest, `LICENSE-MIT`, and `LICENSE-APACHE` from the archive-derived commit.
5. Verify all four Git blob identities plus byte sizes and SHA-256 values.
6. Run positive and negative PowerShell fixtures, including checksum mismatch, wrong package identity, unsafe paths, changed metadata and altered pinned source bytes.
7. Independently inspect the resulting CI artifact and verify the P0.17 target row and all 839 package-review rows remain OPEN.

## 4. Current implementation status

P0.56 target identity and pinned upstream source expectations are verified. Archive-derived VCS metadata, archive candidate count, Windows fixtures, six CI stages, and artifact reconciliation remain pending on `audit/p0-56-profiling-1-0-18-evidence`. Do not mark P0.56 complete until the exact feature-branch head passes Windows CI and its artifact is independently verified.

## 5. Review boundary

The upstream dual-license declaration is source-provenance evidence only. It does not establish completeness of notices in the published package, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`; preserve all 839 generated package-review records as OPEN.

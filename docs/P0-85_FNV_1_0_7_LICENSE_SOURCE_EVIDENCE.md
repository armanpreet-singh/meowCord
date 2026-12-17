# P0.85: fnv 1.0.7 Archive and Pinned Source Evidence

**Status:** In progress. Archive/source exporters, positive/negative fixtures and Dependency License Inventory workflow integration are staged on the P0.85 branch. Exact Windows CI and independent artifact inspection are pending.

**Branch:** `audit/p0-85-fnv-1-0-7-archive-source-evidence`

**Base:** P0.84 merge commit `4f70f227c0c04012a58ae07fe0c73dc83ca8b2fa`.

## 1. Exact queue and package identity

P0.85 selects the LiveKit Windows queue record for `fnv 1.0.7`. Its identity is:

| Field | Value |
|---|---|
| Project | `livekit-windows` |
| Package | `fnv` |
| Version | `1.0.7` |
| Cargo.lock SHA-256 | `3f9eec918d3f24069decb9af1554cad7c880e2da24a9afd88aca000531ab82c1` |
| Original Cargo license value | `Apache-2.0 / MIT` |
| Review priority/category | `P1 / LEGACY_SEPARATOR_SOURCE_TEXT` |
| Native build signal | No |
| Current review state | `OPEN` |

The upstream repository recorded by the published Cargo manifest is `https://github.com/servo/rust-fnv`. The immutable source commit and package path will be read from the published archive's `.cargo_vcs_info.json`, not inferred from a branch or tag.

The prior inventory already captured two actual package-local license files:

| File | Size | SHA-256 |
|---|---:|---|
| `LICENSE-APACHE` | 10,847 bytes | `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` |
| `LICENSE-MIT` | 1,056 bytes | `65fdb6c76cd61612070c066eec9ecdb30ee74fb27859d0d9af58b9f499fd0c3e` |

The evidence exporter independently captures these files from the exact archive, hashes every package member and checks the full source tree against the archive-derived immutable commit.

## 2. Capture and verification requirements

P0.85 adds:

1. Exact crates.io archive SHA-256 verification against the LiveKit Cargo.lock entry.
2. Safe tar member validation, including path traversal, duplicate member and non-regular file rejection.
3. Published package name/version/repository/license metadata checks.
4. Package member inventory with sizes and SHA-256 hashes, including both license texts.
5. Archive-derived Cargo VCS commit and package path capture.
6. Published source-member crosswalk to immutable Git source by byte size, SHA-256 and Git blob SHA-1.
7. Separate probes for root and package-level LICENSE/NOTICE context.
8. Positive and negative fixtures for archive checksum and license metadata drift.

## 3. License interpretation boundary

The original Cargo string `Apache-2.0 / MIT` is retained verbatim as `UNRESOLVED_LEGACY_SLASH`. The existence of both license texts establishes that both texts are present in the published archive. It does not, by itself, decide whether the intended grant is a choice or another legal arrangement. P0.85 does not rewrite the metadata to SPDX `OR`, select a license option, close the queue row or approve redistribution.

The P0.85 exact-head Inventory and LiveKit Windows checks, followed by independent artifact verification, are required before the evidence capture is complete. The P1 row remains OPEN pending human review of the exact published package, its pinned source and the actual grant.

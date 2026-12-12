# P0.77: taffy 0.15.1 Archive and Source License Evidence

**Status:** Evidence exporters and CI integration are staged on `audit/p0-77-taffy-0-15-1-evidence-mainline-rebased`. Draft PR [#94](https://github.com/armanpreet-singh/meowCord/pull/94) is based directly on `main` after P0.76 PR #92 merged. Windows archive/source validation is pending.

## Package identity

- Project: `slint-tokio`
- Package: `taffy`
- Version: `0.15.1`
- Cargo.lock checksum: `31f7bd2d97198df05186f93a3a3c306845f40e8b3c22bf9279cdd7e5cf5fea7d`
- Upstream repository: [DioxusLabs/taffy](https://github.com/DioxusLabs/taffy)
- Release tag: [v0.15.1](https://github.com/DioxusLabs/taffy/tree/v0.15.1)
- Tag commit: `0064bd54cbe38bf1d8bcd6ec6ab0704d45fb048a`
- Package path in upstream repository: repository root, to be confirmed from the published archive's `.cargo_vcs_info.json`.

The lockfile check requires exactly one registry-sourced `taffy 0.15.1` row in the Slint PoC and no matching row in the LiveKit PoC. The exporter requires the exact checksum above before examining the cached crate archive.

## Immutable upstream source observations

The GitHub files at the pinned v0.15.1 tag return these Git blob identities:

| File | Git blob SHA-1 |
|---|---|
| `Cargo.toml` | `b39182794fd3d4203254faf67277269a4f500618` |
| `README.md` | `11e2f4788502f6f33a66795c01227c99fecca41f` |
| `src/lib.rs` | `c18fa64440b24a1ebb56c5b7d681c5761c7308db` |
| Root `LICENSE` | `f6b3d8f95569d0dfca076b6b24901b2a4a89aca8` |

The pinned manifest declares `license = "MIT"`, identifies the DioxusLabs/taffy repository, and has this explicit package include list:

- `src/**/*`
- `examples/**/*`
- `Cargo.toml`
- `README.md`

The include list does not explicitly name a LICENSE file. The repository-root LICENSE exists at the tag and contains MIT license text. **Do not infer published archive contents from the include list alone.** The Windows exporter scans the actual checksum-matched .crate archive, inventories every package file, and reports explicitly whether a root LICENSE or any other license/notice candidate was included.

The pinned tag has no root `build.rs`; the archive exporter independently checks the published package for one. Build-script presence and native-link classification are recorded separately from manifest license metadata.

## Reproducible evidence pipeline

The P0.77 scripts:

1. Require the exact taffy row and checksum in both PoC lockfiles.
2. Locate the cached `taffy-0.15.1.crate`, verify its SHA-256, list its entries and safely extract them.
3. Record normalized/original manifests, Cargo VCS metadata, README, library source and every package file.
4. Derive the source commit and package path from the archive's Cargo VCS metadata. Check the commit independently against the immutable release tag.
5. Compare every published source file to the exact Git commit by size, SHA-256 and Git blob SHA-1.
6. Preserve the repository-root MIT LICENSE as a separate evidence item and report whether it is present in the published archive.
7. Probe root, `src/` and `examples/` license/notice paths and the source-tree `build.rs` path.
8. Generate compact SHA-256 manifests and validate each recorded evidence file.

**Validation status:** Waiting for the P0.77 Windows workflow run. No archive size, package-local license count or source crosswalk count is asserted until that run succeeds.

## Review disposition

The P0.17 `taffy 0.15.1` package-review row remains **OPEN**. The upstream manifest's MIT expression and root license are evidence inputs, not a legal compatibility conclusion or redistribution approval. All 839 package-review queue rows remain OPEN pending the required human review.

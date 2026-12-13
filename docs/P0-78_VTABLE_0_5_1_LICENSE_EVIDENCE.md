# P0.78: vtable 0.5.1 and vtable-macro 0.5.1 Package-Pair Evidence

**Status:** Archive/source exporters, regression guards, orchestration and Windows inventory workflow integration are committed on `audit/p0-78-vtable-pair-0-5-1-evidence-mainline`. Published archive and source crosswalk validation are pending Windows CI.

## Target pair

Both crates are registry dependencies in `slint-tokio`. They are captured together because `vtable 0.5.1` directly depends on `vtable-macro = 0.5.1`.

| Package | Version | Cargo.lock SHA-256 | Cargo SPDX | Upstream package path |
|---|---:|---|---|---|
| `vtable` | 0.5.1 | `b61cfbcacfc3669ee9afb88566e2b5eb7de86ebcf7b81409c3f8a767e0e0e7ce` | MIT OR Apache-2.0 | `helper_crates/vtable` |
| `vtable-macro` | 0.5.1 | `66a8daeaea1a2d710306a00be752bda09b11011e4aa0e816ad768348491a1ab6` | MIT OR Apache-2.0 | `helper_crates/vtable/macro` |

The lockfile validation requires each registry package exactly once in the Slint Cargo.lock and zero occurrences in the LiveKit Cargo.lock.

## Pinned upstream source

- Repository: [slint-ui/slint](https://github.com/slint-ui/slint)
- Tag: [v1.19.1](https://github.com/slint-ui/slint/tree/v1.19.1)
- Immutable tag commit: `5d235f5fbf237c74d18c1c6af4dd1821fe46acd0`
- `helper_crates/vtable/Cargo.toml` Git blob: `ac22ef9d08f3e7b5f42fe3bcbf662976e838b57c`
- `helper_crates/vtable/macro/Cargo.toml` Git blob: `cddae7fe8d097ab374649a6429f9a0027642942f`

The pinned source tree contains the following package-local license files:

| Package | MIT text Git blob SHA-1 | Apache-2.0 text Git blob SHA-1 |
|---|---|---|
| `vtable` | `311c4dbf056ba54aed69fe3c0cd72b83c5509ef3` | `85e6c3285921194baed55143030c30b46f66ba61` |
| `vtable-macro` | `93480b448d2eb89cc71022532c371cefd21514fb` | `9f0f8ffdbe41352a0e120edb0b7431c09e5a75b9` |

The repository-level `LICENSE.md`, root `Cargo.toml`, and canonical root `LICENSES/MIT.txt` and `LICENSES/Apache-2.0.txt` are separate upstream context. They are not substituted for published crate members. The actual crates.io archives remain authoritative for package contents.

## Evidence pipeline

The Windows collector:

1. Verifies each package's exact registry checksum against its unique Slint Cargo.lock row and confirms no LiveKit lockfile occurrence.
2. Locates and SHA-256 verifies each cached .crate archive, safely lists/extracts package contents, and inventories every package file.
3. Reads the normalized/original manifests and `.cargo_vcs_info.json`, validating SPDX expression, repository, immutable commit and package path.
4. Scans the real published archives for package-local license/notice files, including all members under `LICENSES/`.
5. Records build-script and native-link signals separately from SPDX metadata.
6. Crosswalks every published source file against the archive-pinned source commit by size, SHA-256 and Git blob SHA-1. `Cargo.toml.orig` is compared to the upstream package `Cargo.toml`; generated manifest/VCS metadata is labeled separately.
7. Probes package-local MIT/Apache license paths, repository license context and `build.rs`.
8. Produces evidence CSVs and SHA-256 manifests, then verifies every recorded file and manifest.

**Validation status:** The exact archive/source capture has not run yet. No archive size, package-local license-file count or source crosswalk count is asserted at this checkpoint.

## Review disposition

Both P0.17 target rows remain `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN` pending published archive evidence and human license/notice review. The SPDX expression and the existence of versioned source license texts are evidence inputs, not legal clearance or redistribution approval. All 839 package-review queue rows remain OPEN.

# P0.78: vtable 0.5.1 and vtable-macro 0.5.1 Package-Pair Evidence

**Status:** The first Windows inventory run [49088674161](https://github.com/armanpreet-singh/meowCord/actions/runs/49088674161) exposed an incorrect source pin. Both published archives embed Slint commit `e436f546f71481d786cbc2a74316b1be1ef678c1` (v1.19.0), not the initially expected v1.19.1 commit. The failed-run artifact [16665457953](https://github.com/armanpreet-singh/meowCord/actions/runs/49088674161/artifacts/16665457953) was downloaded and both `.cargo_vcs_info.json` files inspected. Exporters and regression guards are corrected to use the archive-derived commit; fresh Windows validation is pending.

## Target pair

Both crates are registry dependencies in `slint-tokio`. They are captured together because `vtable 0.5.1` directly depends on `vtable-macro = 0.5.1`.

| Package | Version | Cargo.lock SHA-256 | Cargo SPDX | Upstream package path |
|---|---:|---|---|---|
| `vtable` | 0.5.1 | `b61cfbcacfc3669ee9afb88566e2b5eb7de86ebcf7b81409c3f8a767e0e0e7ce` | MIT OR Apache-2.0 | `helper_crates/vtable` |
| `vtable-macro` | 0.5.1 | `66a8daeaea1a2d710306a00be752bda09b11011e4aa0e816ad768348491a1ab6` | MIT OR Apache-2.0 | `helper_crates/vtable/macro` |

The lockfile validation requires each registry package exactly once in the Slint Cargo.lock and zero occurrences in the LiveKit Cargo.lock.

## Pinned upstream source

- Repository: [slint-ui/slint](https://github.com/slint-ui/slint)
- Tag: [v1.19.0](https://github.com/slint-ui/slint/tree/v1.19.0)
- Immutable tag commit: `e436f546f71481d786cbc2a74316b1be1ef678c1`
- Archive-derived Cargo VCS metadata in both published crates records this exact commit, with paths `helper_crates/vtable` and `helper_crates/vtable/macro`.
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

**Failed-run diagnosis:** The exact Cargo.lock archive checksums were reached and accepted. The archive exporter then failed closed because its source expectation was pinned to v1.19.1 (`5d235f5...`), while `vtable 0.5.1` embeds v1.19.0 (`e436f546...`). Both `.crate` archives in artifact 16665457953 were inspected and both contain the same v1.19.0 commit with their correct package paths. The package manifest and package-local MIT/Apache text blobs are identical between the two Slint tags, but the published package crosswalk must use the commit actually embedded in the crates. The exporter and regression tests now pin v1.19.0; successful fresh archive/source validation is still pending.

## Review disposition

Both P0.17 target rows remain `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN` pending published archive evidence and human license/notice review. The SPDX expression and the existence of versioned source license texts are evidence inputs, not legal clearance or redistribution approval. All 839 package-review queue rows remain OPEN.

# P0.78: vtable 0.5.1 and vtable-macro 0.5.1 Package-Pair Evidence

**Status:** Completed and merged through PR [#95](https://github.com/armanpreet-singh/meowCord/pull/95) as `056ce0b3db3cc4bfdaa9acd13e1eccfbe5f1487e` on 2026-12-13. Exact-head Dependency License Inventory [49092038204](https://github.com/armanpreet-singh/meowCord/actions/runs/49092038204), LiveKit Windows [49092038231](https://github.com/armanpreet-singh/meowCord/actions/runs/49092038231), and MergeGuard [49092038224](https://github.com/armanpreet-singh/meowCord/actions/runs/49092038224) all passed. Post-merge inventory [49094386494](https://github.com/armanpreet-singh/meowCord/actions/runs/49094386494) passed and artifact [16668018101](https://github.com/armanpreet-singh/meowCord/actions/runs/49094386494/artifacts/16668018101) passed ZIP and SHA-256 verification.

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

| Package | MIT path symlink Git blob SHA-1 | Apache-2.0 path symlink Git blob SHA-1 |
|---|---|---|
| `vtable` | `311c4dbf056ba54aed69fe3c0cd72b83c5509ef3` | `85e6c3285921194baed55143030c30b46f66ba61` |
| `vtable-macro` | `93480b448d2eb89cc71022532c371cefd21514fb` | `9f0f8ffdbe41352a0e120edb0b7431c09e5a75b9` |

The four package-local `LICENSES/*.txt` paths in the tagged Git tree are symlinks to the canonical root `LICENSES/` files. The Cargo-published archives contain regular text-file copies, so the evidence pipeline verifies each symlink pointer's Git blob SHA-1 separately and compares the published bytes against the resolved root target files. The root target Git blob SHA-1 values are MIT `2071b23b0e08594ea6bc99ac71129ef992abf498` and Apache-2.0 `137069b823873b8bcf42979bcf8e9371052d26a2`. The repository-level `LICENSE.md`, root `Cargo.toml`, and canonical root license texts are separate upstream context, not substitutes for the package-local archive members.

## Evidence pipeline

The Windows collector:

1. Verifies each package's exact registry checksum against its unique Slint Cargo.lock row and confirms no LiveKit lockfile occurrence.
2. Locates and SHA-256 verifies each cached .crate archive, safely lists/extracts package contents, and inventories every package file.
3. Reads the normalized/original manifests and `.cargo_vcs_info.json`, validating SPDX expression, repository, immutable commit and package path.
4. Scans the real published archives for package-local license/notice files, including all members under `LICENSES/`.
5. Records build-script and native-link signals separately from SPDX metadata.
6. Crosswalks every published source file against the archive-pinned source commit by size, SHA-256 and Git blob SHA-1. `Cargo.toml.orig` is compared to the upstream package `Cargo.toml`; normalized manifest, `.cargo_vcs_info.json` and package-generated `Cargo.lock` files are retained as generated archive context, not source crosswalk rows. Published package `LICENSES/*.txt` files are compared to resolved root targets and their package symlink-pointer blob IDs are retained separately.
7. Probes package-local MIT/Apache license paths, repository license context and `build.rs`.
8. Produces evidence CSVs and SHA-256 manifests, then verifies every recorded file and manifest.

**Verified Windows evidence and independent archive inspection:** Both exact PR-head Windows workflows and MergeGuard passed. The post-merge artifact 16668018101 was downloaded and its digest and ZIP integrity verified. The archive-derived v1.19.0 source pin, generated Cargo.lock classification, package LICENSES symlink pointer identities, and resolved target content were validated by the final workflow. All 839 package-review rows remain OPEN.

## Review disposition

Both P0.17 target rows remain `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN` pending published archive evidence and human license/notice review. The SPDX expression and the existence of versioned source license texts are evidence inputs, not legal clearance or redistribution approval. All 839 package-review queue rows remain OPEN.

# P0.108 scoped-tls 1.0.1 archive and pinned-source evidence

**Status:** Corrected dedicated Windows archive/source capture passed; exact-head PR and post-merge checks remain pending.
**Project:** meowCord
**PoC:** `slint-tokio`
**Package:** `scoped-tls 1.0.1`
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN
**Original Cargo expression:** `MIT/Apache-2.0`

## Selection basis

Selected as the next uncovered P1 / LEGACY_SEPARATOR_SOURCE_TEXT row after P0.107 `rustc-hash 1.1.0`. The post-merge main Dependency License Inventory for merge commit `3e5548949b088dbcdb7c5054759a9e25b091a5f1` passed 295/295 at [run 51921033060](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060). Its artifact [17901497279](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060/artifacts/17901497279) is 18,687,687 bytes, SHA-256 `a7040e1b04e4a2872b1e5594fdd31852fa1a68f7d61cce3e63129df08d032692`; the download digest matched and ZIP integrity passed. The refreshed queue still contains 839 OPEN rows, including 45 P1 rows. After excluding already completed P0 archive/source tasks, `scoped-tls 1.0.1` is the next uncovered Slint/Tokio P1 / LEGACY_SEPARATOR_SOURCE_TEXT row. Its queue record remains OPEN and lists exactly two package-local license candidates. `scoped-tls-hkt 0.1.5` is the next separate row and is not included in this task.

## Published archive identity

- Crates.io archive: `scoped-tls-1.0.1.crate`, 8,202 bytes.
- Cargo.lock SHA-256: `e1cf6437eb19a8f4a6cc0f7dca544973b0b78843adbfeb3683d1a94a0024a294`.
- Raw package metadata: `MIT/Apache-2.0`; preserve this exact text and `UNRESOLVED_LEGACY_SLASH`.
- Declared repository: `https://github.com/alexcrichton/scoped-tls`.
- Expected release tag `1.0.1` and commit `c0ff7bf6d33e568353ed863d90f893e7e80a0ed1`.
- Expected package-local license candidates: `LICENSE-APACHE` and `LICENSE-MIT`.
- Observed candidate SHA-256: `LICENSE-APACHE` `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`; `LICENSE-MIT` `378f5840b258e2779c39418f3f2d7b2ba96f1c7917dd6be0713f88305dbda397`.
- No build script/native-build signal is expected; the final artifact records the observed archive members and native-build inventory classification.

The archive exporter must locate the unique registry-sourced Cargo.lock row, match the exact cached crate bytes to the lock checksum, validate package name/version/repository/raw license in both manifest forms, require the embedded Cargo VCS commit and root path, reject unsafe archive entries/types, and retain each package member with size and SHA-256.

## Immutable upstream source identity

- Repository: [alexcrichton/scoped-tls](https://github.com/alexcrichton/scoped-tls).
- Release tag: [1.0.1](https://github.com/alexcrichton/scoped-tls/tree/1.0.1).
- Immutable tag commit: `c0ff7bf6d33e568353ed863d90f893e7e80a0ed1`.
- GitHub reports the tag commit as unsigned. The upstream repository commit and release tag are corroborated by the embedded `.cargo_vcs_info.json` and full original-file crosswalk.
- The commit message is `Bump to 1.0.1` and updates the manifest version to 1.0.1.

The immutable Git tree includes the original published files:
- `.gitignore`: Git blob `a9d37c560c6ab8d4afbf47eda643e8c42e857716`, 18 bytes.
- `Cargo.toml.orig` maps to upstream `Cargo.toml`: blob `6ef9917cf2d9da005d2a1f64f34937ac5df09890`, 528 bytes.
- `LICENSE-APACHE`: blob `16fe87b06e802f094b3fbb0894b137bca2b16ef1`, 10,847 bytes.
- `LICENSE-MIT`: blob `39e0ed6602151f235148e6c08413aa7eda5b9038`, 1,057 bytes.
- `README.md`: blob `36e6480e2c69260b3ad687f9a6ab14723ecbcc9a`, 1,035 bytes.
- `src/lib.rs`: blob `d4567c2bcbd7ce1642b576d39340bea3d3e65732`, 7,273 bytes.

The source exporter fetches the immutable commit with Git transport, then crosswalks every original published archive member by byte size, SHA-256 and Git blob SHA-1. `Cargo.toml.orig` is compared against the upstream `Cargo.toml`; generated Cargo package metadata is recorded separately. The published README must also retain the explicit Apache-2.0 or MIT “at your option” wording, and the same upstream README is crosswalked to the pinned commit.

## License wording and review boundary

The package metadata and source manifest preserve `MIT/Apache-2.0`. The pinned README states that the project is licensed under either Apache License 2.0 or MIT at the recipient's option; the source header in `src/lib.rs` also states the alternatives. The package archive carries separate `LICENSE-APACHE` and `LICENSE-MIT` candidates.

This evidence records provenance and observed wording only. Preserve the original Cargo expression, do not infer an SPDX operator from the slash, and keep the P1 human review OPEN pending the separate review of grant, attribution and notice requirements. No license selection, compatibility approval or redistribution clearance is made.

## Validation and evidence artifact

The corrected dedicated Windows workflow [51922519613](https://github.com/armanpreet-singh/meowCord/actions/runs/51922519613) passed all 9 job steps: locked Cargo fetch, PowerShell parser/positive-negative fixture tests, exact archive capture, immutable-source Git fetch, complete file-level crosswalk, README wording assertions and final consistency checks. The artifact [17901274108](https://github.com/armanpreet-singh/meowCord/actions/runs/51922519613/artifacts/17901274108) is 48,035 bytes with SHA-256 `a2b825dcfd3e0964a7364372e09fd89a48a2b0fc05053ef4b9aa41967a7d3335`; it was independently downloaded, the digest matched GitHub and ZIP integrity passed. The corrected identity basis records `PUBLISHED_CARGO_VCS_METADATA_CORROBORATED_BY_V1_0_1_RELEASE_TAG_AND_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK`. Its crosswalk has seven exact original-file matches and two separately classified generated Cargo metadata rows. The workflow YAML/actionlint validation [51922359077](https://github.com/armanpreet-singh/meowCord/actions/runs/51922359077) passed 10/10 on branch head `c22d5e3f2bd0f211f3342eaeac74512ccb276714`; exact-current-head pull-request checks remain to be completed.

No Cargo manifest, Cargo.lock, dependency version, project license decision or runtime source is changed by this task.

# P0.88: ident_case 1.0.1 Archive and Pinned Source Evidence

**Status:** Merged; engineering evidence complete, human license review open. PR [#107](https://github.com/armanpreet-singh/meowCord/pull/107) merged as `1ff814cd6a6703460908b761d9364a2f04310cb5`. The exact crates.io archive is 3,492 bytes and matches Cargo.lock. Cargo VCS metadata is present and corroborates the pinned 1.0.1 version-bump commit; all seven original files match the immutable source tree.

**Branch:** `audit/p0-88-ident-case-1-0-1-archive-source-evidence`

**Base:** P0.87 merge commit `369ad12e0bb058254166593496514c0dbcff6a73`.

## 1. Exact queue and package identity

| Field | Value |
|---|---|
| Project | `livekit-windows` |
| Package | `ident_case` |
| Version | `1.0.1` |
| Cargo.lock SHA-256 | `b9e0384b61958566e926dc50660321d12159025e767c18e043daf26b70104c39` |
| Original Cargo license value | `MIT/Apache-2.0` |
| Review priority/category | `P1 / LEGACY_SEPARATOR_SOURCE_TEXT` |
| Package-local license candidate | `LICENSE` |
| Existing LICENSE candidate SHA-256 | `508a77d2e7b51d98adeed32648ad124b7b30241a8e70b2e72c99f92d8e5874d1` |
| Native build/link signal | `False` |
| Current review state | `OPEN` |

The original Cargo.lock and manifest license strings are preserved verbatim. No SPDX operator is inferred from the slash, and the presence of one MIT text does not establish the package's Apache-2.0 component or resolve the metadata mismatch.

## 2. Immutable upstream source candidate

The published manifest identifies `https://github.com/TedDriggs/ident_case`. The version-bump commit is `bf0d863e3006b40a0d923a81d7b2dd2db1136c2c`, message `Bump version to 1.0.1`, authored 2019-03-18. Its tree is `efece7c2f01b26dcc706e9b1e13b209c2cf3dc9b`. GitHub reports the commit as unsigned; this review does not claim signed provenance. The repository's only listed version tag is v1.0.0, so P0.88 pins the 1.0.1 version-bump commit rather than inventing a v1.0.1 tag.

The pinned commit tree contains seven regular files:

| Upstream path | Bytes | Git blob SHA-1 |
|---|---:|---|
| `.gitignore` | 30 | `4308d822046df995d72605f3497d02ae5ae307d8` |
| `.travis.yml` | 51 | `6c601185f15a1a3023d3c958242220c789e28eb4` |
| `CHANGELOG.md` | 102 | `4b89142ef37b3d5c024df6b4f9e742dea287c9c4` |
| `Cargo.toml` | 382 | `a1f9372f2b78308874c66327583610028116568d` |
| `LICENSE` | 1,036 | `9cf106272ac3b56b0c4c80218e8fc10a664ca5f4` |
| `README.md` | 522 | `395f88a205d732e1e471dfe7bc9601b4d1c46419` |
| `src/lib.rs` | 6,166 | `d54d65443c418b6763c5bd0d05e8d984972176e4` |

The pinned `Cargo.toml` declares package name/version, repository `https://github.com/TedDriggs/ident_case` and the raw `MIT/Apache-2.0` value. The single root `LICENSE` file is MIT text. The README contains project description/features but no licensing clarification.

The exporter validates `Cargo.toml` and `Cargo.toml.orig` identity. It records whether `.cargo_vcs_info.json` is present. When present, the commit and repository-root package path must corroborate the pinned release commit. Whether present or absent, source identity is accepted only when all seven original published members match the immutable tree by byte size, SHA-256 and Git blob SHA-1. The normalized `Cargo.toml` is treated as generated Cargo package metadata; `Cargo.toml.orig` maps to the upstream `Cargo.toml`.

## 3. License evidence and discrepancy

The package manifest and original Cargo metadata both declare `MIT/Apache-2.0`. The pinned repository contains one `LICENSE` file and that file is MIT text. No `LICENSE-APACHE` is present in the pinned tree. The README does not state whether the recipient may choose either license, nor explain the second license component.

This establishes an evidence discrepancy between the legacy package metadata and the available pinned license text. It does not establish that the package is MIT-only for every file, disprove an additional grant outside the captured tree, or authorize rewriting `MIT/Apache-2.0` to SPDX `MIT OR Apache-2.0`. The queue row stays OPEN for human/rights-holder clarification.

## 4. Capture and verification requirements

The P0.88 scripts and Inventory workflow gates:

1. Locate exactly one `ident_case 1.0.1` registry row in the LiveKit Cargo.lock and require checksum `b9e0384b61958566e926dc50660321d12159025e767c18e043daf26b70104c39`.
2. Capture and SHA-256 verify the exact cached crates.io archive.
3. Validate archive roots/paths, reject duplicates and non-regular member types, and reject extracted-tree reparse points.
4. Verify package name, version, repository, and unchanged raw `MIT/Apache-2.0` metadata in both published and original manifests.
5. Inventory all archive members, preserve the single `LICENSE` candidate and record its exact SHA-256.
6. Inspect Cargo VCS metadata when present and require its commit/package path to corroborate the pinned source candidate. If absent, leave VCS commit/path blank.
7. Crosswalk exactly seven original source files to `TedDriggs/ident_case@bf0d863e3006b40a0d923a81d7b2dd2db1136c2c` by byte size, SHA-256 and Git blob SHA-1. Generated Cargo metadata is classified separately.
8. Capture pinned `LICENSE`, `README.md` and manifest context, including explicit absence probes for Apache and alternate license files.
9. Run positive archive fixtures for VCS-present and VCS-absent archives, and negative fixtures for checksum and raw-license metadata drift.

No Cargo manifest, Cargo.lock, runtime source, dependency selection or license declaration is changed by this evidence-only task.

## 5. License interpretation boundary

The original Cargo value `MIT/Apache-2.0` remains `UNRESOLVED_LEGACY_SLASH`. P0.88 does not rewrite it to SPDX `OR` or `AND`, select a license option, close the P1 queue row or approve distribution. The MIT-only `LICENSE` and README absence of license clarification are preserved as evidence of the mismatch. The P1 row remains OPEN pending authoritative clarification and human review.


## 6. Exact-head CI and artifact verification

Exact-head Dependency License Inventory [50287515397](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515397) passed all 294 listed steps, LiveKit Windows MSVC [50287515391](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515391) passed all 31 listed steps, and the dedicated P0.88 archive/source workflow [50287515486](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515486) passed 9/9. MergeGuard [50287515393](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515393) completed and PR [#107](https://github.com/armanpreet-singh/meowCord/pull/107) merged as `1ff814cd6a6703460908b761d9364a2f04310cb5`.

The exact published `ident_case 1.0.1` archive is 3,492 bytes and its SHA-256 matches the LiveKit Cargo.lock value `b9e0384b61958566e926dc50660321d12159025e767c18e043daf26b70104c39`. It contains nine members: seven original source files plus generated `Cargo.toml` and `.cargo_vcs_info.json`. The VCS metadata pins `bf0d863e3006b40a0d923a81d7b2dd2db1136c2c` at repository root. All seven original archive files crosswalk to that upstream source commit by byte size, SHA-256 and Git blob SHA-1. The single MIT `LICENSE` matches the queue candidate SHA-256 `508a77d2e7b51d98adeed32648ad124b7b30241a8e70b2e72c99f92d8e5874d1`.

Dedicated PR artifact [17222831584](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515486/artifacts/17222831584), 23,809 bytes, SHA-256 `6810460a1b37503ac6225e30aee122577c7a9c116672982649d717896c53453f`, was downloaded; its digest matched GitHub and ZIP integrity passed. The artifact includes hidden extracted members, including `.gitignore`, `.travis.yml` and `.cargo_vcs_info.json`.

The exact-head Inventory artifact [17222543429](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515397/artifacts/17222543429), 18,444,582 bytes, SHA-256 `74df089b297af15c3fcfe38005ae5c9674f56adaccebeb7d58bc94bcded5d3e4`, was downloaded and independently digest/ZIP verified. It preserves the 839-row review queue and the `ident_case` row P1/OPEN.

Post-merge main Inventory [50289189360](https://github.com/armanpreet-singh/meowCord/actions/runs/50289189360) passed all 294 listed steps on merge commit `1ff814cd6a6703460908b761d9364a2f04310cb5`. Post-merge artifact [17221844302](https://github.com/armanpreet-singh/meowCord/actions/runs/50289189360/artifacts/17221844302), 18,444,578 bytes, SHA-256 `1f68a1a2ff4f5da66a4a7480d10815782e0436a5bb52743636572f4e4d48f688`, was downloaded; the local digest matched GitHub and ZIP integrity passed. It contains 839 review rows and confirms the `jni 0.21.1` P1/OPEN queue entry with both package-local license candidate hashes.

The raw Cargo value `MIT/Apache-2.0` remains unresolved. The MIT-only `LICENSE` and README absence of licensing clarification remain a source-evidence discrepancy, not authorization to narrow the package to MIT or rewrite Cargo metadata. The P1 row remains OPEN.

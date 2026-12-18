# P0.87: fs2 0.4.3 Archive and Pinned Source Evidence

**Status:** In progress. The exact 13,138-byte crates.io archive matches the LiveKit Cargo.lock SHA-256. It contains 11 members, including both package-local license texts and `Cargo.toml.orig`, but no `.cargo_vcs_info.json`. The immutable `0.4.3` tag commit and complete ten-file source tree are pinned. The focused Inventory test and real archive capture/source-crosswalk steps passed on PR head `576c65ea16ef360b3e16c854c6299cc597d8c3e9` in run [50281950327](https://github.com/armanpreet-singh/meowCord/actions/runs/50281950327). Full Inventory and LiveKit Windows jobs and final artifact inspection remain pending.

**Branch:** `audit/p0-87-fs2-0-4-3-archive-source-evidence`

**Base:** P0.86 merge commit `a3ea480dbfb0504a6e322f1cc838f7a54fb387f6`.

## 1. Exact queue and package identity

| Field | Value |
|---|---|
| Project | `livekit-windows` |
| Package | `fs2` |
| Version | `0.4.3` |
| Cargo.lock SHA-256 | `9564fc758e15025b46aa6643b1b77d047d1a56a1aea6e01002ac0c7026876213` |
| Original Cargo license value | `MIT/Apache-2.0` |
| Review priority/category | `P1 / LEGACY_SEPARATOR_SOURCE_TEXT` |
| Package-local license candidates | `LICENSE-APACHE`, `LICENSE-MIT` |
| LICENSE-APACHE candidate SHA-256 | `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` |
| LICENSE-MIT candidate SHA-256 | `7b63ecd5f1902af1b63729947373683c32745c16a10e8e6292e2e2dcd7e90ae0` |
| Native build/link signal | `False` |
| Current review state | `OPEN` |

The original lockfile value is preserved verbatim. No SPDX operator is inferred from the slash and no license option is selected.

## 2. Immutable upstream source candidate

The published manifest identifies `https://github.com/danburkert/fs2-rs`. The upstream `0.4.3` tag resolves to commit `e1d4843b7c19e3ce1ecbae92255223de31b36d3b` (tree `e7ae2dbf59d3c400a598cff4b0e9025d715b89ca`). The release commit is dated 2018-01-06 and has message `0.4.3`. GitHub reports the commit as unsigned; this review does not describe it as signed provenance.

At that immutable commit, the complete repository tree has ten regular source files at the package root or below it:

| Upstream path | Bytes | Git blob SHA-1 |
|---|---:|---|
| `.appveyor.yml` | 507 | `a54c426af5dffd9306e95159657dc0e54f05176d` |
| `.gitignore` | 18 | `a9d37c560c6ab8d4afbf47eda643e8c42e857716` |
| `.travis.yml` | 257 | `3e8a024f9415fbeef06a179f1873c89f6a30e6aa` |
| `Cargo.toml` | 741 | `2fac260ff011b0f05bc18531d1bb11c6e739e6f0` |
| `LICENSE-APACHE` | 10,847 | `16fe87b06e802f094b3fbb0894b137bca2b16ef1` |
| `LICENSE-MIT` | 1,071 | `e69282e381bc07152cc7598f21f3162e4bbb1f22` |
| `README.md` | 1,881 | `c10459a684636d29c10b14d76fb554ed95f4952f` |
| `src/lib.rs` | 16,403 | `51b22db6acd0e964adf224e6a155b45660f7abf8` |
| `src/unix.rs` | 8,144 | `91867f7e3f3b91c4edd24b3353464158cdc1fd8a` |
| `src/windows.rs` | 10,484 | `0e37c66579c0ca7eb4c8138f65d309285e438b4a` |

The archive contains no `.cargo_vcs_info.json`, so no commit or package path is attributed to Cargo metadata. Instead, the upstream `0.4.3` tag's resolved immutable commit is used as a source candidate only, accepted because all ten original archive files match by byte size, SHA-256 and Git blob SHA-1. The normalized published `Cargo.toml` is treated as generated Cargo package metadata; `Cargo.toml.orig` maps to the upstream `Cargo.toml`.

## 3. License and notice context

The pinned package manifest declares `MIT/Apache-2.0` and the pinned README says that fs2 is primarily distributed under the terms of both the MIT license and Apache License 2.0, pointing to `LICENSE-APACHE` and `LICENSE-MIT`. The two texts are independently present in the immutable upstream tree and are existing package-local queue candidates. This is source-context evidence only. It does not authorize choosing an interpretation for the historical Cargo slash value, nor does it close the package review row.

## 4. Capture and verification requirements

The P0.87 scripts and Inventory workflow gates:

1. Locate exactly one `fs2 0.4.3` crates.io row in the LiveKit Cargo.lock and require checksum `9564fc758e15025b46aa6643b1b77d047d1a56a1aea6e01002ac0c7026876213`.
2. Capture and SHA-256 verify the exact cached crate archive.
3. Validate archive member roots, paths, duplicates, member types and extracted-tree reparse points before recording package contents.
4. Verify package name, version, repository and unmodified `MIT/Apache-2.0` metadata; record the absence of Cargo VCS metadata and establish source identity only through the pinned tag commit plus the complete file crosswalk.
5. Preserve both `LICENSE-APACHE` and `LICENSE-MIT` and inventory every published archive member.
6. Require all ten original source members to match `danburkert/fs2-rs@e1d4843b7c19e3ce1ecbae92255223de31b36d3b` by size, SHA-256 and Git blob SHA-1.
7. Capture pinned license, README and manifest context separately from crate-member evidence.
8. Run positive and negative fixtures for archive capture, checksum drift and license-metadata drift.

No Cargo manifest, Cargo.lock, runtime source, dependency selection or license declaration is changed by this evidence-only task.

## 5. License interpretation boundary

The archive contains eleven regular files: one generated normalized `Cargo.toml`, ten original source files including `Cargo.toml.orig`, and both package-local license texts. Its archive SHA-256 is `9564fc758e15025b46aa6643b1b77d047d1a56a1aea6e01002ac0c7026876213`, matching Cargo.lock. The original Cargo value `MIT/Apache-2.0` remains `UNRESOLVED_LEGACY_SLASH`. P0.87 does not rewrite it to SPDX `OR` or `AND`, select a license option, close the P1 queue row or approve distribution. The two package-local texts and upstream README are preserved as evidence for human review. The review queue remains `OPEN` until an authorized human review determines the applicable grant and obligations.

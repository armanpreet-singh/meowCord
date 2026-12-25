# P0.107 rustc-hash 1.1.0 archive and source evidence

**Status:** Dedicated Windows archive/source capture passed on the feature branch. Exact-head PR checks are pending.
**Project:** meowCord
**PoC:** \`slint-tokio\`
**Package:** \`rustc-hash 1.1.0\`
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN
**Original Cargo expression:** \`Apache-2.0/MIT\`

## Selection basis

The target is the next uncovered P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN row after the completed P0.106 \`quick-error 2.0.1\` evidence task. The post-merge main Dependency License Inventory [51808110082](https://github.com/armanpreet-singh/meowCord/actions/runs/51808110082), artifact [17857254360](https://github.com/armanpreet-singh/meowCord/actions/runs/51808110082/artifacts/17857254360), passed 295/295 steps. Its artifact is 18,687,687 bytes, SHA-256 \`84ddea8e9e5413b02012e9b79e80da52859bb1c7c022e49c0b558192dc210b5f\`; independent digest verification and ZIP integrity validation passed. The queue contains 839 OPEN rows, including 45 P1 rows.

## Published archive identity

- Crates.io archive: \`rustc-hash-1.1.0.crate\`
- Archive size: 9,331 bytes.
- Cargo.lock SHA-256: \`08d43f7aa6b08d49f382cde6a7982047c3426db949b1424bc4b7ec9ae12c6ce2\`.
- Observed archive SHA-256 equals the exact Slint/Tokio Cargo.lock checksum.
- Published manifest identity: package \`rustc-hash\`, version \`1.1.0\`, declared repository URL \`https://github.com/rust-lang-nursery/rustc-hash\`, raw license \`Apache-2.0/MIT\`.
- Published archive members: 9.
- Original published files: 7.
- Generated Cargo package metadata: 2 (\`.cargo_vcs_info.json\` and normalized \`Cargo.toml\`).
- Package-local license candidates: \`LICENSE-APACHE\` and \`LICENSE-MIT\`.
- No \`build.rs\` is present in the published archive.

The archive exporter validates the unique registry-sourced Cargo.lock row, checksum, normalized and original manifests, embedded Cargo VCS metadata, archive member paths, duplicate paths, member types and reparse-point boundary. It independently preserves and hashes the two package-local license files.

Candidate hashes:
- \`LICENSE-APACHE\`: 10,847 bytes, SHA-256 \`a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2\`.
- \`LICENSE-MIT\`: 1,023 bytes, SHA-256 \`23f18e03dc49df91622fe2a76176497404e46ced8a715d9d2b67a7446571cca3\`.

## Source identity and mirror-backed crosswalk

The published archive's \`.cargo_vcs_info.json\` identifies the source commit:

\`\`\`text
6fc9a706a9312ee801c7e77ca06c0782fa9eadef
\`\`\`

The historical manifest repository URL is \`rust-lang-nursery/rustc-hash\`. That commit is not available from the current \`rust-lang/rustc-hash\` GitHub history. A later public 1.1.0 manifest-version correction commit is not substituted for the archive's embedded commit.

The evidence capture uses the Android Gitiles mirror at:

\`\`\`text
https://android.googlesource.com/platform/external/rust/crates/rustc-hash
refs/tags/aml_sdk_311710000
\`\`\`

The Gitiles snapshot's own \`.cargo_vcs_info.json\` repeats the exact commit embedded in the published crate. The source exporter then retrieves every original published file from that same immutable mirror ref and compares byte size, SHA-256 and Git blob SHA-1 with the crate member. Results:
- 7 original published files matched exactly.
- 2 generated Cargo metadata files are classified separately.
- \`Cargo.toml.orig\` is compared with the mirror's \`Cargo.toml.orig\` path directly; the normalized \`Cargo.toml\` is not substituted for the original manifest.
- All 7 original file crosswalk rows are \`True\`; the two generated metadata rows are \`GENERATED_PACKAGE_METADATA\`.

The seven original files are \`.gitignore\`, \`Cargo.toml.orig\`, \`CODE_OF_CONDUCT.md\`, \`LICENSE-APACHE\`, \`LICENSE-MIT\`, \`README.md\` and \`src/lib.rs\`.

This is explicitly recorded as a mirror-backed source snapshot crosswalk corroborated by matching Cargo VCS metadata. It is not represented as a direct Git fetch of the original repository commit from GitHub. The mirror ref, mirror metadata hash, published VCS commit, manifest-declared repository URL and file-level hashes are kept as separate evidence fields.

## License wording and package context

The raw package Cargo expression is \`Apache-2.0/MIT\`. The pinned README does not contain an explicit “either ... at your option” grant statement. The archive contains both separate package-local license texts; their presence alone does not resolve the legal interpretation of the slash.

The mirror-root \`LICENSE\` probe is a 14-byte Git symlink target text, \`LICENSE-APACHE\`; it is recorded as repository context, not treated as an additional license text or as a replacement for the two package-local candidates.

Preserve the raw Cargo expression exactly and keep the P1 row OPEN pending human review. No SPDX operator is inferred from the slash, and no license or redistribution approval is made by this capture.

## Native-build boundary

No \`build.rs\` is present in the published archive, and the refreshed inventory row has no native-build signal. This does not establish absence of native code or native payloads anywhere in the broader transitive dependency graph.

## Evidence workflow and artifact

The dedicated Windows workflow runs locked Cargo fetch, PowerShell parser and positive/negative fixtures, archive capture, Gitiles mirror metadata validation, file-level content crosswalk, final consistency assertions and artifact upload.

- Successful dedicated Windows run: [51811766250](https://github.com/armanpreet-singh/meowCord/actions/runs/51811766250).
- Artifact: [17858821167](https://github.com/armanpreet-singh/meowCord/actions/runs/51811766250/artifacts/17858821167), 54,182 bytes.
- Artifact SHA-256: \`fb1ee52a3aea2d8895c901dc171501b57566f06c1c03cd61beb2cf5304a029c1\`.
- The artifact was independently downloaded; its SHA-256 matched GitHub's digest and ZIP integrity validation passed.
- The source evidence SHA-256 manifest contains 19 entries.
- Positive and negative fixtures cover the raw license string, both candidate files, lockfile checksum drift, license metadata drift, missing license candidates and invalid VCS commit identity.

## Review boundary

Preserve \`Apache-2.0/MIT\` exactly and retain \`UNRESOLVED_LEGACY_SLASH\`. The mirror-backed source crosswalk and the presence of both license files are provenance evidence only. Keep the P1 human review row OPEN until the separate review process records the applicable grant, notice obligations and distribution treatment.

No Cargo manifest, Cargo.lock, dependency declaration, project license decision or runtime source is changed by this task.

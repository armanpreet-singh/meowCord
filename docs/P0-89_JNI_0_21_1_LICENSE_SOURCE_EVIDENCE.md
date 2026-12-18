# P0.89: jni 0.21.1 Archive and Pinned Source Evidence

**Status:** In progress. The exact LiveKit Cargo.lock row/checksum, upstream v0.21.1 tag and immutable release commit are pinned. The pinned repository declares the historical Cargo value **MIT/Apache-2.0**, contains both Apache and MIT license texts, and its README says the project is licensed under either license at the recipient's option. Exact crates.io archive capture, VCS metadata inspection, complete published-member Git-blob crosswalk, exact-head CI and final artifact verification remain pending.

**Branch:** audit/p0-89-jni-0-21-1-archive-source-evidence

**Base:** P0.88 merge commit 1ff814cd6a6703460908b761d9364a2f04310cb5.

## 1. Exact queue and package identity

| Field | Value |
|---|---|
| Project | **livekit-windows** |
| Package | **jni** |
| Version | **0.21.1** |
| Cargo.lock archive SHA-256 | 1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97 |
| Original Cargo license value | **MIT/Apache-2.0** |
| Review priority/category | **P1 / LEGACY_SEPARATOR_SOURCE_TEXT** |
| Existing package-local candidate | **LICENSE-APACHE** |
| LICENSE-APACHE candidate SHA-256 | a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2 |
| Second package-local candidate | **LICENSE-MIT** |
| LICENSE-MIT candidate SHA-256 | fea1d5bf3dd71605ce5d7d2ff695c1837e914c77195e523a86b5391716477960 |
| Native build/link signal | **False** |
| Current review state | **OPEN** |

The package is separate from the already captured LiveKit/Slint jni 0.22.4 P0.31 evidence. This task does not retarget or rewrite that earlier evidence. The older jni 0.21.1 lock entry is checked independently with its own exact checksum and release source.

The original Cargo slash string is preserved verbatim. It is not rewritten as SPDX MIT OR Apache-2.0 or MIT AND Apache-2.0.

## 2. Immutable upstream source

- Repository: jni-rs/jni-rs
- Tag: v0.21.1
- Tag target commit: 09a5911358ffa846b5c85451c050a0e64669e863
- Commit message: Merge pull request #431 from rib/release-0.21.1 / Release 0.21.1
- Commit author date: 2023-03-15
- Root tree: 7c6f930d18fc412776527d013016cdd8973d3548

GitHub reports this commit signature as verified. The release is at the repository root; the source exporter requires any Cargo VCS metadata in the crate archive to corroborate this exact commit and an empty/root path_in_vcs value. The full published-file crosswalk remains a second independent acceptance requirement.

Pinned root context:

| Path | Bytes | Git blob SHA-1 |
|---|---:|---|
| Cargo.toml | 1,073 | 5662d7a01043e1e7a3b9cc907649722ec1b9f14f |
| LICENSE-APACHE | 10,847 | 16fe87b06e802f094b3fbb0894b137bca2b16ef1 |
| LICENSE-MIT | 1,104 | 74323882c4eeb6ce9f75f1f3269d212038f394d2 |
| README.md | 1,127 | 53a85086ead9cd184cf336eaf6946e65aa8ba30d |

The pinned package manifest declares name jni, version 0.21.1, repository https://github.com/jni-rs/jni-rs and the raw license string MIT/Apache-2.0.

## 3. License and README source text

The pinned release tree has both LICENSE-APACHE and LICENSE-MIT. Its README contains this explicit licensing statement in substance: the project is licensed under either the Apache 2.0 license or the MIT license, at the recipient's option, with links to both files.

That is direct source-text evidence and differs from packages whose README describes cumulative terms or provides no license clarification. It is still preserved as source evidence, not used to rewrite the historical Cargo field automatically. The queue row remains OPEN until the project's authorized human review decides whether and how to normalize the package metadata and distribution notices.

## 4. Capture and verification requirements

The P0.89 scripts and dedicated Windows workflow:

1. Locate exactly one jni 0.21.1 registry entry in the LiveKit Cargo.lock and require checksum 1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97.
2. Capture and SHA-256 verify the exact crates.io archive.
3. Validate package-root paths, duplicate entries, member types and extracted-tree reparse points.
4. Verify both published and original manifests preserve package identity, repository and the raw MIT/Apache-2.0 value.
5. Preserve and hash exactly the two package-local license candidates, LICENSE-APACHE and LICENSE-MIT.
6. Require Cargo VCS metadata to be present and its commit/root package path to corroborate the pinned v0.21.1 release tag.
7. Crosswalk every non-generated published archive member to the immutable upstream Git tree by byte size, SHA-256 and Git blob SHA-1. The normalized Cargo.toml and Cargo VCS metadata are classified separately; Cargo.toml.orig maps to the pinned root manifest.
8. Capture pinned manifest, README and both license texts, with explicit absence probes for alternate license/notice filenames.
9. Run positive and negative archive fixtures for checksum drift, raw-license drift, missing candidate license text and VCS-metadata presence/absence handling.

No Cargo manifest, Cargo.lock, dependency selection or runtime source is changed by this evidence-only task.

## 5. License interpretation boundary

The exact legacy Cargo value MIT/Apache-2.0 remains UNRESOLVED_LEGACY_SLASH. The pinned README explicitly describes an either-at-option grant and both upstream texts are present; this is retained as evidence for human review. P0.89 does not automatically normalize Cargo metadata to SPDX OR, close the P1 review row or approve distribution. The row remains OPEN pending human review and notice-scope assessment.

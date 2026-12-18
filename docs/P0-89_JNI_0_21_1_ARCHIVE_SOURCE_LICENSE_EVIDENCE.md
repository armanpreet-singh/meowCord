# P0.89: jni 0.21.1 Archive, Source and License Evidence

**Status:** In progress. The LiveKit Cargo.lock row/checksum, package manifest, upstream repository, signed v0.21.1 release commit and both license texts are pinned. The upstream README explicitly says the package is licensed under either the Apache 2.0 or MIT license at the recipient's option. Exact crates.io archive capture, Cargo VCS corroboration, complete archive-member/source crosswalk, exact-head CI and final artifact verification remain pending.

**Branch:** `audit/p0-89-jni-0-21-1-archive-source-license-evidence`

**Base:** P0.88 merge commit `1ff814cd6a6703460908b761d9364a2f04310cb5`.

## 1. Exact queue and package identity

| Field | Value |
|---|---|
| Project | `livekit-windows` |
| Package | `jni` |
| Version | `0.21.1` |
| Cargo.lock SHA-256 | `1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97` |
| Original Cargo license value | `MIT/Apache-2.0` |
| Review priority/category | `P1 / LEGACY_SEPARATOR_SOURCE_TEXT` |
| Package-local license candidates | `LICENSE-APACHE`, `LICENSE-MIT` |
| LICENSE-APACHE candidate SHA-256 | `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` |
| LICENSE-MIT candidate SHA-256 | `fea1d5bf3dd71605ce5d7d2ff695c1837e914c77195e523a86b5391716477960` |
| Native build/link signal | `False` |
| Current review state | `OPEN` |

The raw Cargo expression remains verbatim. The README's explicit at-your-option wording is useful source context, but no SPDX rewrite or distribution decision is made by this evidence capture.

## 2. Immutable upstream source candidate

The published manifest identifies `https://github.com/jni-rs/jni-rs`. The upstream `v0.21.1` release tag resolves to signed/verified commit `09a5911358ffa846b5c85451c050a0e64669e863`, tree `7c6f930d18fc412776527d013016cdd8973d3548`. GitHub reports signature verification as valid. The release commit message is `Release 0.21.1`, in the release merge history dated 2023-03-15.

At the pinned commit:

- `Cargo.toml` declares name `jni`, version `0.21.1`, repository `https://github.com/jni-rs/jni-rs`, and raw license value `MIT/Apache-2.0`. Its Git blob SHA-1 is `5662d7a01043e1e7a3b9cc907649722ec1b9f14f`.
- `README.md` has Git blob SHA-1 `53a85086ead9cd184cf336eaf6946e65aa8ba30d` and contains the upstream license section described below.
- `LICENSE-APACHE` has Git blob SHA-1 `16fe87b06e802f094b3fbb0894b137bca2b16ef1`.
- `LICENSE-MIT` has Git blob SHA-1 `74323882c4eeb6ce9f75f1f3269d212038f394d2`.

The source exporter requires archive Cargo VCS metadata to be present, pins its commit to `09a5911358ffa846b5c85451c050a0e64669e863` and its package path to the repository root, and then crosswalks every non-generated archive member by byte size, SHA-256 and Git blob SHA-1. Normalized `Cargo.toml`, Cargo.lock and `.cargo_vcs_info.json` are classified as generated package metadata; `Cargo.toml.orig` maps to the upstream `Cargo.toml`.

## 3. License and README evidence

The package manifest declares the raw value `MIT/Apache-2.0`. Both corresponding package-local license texts exist at the pinned release commit. The pinned README says the package is “licensed under either of” the two licenses and concludes “at your option,” with direct references to `LICENSE-APACHE` and `LICENSE-MIT`.

The README wording is retained as source evidence; this task does not transform Cargo metadata to SPDX `MIT OR Apache-2.0`, select a license for the repository, close the queue row or approve redistribution. Both license texts are captured and hashed independently.

## 4. Capture and verification requirements

The P0.89 scripts and dedicated Windows workflow:

1. Locate exactly one `jni 0.21.1` registry row in the LiveKit Cargo.lock and require checksum `1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97`.
2. Capture and SHA-256 verify the exact cached crates.io archive.
3. Validate archive roots/paths, reject duplicate members and non-regular file entries, and reject extracted-tree reparse points.
4. Verify package name, version, repository and unchanged raw `MIT/Apache-2.0` metadata in published and original manifests.
5. Preserve both package-local license texts and record their archive-member paths, sizes and SHA-256 values.
6. Require `.cargo_vcs_info.json` to pin the signed v0.21.1 commit at the repository root.
7. Crosswalk every original published archive member to `jni-rs/jni-rs@09a5911358ffa846b5c85451c050a0e64669e863` by byte size, SHA-256 and Git blob SHA-1; generated Cargo metadata is classified separately.
8. Capture pinned README, manifest and both license texts as immutable source context.
9. Run positive archive fixtures for VCS-present and VCS-absent cases, plus negative fixtures for checksum and raw-license metadata drift.

No Cargo manifest, Cargo.lock, runtime source, dependency selection or license declaration is changed by this evidence-only task.

## 5. License interpretation boundary

The original Cargo value `MIT/Apache-2.0` remains `UNRESOLVED_LEGACY_SLASH`. The README's explicit at-your-option statement is preserved as upstream source evidence but is not used to rewrite Cargo metadata, close the P1 queue row or approve distribution. The queue row remains OPEN pending human review.

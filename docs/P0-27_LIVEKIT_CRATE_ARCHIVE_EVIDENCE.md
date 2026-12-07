# P0.27 LiveKit Registry Crate Archive Evidence

**Status:** Complete for automated archive evidence capture. Exact-head dependency-inventory Windows CI passed on commit `e27e670782d51c4c5fcbe13e9de524f475394be1`; the PR-triggered dependency run also passed, and the uploaded production artifact was independently inspected. All twelve package review dispositions remain OPEN.

**Scope:** The 12 `livekit-windows` crates identified by the P0.17 standard-SPDX review as `Apache-2.0` packages with no package-level license/notice file captured by the P0.14 inventory.

## 1. Objective

Capture the actual published crates.io `.crate` archives for the exact package/version records in `poc/livekit-windows/Cargo.lock`. Reconcile each archive SHA-256 with the lockfile checksum, inspect the normalized package manifest shipped in the archive, and copy package-contained license/notice candidates with independent size and SHA-256 records.

This is package-artifact evidence collection only. It does not decide whether the package's license grant is sufficient, whether notices are complete, whether upstream workspace files omitted from the crate archive apply, or whether separately downloaded/native WebRTC payloads may be redistributed.

## 2. Exact package scope

All records below are from the crates.io registry source in the LiveKit Windows lockfile. The expected normalized manifest expression is `Apache-2.0`. The checksum is the exact `checksum` value in `Cargo.lock`; it is not a legal approval.

| Package | Locked version | Cargo.lock SHA-256 |
|---|---:|---|
| `device-info` | `0.1.1` | `a2ca8e71544c1b67dcdbc2699ab258828aff985e5bc8d5f6b486d90d7df2f848` |
| `libwebrtc` | `0.4.2` | `2b6e26fa08edbea52912e9cdf49703a0f6a1ca220bd2e355212d8d76103fe2c8` |
| `livekit` | `0.12.2` | `39b78b010256d6d19ca4645ee71ba694086c92d667d3a3f1776b7e0defd918b9` |
| `livekit-common` | `0.2.1` | `78ddef6aeab123c464261ecf1f17187bec1dba58ae5edbdfd7a07396ee62be57` |
| `livekit-data-stream` | `0.3.1` | `6e0bedb621484548eae2aac98b5d78d1f277bf208bfc25fff8b2dd5548cd5eb6` |
| `livekit-datatrack` | `0.3.1` | `d8ffe052b5d19bd4fafae2d1865249356d80f15520a60542b43a6c759cde2cb2` |
| `livekit-net` | `0.2.0` | `f0fb7676f2ea3384495fa6d1c56b77305874da9aaacca27e46be78c9410ac35a` |
| `livekit-protocol` | `0.10.0` | `5ddcae133e0a7aa5b5ada8a08ad6be1964f343148513e132c0628fea63eebe2d` |
| `livekit-region` | `0.1.2` | `ffaa2c33e776a13b8cfb17ae9c1825799c4d2f59bb431b68bbc3303c488000fd` |
| `livekit-rpc` | `0.4.1` | `476f081ca21b27221d704a3fe28ba3d9c4e7efd5e02728313ca61e713081a96a` |
| `livekit-signaling` | `0.4.0` | `1b3823333fad76ef025d28da036056b17115757e5408f7cf77fe8441545707b5` |
| `webrtc-sys-build` | `0.3.21` | `8d67326bcdd69af2a902c37d2f19101eaf4298fc81b699b89a2017a9a0c46267` |

## 3. Collection method

1. Run `cargo fetch --locked --manifest-path poc/livekit-windows/Cargo.toml` on the Windows CI runner to populate Cargo's normal registry cache.
2. Parse the LiveKit lockfile and require exactly one crates.io registry record for each expected package/version pair.
3. Locate the corresponding `.crate` file in the Cargo registry cache. Accept it only when its SHA-256 equals the lockfile checksum.
4. Inspect the TAR entry names and types before extraction. Reject absolute paths, parent traversal, entries outside the exact `<name>-<version>` package root, links and special entry types.
5. Extract to a temporary directory and inspect the normalized `Cargo.toml` shipped in the archive. Require exact package name/version and `Apache-2.0`.
6. Copy the normalized manifest, optional `Cargo.toml.orig`, and package-contained candidate files named `LICENSE`, `LICENCE`, `COPYING`, `COPYRIGHT`, `NOTICE`, `PATENTS` or `UNLICENSE` (including suffixed variants).
7. Export per-package archive identity/checksum/candidate counts, per-file source-relative path/size/SHA-256, and a compact SHA-256/size manifest for the captured output.

The exporter never downloads a guessed URL or falls back to a floating upstream branch. A missing archive or lockfile mismatch fails the workflow instead of creating unverified evidence.

## 4. Output files

- `livekit-standard-spdx-crate-archives.csv`: one row per exact package/version, the lockfile checksum, observed archive hash/size, normalized manifest identity/license, candidate-file count and review disposition.
- `livekit-standard-spdx-crate-evidence-files.csv`: captured original `.crate` archives, normalized/original manifest files and license/notice file identities, paths, sizes and SHA-256 values.
- `livekit-standard-spdx-crate-archive-summary.md`: bounded results and evidence limitations.
- `livekit-crate-evidence-sha256.csv`: SHA-256/size manifest for all output files except the manifest itself.
- `crate-archives/`: the original `.crate` bytes, retained after matching their SHA-256 values to Cargo.lock.
- `livekit-crate-source-evidence/`: copied normalized/original manifests and any license/notice candidates, grouped by package.

## 5. Review disposition

Every package remains `OPEN`. A package with no license/notice candidate in the published archive is explicitly recorded as `OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE`. A package with candidate files remains `OPEN_REQUIRES_SCOPE_REVIEW`.

The upstream LiveKit Rust SDK workspace root license and workspace member metadata from P0.17 are provenance leads. They are not silently copied into a crate's evidence set when the published crate archive does not contain them. If a package archive omits a workspace-root license, that omission is a finding, not permission to close the queue row.

The `libwebrtc` and `webrtc-sys-build` packages also do not resolve the separate review of the prebuilt WebRTC archive, bundled native components, or the upstream WebRTC license/notice set.

## 6. Acceptance criteria

- All 12 expected package/version records appear exactly once.
- Every `.crate` archive SHA-256 matches the exact Cargo.lock checksum.
- Every published normalized `Cargo.toml` matches package name, version and expected Apache-2.0 expression.
- Unsafe archive paths, links/special entries and an intentionally incorrect lockfile checksum are rejected.
- Every copied manifest/license/notice file has a matching size and SHA-256 record.
- The compact manifest independently verifies every captured output file.
- No P0.17 queue row is closed by this automated task.

## 7. Verified results

**Exact-head commit:** `e27e670782d51c4c5fcbe13e9de524f475394be1`

**Windows dependency-inventory runs:**
- Push validation [47788387883](https://github.com/armanpreet-singh/meowCord/actions/runs/47788387883): completed successfully.
- PR validation [47788400516](https://github.com/armanpreet-singh/meowCord/actions/runs/47788400516): completed successfully.
- The full job passed syntax validation, `cargo fetch --locked`, both existing project inventories, production crate archive capture, the synthetic positive/negative fixture, independent production evidence verification, SPDX expression validation, source-license evidence verification, native footprint validation, package review queue generation/test, and artifact upload.

**Production artifact:** [16044788721](https://github.com/armanpreet-singh/meowCord/actions/runs/47788387883/artifacts/16044788721)  
**Artifact digest:** `sha256:3d475134a4f3e6009ec32e50b685461f83d6fa66d155fad0075850596f393345`  
**Artifact size:** 5,328,449 bytes

Independent inspection verified:
- 12 of 12 exact registry archive SHA-256 values match the LiveKit Cargo.lock checksums.
- 12 of 12 normalized published Cargo.toml files match package name, version and `Apache-2.0`.
- 12 original `.crate` archives are retained in the artifact.
- 38 evidence records are present: 12 original archives, 12 normalized manifests, 12 original manifests, and 2 license/notice candidates.
- All 41 compact-manifest file size/SHA-256 entries match; zero missing files and zero integrity mismatches.

**Package-contained license/notice findings:**
- Eleven packages have no license/notice candidate file in the published archive. Each is recorded as `OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE`.
- `livekit-protocol 0.10.0` contains `protocol/LICENSE` (11,358 bytes; SHA-256 `cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30`) and `protocol/NOTICE` (553 bytes; SHA-256 `6d0f7c5e0deb284362296c5da110dd353831da2e67ca77cb5abc051b951b0fac`). It remains `OPEN_REQUIRES_SCOPE_REVIEW`.

All twelve packages remain OPEN. The published archive's absence of a license/notice file is a missing-evidence finding, not proof that no upstream workspace license applies. No P0.17 review row is closed, no Cargo metadata is changed, and no licensing compatibility or redistribution conclusion is made. The separate prebuilt WebRTC archive/native-component notice review remains open.

## 8. Remaining work

1. Review the exact package license/notice scope for the 12 captured LiveKit crates against version-matched upstream workspace source and distribution contents.
2. Keep all 12 queue rows OPEN until the package-level license grant, notice applicability and native dependency scope have been explicitly reviewed.
3. Continue P0.17 evidence capture/review for the remaining Slint/Tokio package rows.
4. Complete the separate WebRTC archive and native-component notice audit.

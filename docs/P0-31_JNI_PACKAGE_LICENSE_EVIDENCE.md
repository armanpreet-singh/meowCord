# P0.31 JNI Package License Evidence

## 1. Scope

P0.31 captures the exact published crates.io archives and pinned upstream manifest/license provenance for the JNI family selected by the P0.17 standard-SPDX queue:

| Project | Package | Version | SPDX expression | Lockfile status |
|---|---|---:|---|---|
| slint-tokio | jni | 0.22.4 | MIT OR Apache-2.0 | Target |
| slint-tokio | jni-macros | 0.22.4 | MIT OR Apache-2.0 | Target |
| livekit-windows | jni-sys-macros | 0.4.1 | MIT OR Apache-2.0 | Target |
| slint-tokio | jni-sys-macros | 0.4.1 | MIT OR Apache-2.0 | Target |

There are **four P0.17 queue records and three unique archive package/version identities**. The `jni-sys-macros 0.4.1` entry occurs in both Cargo.lock files. The exporter requires both lockfile records to exist and have the same SHA-256 checksum before it accepts the one shared published archive.

The older `jni 0.21.1` dependency in the LiveKit lockfile is outside this P0.17 missing-evidence subset and is not added as a target in this task. The parent `jni-sys 0.4.1` crate is also not a target archive row; its pinned source manifest is captured only to establish the `jni-sys-macros` member relationship and license declaration.

## 2. Exact registry package identities

The lockfile checksums expected by the exporter are:

| Package | Version | Cargo.lock SHA-256 |
|---|---:|---|
| jni | 0.22.4 | `5efd9a482cf3a427f00d6b35f14332adc7902ce91efb778580e180ff90fa3498` |
| jni-macros | 0.22.4 | `a00109accc170f0bdb141fed3e393c565b6f5e072365c3bd58f5b062591560a3` |
| jni-sys-macros | 0.4.1 | `38c0b942f458fe50cdac086d2f946512305e5631e720728f2a61aabcd47a6264` |

For every unique package/version, the archive exporter retains the original `.crate` bytes, validates the archive root and entry types, rejects unsafe paths and non-regular members, verifies the archive SHA-256 against the lockfiles, and checks the normalized `Cargo.toml` name, version and `MIT OR Apache-2.0` expression. It records package-contained license/notice candidate paths, byte sizes and SHA-256 values without presuming that an absent candidate satisfies upstream workspace or distribution obligations.

## 3. Pinned upstream source provenance

The source capture uses immutable tag commit IDs rather than mutable branch URLs.

### jni-rs

- Repository: `jni-rs/jni-rs`
- Tag: `v0.22.4`
- Commit: `5ae9458a4ec44c5318f37ddc7569c1d4ae8a69e7`
- Captured files: root `Cargo.toml`, `crates/jni/Cargo.toml`, `crates/jni-macros/Cargo.toml`, `LICENSE-APACHE`, and `LICENSE-MIT`.
- The workspace declares `MIT OR Apache-2.0`; `jni 0.22.4` inherits that value, and `jni-macros 0.22.4` declares the same expression directly.

### jni-sys

- Repository: `jni-rs/jni-sys`
- Tag: `v0.4.1`
- Commit: `65ea279041232aec345dbd9483b3956c788862aa`
- Captured files: root `Cargo.toml`, `jni-sys-macros/Cargo.toml`, `LICENSE-APACHE`, and `LICENSE-MIT`.
- The root package and `jni-sys-macros 0.4.1` both declare `MIT OR Apache-2.0`; the root manifest identifies the macro crate as a workspace member and path dependency.

All nine files are checked by exact Git blob SHA-1 and byte size, then recorded with SHA-256. The two alternative license texts from each repository are retained as separate upstream provenance. This does not prove that every published package archive contains each license text.

## 4. Tooling and workflow

- `scripts/windows/Export-JniCrateArchiveEvidence.ps1` captures the three exact registry archives and reconciles the repeated lockfile row.
- `scripts/windows/Test-JniCrateArchiveEvidence.ps1` builds synthetic crate archives, verifies the positive capture path, and rejects conflicting checksums for the shared package/version.
- `scripts/windows/Export-JniWorkspaceSourceEvidence.ps1` retrieves the nine immutable upstream files and validates their Git blob identities, sizes and package declarations.
- `scripts/windows/Test-JniWorkspaceSourceEvidence.ps1` tests Git blob header/hash handling and detects a mutated source fixture.
- The Windows dependency-license workflow runs both exporters and fixtures, validates all evidence records and compact manifests, then includes the outputs in the standard dependency-license artifact.

Archive outputs:

- `jni-crate-archives.csv`
- `jni-crate-lockfile-records.csv`
- `jni-crate-evidence-files.csv`
- `jni-crate-archive-summary.md`
- `jni-crate-evidence-sha256.csv`
- `crate-archives/` and `package-evidence/`

Upstream source outputs:

- `jni-workspace-source-evidence.csv`
- `jni-workspace-source-sha256.csv`
- `jni-workspace-source-summary.md`
- `jni-source-evidence/`

## 5. Validation and independent artifact inspection

Exact PR-head dependency inventory run [47802174710](https://github.com/armanpreet-singh/meowCord/actions/runs/47802174710) passed all 34 reported workflow steps, including the JNI archive exporter, archive fixture, archive verifier, pinned source exporter, source fixture, source verifier and final inventory checks. Exact-head LiveKit Windows run [47802174416](https://github.com/armanpreet-singh/meowCord/actions/runs/47802174416) also passed. Both runs used final PR head `d08fe2ea1a1b5fe256e21b060ae13d87d3c7284c`.

The final-head production artifact is [16050968020](https://github.com/armanpreet-singh/meowCord/actions/runs/47802174710/artifacts/16050968020), size 5,712,388 bytes, digest `sha256:e93bff108f903f9b353ec8ccdb9c81611936da7634e8453bffb95bec00aff368`. Its ZIP digest was independently recomputed, then all evidence files were checked directly from the ZIP:

- All three original `.crate` SHA-256 values match both their expected Cargo.lock checksum and the generated archive row. All three normalized manifests match exact package name, version and `MIT OR Apache-2.0` expression. All archive entries are regular files or directories, with no link/special members.
- All four project/package lock records are present. The two `jni-sys-macros 0.4.1` rows have the same checksum.
- All nine archive-evidence file records and all 13 compact archive manifest entries match their recorded sizes and SHA-256 values. None of the three published archives contains a package-level license/notice candidate.
- All nine pinned upstream files match their expected Git blob SHA-1, byte sizes and SHA-256 values. All 10 compact source manifest entries match.
- The archive fixture passed its positive capture and checksum-conflict negative cases. The source fixture passed its positive Git blob and mutated-source negative cases.

The post-merge main dependency inventory run [47803641599](https://github.com/armanpreet-singh/meowCord/actions/runs/47803641599) also passed all 34 steps on merge commit `ba8125be7a50243e4a9120b0f3e69a89306d1535`; its artifact [16051124395](https://github.com/armanpreet-singh/meowCord/actions/runs/47803641599/artifacts/16051124395) was uploaded successfully. PR [#47](https://github.com/armanpreet-singh/meowCord/pull/47) was automatically merged by MergeGuard as `ba8125be7a50243e4a9120b0f3e69a89306d1535` on 2026-12-07.

All four JNI P0.17 review records remain OPEN.

## 6. Evidence boundaries and disposition

This task is automated package/archive and pinned-source evidence capture. It is not legal advice, a license compatibility analysis, a selection of MIT versus Apache-2.0, approval to distribute, or proof of complete copyright/notice obligations. It does not review Java/JDK or Android SDK materials, platform-provided JNI headers, generated native outputs, or transitive native components beyond the source/manifest records described above.

All **four P0.17 JNI queue records remain OPEN** until the applicable archive contents, upstream notice scope, choice-of-license and compatibility requirements have been reviewed. No Cargo manifest or lockfile is modified, and no redistribution approval is inferred.

## 7. Acceptance criteria

- Three unique exact registry archives match the pinned lockfile checksums.
- The four package/project lockfile rows are recorded; both `jni-sys-macros` entries have an identical checksum.
- Every normalized archive manifest matches the expected package name, version and SPDX expression.
- Original archives, normalized/original manifests and any package-contained notice candidates are retained with SHA-256 and size records.
- Nine upstream files match exact immutable Git blob SHA-1 values and expected byte sizes.
- Pinned package manifests agree with the expected identities and SPDX expressions.
- Positive and negative synthetic fixtures cover archive/checksum and Git blob mutation behavior.
- All four P0.17 queue records remain OPEN.

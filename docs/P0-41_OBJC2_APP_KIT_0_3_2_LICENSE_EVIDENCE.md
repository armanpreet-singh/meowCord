# P0.41 objc2-app-kit 0.3.2 Crate Archive and Workspace License Evidence

## 1. Scope

P0.41 captures the single standard-SPDX P0.17 record for `objc2-app-kit 0.3.2` in the `slint-tokio` PoC.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-app-kit | 0.3.2 | `d49e936b501e5c5bf01fda3a9452ff86dc3ea98ad5f283e1455153142d97518c` | Zlib OR Apache-2.0 OR MIT | No |

The native-build signal is an inventory classification, not a legal conclusion. No Cargo manifest, lockfile, dependency, feature or build configuration is changed.

## 2. Exact published archive

`scripts/windows/Export-Objc2AppKit032CrateArchiveEvidence.ps1` requires exactly one registry-sourced Slint Cargo.lock row for `objc2-app-kit 0.3.2`. It verifies the captured archive against the exact Cargo.lock SHA-256, normalized package name/version, full SPDX expression, repository and embedded Cargo VCS provenance.

The normalized published manifest is expected to expose the resolved license expression and repository. The exporter records the normalized `license-file` field when present but does not assume that the workspace license-file default is inherited. Any license/notice candidates actually present in the published archive are retained with byte size and SHA-256; absence is also recorded as an evidence result. Tar member paths and entry types are checked before extraction, and extracted reparse points are rejected.

Expected outputs:
- `objc2-app-kit-0.3.2-crate-archives.csv`
- `objc2-app-kit-0.3.2-project-lock-crosswalk.csv`
- `objc2-app-kit-0.3.2-crate-evidence-files.csv`
- `objc2-app-kit-0.3.2-crate-evidence-sha256.csv`
- `objc2-app-kit-0.3.2-crate-archive-summary.md`
- `crate-archives/` and `package-evidence/`

## 3. Archive-derived source and inherited license scope

The annotated release tag `frameworks-0.3.2` points to immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`. The package source path is `framework-crates/objc2-app-kit`. The exporter requires the archive's embedded `.cargo_vcs_info.json` to match this exact commit and path before fetching source.

At the pinned commit, the package manifest uses `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. The package is included by the root workspace's `framework-crates/*` member glob. The workspace `[workspace.package]` defaults are version `0.3.2`, repository `https://github.com/madsmtm/objc2`, license `Zlib OR Apache-2.0 OR MIT`, and license-file `LICENSE.md`. The package explicitly inherits version, repository and SPDX expression. It does **not** declare `license-file.workspace = true`, so the workspace license-file default must not be described as inherited by this package. Whether the root license text is present in the published crate is determined by inspecting the archive, separately from the pinned source capture.

The pinned root `LICENSE.md` says that framework crates outside the named MIT-only subset are offered under Zlib, Apache-2.0 or MIT at the recipient's option. It also states that the crates are derived from Apple SDKs shipped with Xcode and that upstream is unsure whether distribution of derived works is allowed under the Xcode license. This warning remains an open rights-review issue. No license option is selected and no redistribution approval is implied.

The source exporter captures the package manifest, root workspace manifest and root LICENSE.md at the immutable commit. Each file is validated against GitHub's Git blob SHA-1 and recorded with byte size and SHA-256.

## 4. Tests and workflow validation

The archive fixture creates a synthetic `objc2-app-kit 0.3.2` archive with the full trio SPDX expression, archive-derived VCS metadata and a package-contained LICENSE.md candidate. The fixture does not require the normalized package manifest to inherit the workspace license-file default. It verifies the Slint lock checksum, one-row crosswalk, package metadata and archive manifest, and rejects a mismatched lockfile checksum.

The source fixture verifies stable and mutation-sensitive Git blob identities, package version/repository/license inheritance, exact workspace defaults, the unabridged three-license expression, the independent workspace LICENSE.md default, the non-inherited license-file status and the Apple SDK/Xcode caveat and rejection of altered metadata or unsafe source paths.

The dependency-inventory workflow syntax-checks all four scripts, runs positive/negative fixtures, captures the exact registry archive and immutable source files, verifies archive checksum/crosswalk/provenance, and independently checks compact file manifests before artifact upload.

**Validation status:** merged and validated.

- PR [#57](https://github.com/armanpreet-singh/meowCord/pull/57) merged to main as commit f9873ea45dd1d5b98c5c72e71548f5801d696d45.
- Exact-head dependency inventory [48072884763](https://github.com/armanpreet-singh/meowCord/actions/runs/48072884763) passed 94/94 steps.
- Exact-head LiveKit Windows validation [48072884838](https://github.com/armanpreet-singh/meowCord/actions/runs/48072884838) passed 31/31 steps.
- Post-merge dependency inventory [48075695154](https://github.com/armanpreet-singh/meowCord/actions/runs/48075695154) passed 94/94 steps.
- Post-merge artifact [16174162541](https://github.com/armanpreet-singh/meowCord/actions/runs/48075695154/artifacts/16174162541), digest sha256:53d0b3168d9878402419d42b0ce93944da543cab10ffafbeffed8a74806570d1, size 8,208,437 bytes, was downloaded and independently verified against GitHub's digest. Its ZIP has 1,665 entries. All 8 archive manifest entries and all 4 source manifest entries matched recorded byte sizes and SHA-256; all 3 pinned source files matched their Git blob SHA-1 values.
- The published crate is 531,744 bytes, matches the Cargo.lock checksum, contains 309 archive members and has zero license/notice candidates. The one-row Slint crosswalk matches. All 839 queue records remain OPEN; the P0.17 objc2-app-kit 0.3.2 row stays P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidates. Dependency inventory run [48071713569](https://github.com/armanpreet-singh/meowCord/actions/runs/48071713569) completed successfully, 94/94 steps. Artifact [16173546103](https://github.com/armanpreet-singh/meowCord/actions/runs/48071713569/artifacts/16173546103), digest `sha256:48f3a2f47a92bc6cc81e2fde58693d620407d7a9070634a68108ea4f59da351e`, size 8,208,437 bytes, was downloaded and independently verified against GitHub's digest. Its ZIP contains 1,665 entries. All 8 archive manifest entries and all 4 source manifest entries match their recorded byte sizes and SHA-256 hashes; all 3 pinned source files match their Git blob SHA-1 values. The crate archive is 531,744 bytes, matches the Cargo.lock checksum exactly, contains 309 members and has zero license/notice candidates. The one-row Slint crosswalk and all 839 OPEN package-review queue records were independently reconciled. The target package row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidate evidence.

## 5. Evidence boundaries and disposition

P0.41 captures package archive and archive-derived upstream source evidence. It does not select a license option, resolve Apple SDK-derived rights, determine native payload notice completeness or approve redistribution.

The single P0.17 slint-tokio / objc2-app-kit 0.3.2 record remains **OPEN**.

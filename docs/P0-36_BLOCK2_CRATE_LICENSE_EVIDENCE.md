# P0.36 block2 Crate Archive and MIT License-Scope Evidence

## 1. Scope

P0.36 captures the three standard-SPDX P0.17 project/package records for the block2 crate across the two Windows PoCs. It contains two unique published archives and three lockfile rows because block2 0.6.2 is shared by both projects.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native signal |
|---|---|---:|---|---|---|
| slint-tokio | block2 | 0.5.1 | 2c132eebf10f5cad5289222520a4a058514204aed6d791f1cf4fe8088b82d15f | MIT | No |
| livekit-windows | block2 | 0.6.2 | cdeb9d870516001442e364c5220d3574d2da8dc765554b4a617230d33fa58ef5 | MIT | No |
| slint-tokio | block2 | 0.6.2 | cdeb9d870516001442e364c5220d3574d2da8dc765554b4a617230d33fa58ef5 | MIT | No |

The repeated 0.6.2 package/version is one published crate archive with two exact project lockfile rows. The package's normalized SPDX expression is MIT. No Cargo manifest, Cargo.lock, dependency, feature or build configuration is modified.

The three block2 rows are a small, self-contained subset of the larger Objective-C/dispatch family described in P0.17. P0.36 does not claim to complete the other objc2, dispatch or Apple SDK-derived package records.

## 2. Exact published crate archive evidence

scripts/windows/Export-Block2CrateArchiveEvidence.ps1 reads both Cargo.lock files. It requires the exact block2 0.5.1 and block2 0.6.2 rows, verifies the duplicate 0.6.2 checksum agrees between the two lockfiles, and accepts the original registry archive only when its SHA-256 equals the committed Cargo.lock checksum.

For both archives the exporter:
- Checks the exact Cargo package name, version, normalized MIT expression and repository identity madsmtm/objc2.
- Validates TAR member paths and entry types, rejects unsafe paths and special/link entries, and checks extracted content for reparse points.
- Retains original .crate bytes, normalized/original manifests when present, embedded Cargo VCS provenance and package-contained license/notice candidates.
- Records the archive-derived immutable commit and safe path_in_vcs.
- Produces two unique archive rows and an explicit three-row project/lockfile crosswalk.
- Writes byte-size and SHA-256 records for each retained evidence file and a compact manifest.

Archive outputs:
- block2-crate-archives.csv
- block2-project-lock-crosswalk.csv
- block2-crate-evidence-files.csv
- block2-crate-archive-summary.md
- block2-crate-evidence-sha256.csv
- crate-archives/ and package-evidence/

## 3. Archive-derived upstream license-scope evidence

scripts/windows/Export-Block2UpstreamSourceEvidence.ps1 reads each archive's retained .cargo_vcs_info.json, then obtains the package Cargo.toml, root Cargo.toml and version-specific license file from the immutable madsmtm/objc2 commit embedded in that archive. It does not guess a tag or use a floating branch to substitute for the package's published source revision.

For each downloaded source file, the exporter queries the GitHub Contents API at the archive-derived commit, calculates the Git blob SHA-1 from the downloaded bytes, and requires it to match the API blob identifier. It also records byte size and SHA-256.

The pinned package manifest must match the exact package name/version and MIT expression. The 0.5.1 package manifest declares its repository URL explicitly; the 0.6.2 package manifest uses repository.workspace = true. P0.36 captures the root Cargo.toml at both archive-derived immutable commits, records the 0.5.1 root manifest as source-root context, and verifies that the 0.6.2 inherited repository URL resolves to madsmtm/objc2. License-source filenames are version-specific: 0.5.1 uses LICENSE.txt with the MIT license text, while 0.6.2 uses LICENSE.md with the block2-specific MIT classification and Apple SDK/Xcode caveat.

The upstream 0.6.2 LICENSE.md also states that the framework crates are generally derived from Apple SDKs shipped with Xcode and flags uncertainty about whether distribution of such derived works is permitted under the Xcode license. This warning is preserved as part of the evidence. The 0.5.1 LICENSE.txt is a standard MIT license file. The MIT Cargo expression and package-specific MIT classification do not resolve the Apple SDK-derived rights question.

Source outputs:
- block2-upstream-source-evidence.csv
- block2-upstream-source-summary.md
- block2-upstream-source-sha256.csv
- block2-source-evidence/

The source evidence set contains two package manifests, one workspace manifest for the inherited 0.6.2 repository URL, one source-root manifest for the explicit-repository 0.5.1 package, and two version-specific license records (LICENSE.txt for 0.5.1 and LICENSE.md for 0.6.2), all pinned to archive-derived immutable commits. Six source files are retained and independently hashed.

## 4. Tests and workflow validation

- scripts/windows/Test-Block2CrateArchiveEvidence.ps1 creates synthetic 0.5.1 and 0.6.2 archives, verifies two unique archives and three lock rows, tests the shared-version checksum, and rejects inconsistent duplicate lockfile checksums.
- scripts/windows/Test-Block2UpstreamSourceEvidence.ps1 checks Git blob identity stability and mutation, both explicit and workspace-inherited repository declaration paths, the 0.5.1 LICENSE.txt MIT text, the 0.6.2 block2 MIT classification, preservation of the Apple SDK/Xcode caveat, and safe Cargo VCS path handling.
- .github/workflows/dependency-license-inventory.yml validates script syntax, runs positive/negative fixtures, captures exact archive/source evidence, and independently checks evidence row counts, expected Cargo.lock hashes, Git blob IDs, file sizes and SHA-256 manifests.

## 5. Evidence boundaries and disposition

This task captures exact package and source evidence. It does not establish that the upstream MIT grant resolves every downstream distribution requirement, does not grant permission to distribute Apple SDK-derived code, and does not decide the project's distribution license. The Apple SDK/Xcode caveat requires separate human/legal review before binary distribution.

All three P0.17 block2 project/package records remain OPEN. No queue state is automatically changed by evidence capture. The native-build signal remains the limited P0.17 inventory classification, not a universal claim about all targets or all downstream builds.

## 6. Acceptance criteria

- Exactly two unique block2 crate archives are captured from the Cargo registry cache.
- The block2 0.5.1 Slint row and both block2 0.6.2 project rows are reconciled.
- Both archive SHA-256 values match their exact Cargo.lock checksums.
- The two 0.6.2 lockfile checksums agree.
- Published manifests match exact package name, version, repository and MIT expression.
- Original archives and embedded Cargo VCS metadata are retained and hashed.
- Package manifests and root Cargo.toml files are fetched at each archive-derived immutable commit. The 0.6.2 root manifest is verified as the repository-inheritance source; the 0.5.1 root manifest is retained as source-root context.
- 0.5.1 LICENSE.txt contains the MIT license text. 0.6.2 LICENSE.md explicitly classifies block2 as MIT and retains the Apple SDK/Xcode warning.
- All six source files match Git blob SHA-1, byte size and SHA-256.
- Positive/negative PowerShell fixtures pass.
- The workflow independently verifies all compact manifest entries.
- All three P0.17 block2 rows remain OPEN.

## 7. Merged integration, independent artifact audit and queue reconciliation (2026-12-07)

- PR [#52](https://github.com/armanpreet-singh/meowCord/pull/52) merged to `main` as `2928280bc87a53741ef133db0031fd4643470b18`.
- Exact-head dependency inventory [47837964990](https://github.com/armanpreet-singh/meowCord/actions/runs/47837964990) passed all 64 steps; exact-head LiveKit Windows [47837964971](https://github.com/armanpreet-singh/meowCord/actions/runs/47837964971) passed all 31 steps; post-merge dependency inventory [47840727749](https://github.com/armanpreet-singh/meowCord/actions/runs/47840727749) passed all 64 steps.
- Post-merge artifact [16067818773](https://github.com/armanpreet-singh/meowCord/actions/runs/47840727749/artifacts/16067818773), size 6,692,474 bytes, digest `sha256:4e89f75d48ece9f2bc205d976d857b9f0375198f69f4ee8a6699313c59003237`, was downloaded and independently inspected. The exact-head PR artifact [16066759819](https://github.com/armanpreet-singh/meowCord/actions/runs/47837964990/artifacts/16066759819) contains the same P0.36 records.
- Independent verification: 2 archive rows; 3 project/lockfile crosswalk rows; 6 archive-pinned source records (package manifest, root manifest and license scope source for each version); 12 archive manifest entries and 7 source manifest entries. Every listed file existed, its byte size and SHA-256 matched the manifest, both crate archive SHA-256 values matched their Cargo.lock checksum, and all six source Git blob SHA-1 values matched the pinned Contents API identifiers.
- Version-specific source scope: `block2 0.5.1` has package-level repository metadata and a pinned `LICENSE.txt` containing MIT text. `block2 0.6.2` uses inherited workspace repository metadata and a pinned `LICENSE.md` which explicitly classifies block2 as MIT while retaining the Apple SDK/Xcode-derived work caveat.
- P0.14 artifact [16060057136](https://github.com/armanpreet-singh/meowCord/actions/runs/47821615136/artifacts/16060057136) was reconciled against the 92 P0.17 appendix rows. Exact project/package/version/SPDX/native-signal key set matched: 34 LiveKit rows, 58 Slint/Tokio rows, 79 distinct package/version identities. All 92 P2 `STANDARD_ID_MISSING_EVIDENCE` records remain OPEN and still have `CandidateEvidenceCount=0` in the original P0.14 collector. The independent P0.36 evidence does not mutate that collector or close queue states.
- All three P0.17 block2 rows remain OPEN. No Cargo manifest, lockfile or dependency was changed.

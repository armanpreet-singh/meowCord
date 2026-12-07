# P0.38 objc2 0.6.5 Crate Archive and Source License Evidence

## 1. Scope

P0.38 captures the two standard-SPDX P0.17 records for `objc2 0.6.5`, shared by the `livekit-windows` and `slint-tokio` PoCs.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| livekit-windows | objc2 | 0.6.5 | `08849bbd4767dfae9457696856ae1c84fe4e0281bbe4a7abff2d0e06fb7981f8` | MIT | Present |
| slint-tokio | objc2 | 0.6.5 | `08849bbd4767dfae9457696856ae1c84fe4e0281bbe4a7abff2d0e06fb7981f8` | MIT | Present |

Both Cargo.lock rows reference one immutable crate archive. The native-build signal remains an independent inventory classification, not a license conclusion. No Cargo manifest, lockfile, dependency declaration or build configuration is changed.

## 2. Exact package archive

`scripts/windows/Export-Objc2CrateArchiveEvidence.ps1` reads both Cargo.lock files, requires the two exact `objc2 0.6.5` project rows, verifies that the lockfile checksums agree with one another and with the captured registry archive, and checks the normalized package manifest identity, SPDX expression, repository and Cargo VCS provenance.

The exporter safely lists and extracts the crate archive, rejects unsafe paths and non-regular archive entries, checks for reparse points, and retains the original archive, normalized/original manifests, VCS provenance, candidate license/notice files and a compact byte-size/SHA-256 manifest.

Expected outputs:
- `objc2-crate-archives.csv`
- `objc2-project-lock-crosswalk.csv`
- `objc2-crate-evidence-files.csv`
- `objc2-crate-evidence-sha256.csv`
- `objc2-crate-archive-summary.md`
- `crate-archives/` and `package-evidence/`

Candidate license/notice files and their count are determined from the actual published archive. A GitHub workspace license-scope file is not treated as proof that a license file is included in the published crate.

## 3. Archive-derived source and licensing scope

The versioned upstream tag `objc2-0.6.5` resolves to immutable commit `d7d2fa23ceaa5e6096c923b081040e5d81b3b9df`, and the package source path is `crates/objc2`. The source exporter verifies that the archive's embedded `.cargo_vcs_info.json` agrees with this exact commit and path before fetching any source file.

The package manifest declares `license = "MIT"` directly and inherits the repository field from the workspace. It does **not** inherit the workspace license expression. The workspace root declares a default `Zlib OR Apache-2.0 OR MIT` license and `LICENSE.md` as its workspace license-file setting, but those values are not substituted for the package's explicit MIT declaration.

The pinned root `LICENSE.md` specifically maps `objc2` to MIT. It also separately notes that the crates are derived from Apple SDKs distributed with Xcode and raises an unresolved question about distribution of those derived works under the Xcode license. The evidence records both statements without concluding that the SDK-derived-material issue is resolved.

The source exporter captures the package manifest, workspace manifest and root `LICENSE.md`, validates each downloaded file against GitHub's immutable-commit blob SHA-1, and records byte sizes and SHA-256 hashes. It does not infer an MIT license text file that is absent from the source tree or archive.

## 4. Tests and workflow validation

The archive fixture verifies exact package/version/SPDX/repository/VCS identity, the shared two-lockfile crosswalk, archive checksum handling and compact manifest integrity. It rejects inconsistent lockfile checksums.

The source fixture verifies Git blob identity stability, the direct package MIT declaration, repository inheritance, distinction from the workspace default license, the MIT package-scope statement, preservation of the Apple SDK/Xcode caveat and rejection of unsafe VCS paths.

PR [#54](https://github.com/armanpreet-singh/meowCord/pull/54) contains the integrated implementation. The dependency-inventory workflow syntax-checks all four scripts, runs both positive/negative fixture suites, captures the exact archive and pinned source evidence, independently validates the output CSVs and manifests, and uploads the combined inventory artifact.

## 5. Evidence boundaries and disposition

This task captures exact package archive and upstream source evidence. It does not approve redistribution, decide whether Apple SDK-derived materials may be distributed, or establish the completeness of downstream native payload notices. The P0.17 native-build signal remains visible and requires its own technical/native-component review.

Both P0.17 `objc2 0.6.5` project/package records remain **OPEN**. No P0.17 row is automatically closed by the presence of an SPDX identifier or a repository-level source file.

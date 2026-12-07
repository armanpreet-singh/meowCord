# P0.35 r-efi Crate Archive and Triple-License Source Evidence

## 1. Scope

P0.35 captures the three standard-SPDX P0.17 project/package records for two unique published r-efi crates.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | Native signal |
|---|---|---:|---|---|---|
| livekit-windows | r-efi | 5.3.0 | 69cdb34c158ceb288df11e18b4bd39de994f6657d83847bdffdbd7f346754b0f | MIT OR Apache-2.0 OR LGPL-2.1-or-later | No |
| livekit-windows | r-efi | 6.0.0 | f8dcc9c7d52a811697d2151c701e0d08956f92b0e24136cf4cf27b57a6a0d9bf | MIT OR Apache-2.0 OR LGPL-2.1-or-later | No |
| slint-tokio | r-efi | 6.0.0 | f8dcc9c7d52a811697d2151c701e0d08956f92b0e24136cf4cf27b57a6a0d9bf | MIT OR Apache-2.0 OR LGPL-2.1-or-later | No |

r-efi 6.0.0 occurs in both project lockfiles and is captured as one unique published archive, with two lockfile rows in the explicit project crosswalk. The SHA-256 values above are from the current committed lockfiles. The archive workflow rechecks them against the actual .crate bytes rather than trusting this document.

The full SPDX expression is preserved verbatim. The evidence does not drop LGPL-2.1-or-later, select one of the alternatives, assess compatibility with a future meowCord distribution license, or approve redistribution.

## 2. Exact published crate archive evidence

scripts/windows/Export-RefiCrateArchiveEvidence.ps1 reads both poc/livekit-windows/Cargo.lock and poc/slint-tokio-windows/Cargo.lock. It requires exactly the expected project/package/version rows, verifies that the repeated r-efi 6.0.0 checksum agrees across both lockfiles, and resolves one exact cached crates.io archive for each unique version.

For each archive, the exporter:

- Matches the original .crate SHA-256 to the Cargo.lock checksum.
- Validates TAR entry paths and rejects non-regular entry types and extracted reparse points.
- Checks normalized package name, version, full SPDX expression and repository identity (r-efi/r-efi).
- Retains original archive bytes, normalized/original manifests when present, .cargo_vcs_info.json, and package-contained license/notice candidates including AUTHORS.
- Records the archive-derived immutable Git commit and safe path_in_vcs.
- Emits a three-row project/lockfile crosswalk separately from the two unique archive rows.
- Writes SHA-256 and byte-size records for each retained file.

No Cargo manifest, lockfile, dependency, feature or build configuration is modified.

## 3. Archive-derived upstream source evidence

scripts/windows/Export-RefiUpstreamSourceEvidence.ps1 reopens each retained cargo-vcs-info.json and requires its commit and repository-relative package path to agree with the archive CSV. It fetches the package Cargo.toml and AUTHORS source files from r-efi/r-efi at the immutable commit recorded in the published archive. It does not guess a tag or use a mutable branch.

For each source file, the exporter obtains the GitHub Contents API blob SHA-1, downloads the raw bytes at the same commit, computes the Git blob SHA-1 using the Git object header, and independently records byte size and SHA-256.

The pinned package manifests must match the exact package name/version and the complete MIT OR Apache-2.0 OR LGPL-2.1-or-later expression. The pinned AUTHORS file must contain the triple-license statement and the distinct AUTHORS-MIT, AUTHORS-ASL and AUTHORS-LGPL sections, including the LGPL 2.1+ alternative. The source evidence records are kept separate from files physically present in the published crate archive.

## 4. Tooling and workflow

- scripts/windows/Export-RefiCrateArchiveEvidence.ps1: two exact registry archives, both Cargo.lock files, project crosswalk, archive checksum, normalized manifest and VCS provenance.
- scripts/windows/Test-RefiCrateArchiveEvidence.ps1: synthetic archive fixtures for two versions, three lockfile rows, duplicate-version checksum consistency, positive archive evidence and negative checksum disagreement.
- scripts/windows/Export-RefiUpstreamSourceEvidence.ps1: archive-derived source pinning, package manifests, AUTHORS license text and Git blob verification.
- scripts/windows/Test-RefiUpstreamSourceEvidence.ps1: Git blob mutation, required triple-license sections, repository-root/nested VCS paths and traversal rejection fixtures.
- .github/workflows/dependency-license-inventory.yml: PowerShell syntax checks, positive/negative fixtures, exact archive/source capture and independent artifact manifest validation.

Archive outputs:

- r-efi-crate-archives.csv
- r-efi-project-lock-crosswalk.csv
- r-efi-crate-evidence-files.csv
- r-efi-crate-archive-summary.md
- r-efi-crate-evidence-sha256.csv
- crate-archives/ and package-evidence/

Source outputs:

- r-efi-upstream-source-evidence.csv
- r-efi-upstream-source-summary.md
- r-efi-upstream-source-sha256.csv
- r-efi-source-evidence/

## 5. Evidence boundaries and disposition

The source AUTHORS file documents three licensing alternatives. This evidence captures the source text and provenance only. It does not establish the project's selected alternative, compatibility, attribution/notice completion, or distribution rights. The absence of a native-build signal in the P0.17 inventory is retained as a limited inventory classification, not a universal statement about all targets or downstream configurations.

All three P0.17 r-efi project/package records remain OPEN pending package-scope review and the project's documented license-choice/compliance decision. No Cargo metadata or review-queue status is changed.

## 6. Acceptance criteria

- Exactly two unique crate versions are captured from the registry cache.
- The 5.3.0 LiveKit lock row and both 6.0.0 project lock rows are reconciled.
- Both project lockfiles agree on the 6.0.0 archive checksum.
- Both archive SHA-256 values match Cargo.lock.
- Normalized package manifests match exact name, version, repository and full SPDX expression.
- Both original archives and their Cargo VCS metadata are retained and hashed.
- The immutable source commit/path is revalidated from each archive's VCS JSON.
- Both package manifests and both AUTHORS sources are fetched at archive-derived immutable commits.
- Every source file matches Git blob SHA-1 and recorded size/SHA-256.
- Positive/negative PowerShell fixtures pass.
- The dependency artifact independently verifies each file and compact manifest entry.
- All three P0.17 records remain OPEN.


## 7. Verified execution record (2026-12-07)

- Exact PR-head dependency inventory [47825431857](https://github.com/armanpreet-singh/meowCord/actions/runs/47825431857) passed. Push validation [47825418695](https://github.com/armanpreet-singh/meowCord/actions/runs/47825418695) also passed. Both runs completed the r-efi archive export, positive/negative archive fixtures, exact checksum/crosswalk validation, archive-derived source export, source fixtures, Git blob checks, SPDX validation, inventory queue generation and queue fixture tests.
- Artifact [16062277288](https://github.com/armanpreet-singh/meowCord/actions/runs/47825431857/artifacts/16062277288), digest `sha256:0bdbcc86ef9ef03e0d1306abd1504dc41617b488654b76629e2f31f016cf2c43`, was independently inspected from the downloaded ZIP. It contains two `.crate` archives (5.3.0 and 6.0.0), three project/lockfile crosswalk rows, ten archive evidence records, four pinned upstream source records, 14 archive manifest entries and five source manifest entries. Every compact manifest SHA-256 and byte size passed independent verification. The actual archive SHA-256 values match their Cargo.lock checksums, normalized manifests preserve the full SPDX expression, archive VCS metadata matches the captured commit/path rows, and all four upstream Git blob IDs match.
- Both published AUTHORS files retain the triple-license declaration and `AUTHORS-MIT`, `AUTHORS-ASL` and `AUTHORS-LGPL` sections. This is provenance evidence only; the project has not selected a licensing alternative or approved redistribution.
- The generated P0.14 queue still has three r-efi rows, all `ReviewState=OPEN`. Its `CandidateEvidenceCount=0` remains unchanged because the original inventory collector is separate from the new P0.35 evidence exporters. No queue row was closed.
- LiveKit Windows PR check [47825431731](https://github.com/armanpreet-singh/meowCord/actions/runs/47825431731) was still in progress at Release link at the time of this record. The earlier steps, including Format, Check, Test, executable build, environment smoke test and Clippy, passed. The final Release link conclusion is not yet verified.
- PR #51 is intentionally draft and unmerged pending explicit owner authorization.


## 8. Merged integration and post-merge validation (2026-12-07)

- PR [#51](https://github.com/armanpreet-singh/meowCord/pull/51) merged to `main` as `0d34022385d182dee8fffc4647f47fd9e691068d`.
- Exact-head dependency inventory [47827082351](https://github.com/armanpreet-singh/meowCord/actions/runs/47827082351) passed all 58 steps; LiveKit Windows [47827082511](https://github.com/armanpreet-singh/meowCord/actions/runs/47827082511) passed all 31 steps.
- Post-merge dependency inventory [47830276815](https://github.com/armanpreet-singh/meowCord/actions/runs/47830276815) passed all 58 steps. Artifact [16063947257](https://github.com/armanpreet-singh/meowCord/actions/runs/47830276815/artifacts/16063947257) was uploaded with digest `sha256:93bb9ef6d70321eb56e7537446ef0516b179fd1b9200bf875664a322906e75cf`.
- The earlier exact-head artifact [16062277288](https://github.com/armanpreet-singh/meowCord/actions/runs/47825431857/artifacts/16062277288) was independently inspected and verified the two archive checksums, three lockfile rows, 14 archive manifest entries, five source manifest entries and all Git blob IDs.
- All three P0.17 r-efi project/package rows remain OPEN. The SPDX expression remains `MIT OR Apache-2.0 OR LGPL-2.1-or-later`.

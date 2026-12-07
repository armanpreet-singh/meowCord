# P0.34 Lyon Geometry Crate Archive and Source Evidence

## 1. Scope

P0.34 captures four standard-SPDX P0.17 queue records in the Slint/Tokio lockfile:

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native signal |
|---|---|---:|---|---|---|
| slint-tokio | `lyon_algorithms` | 1.0.22 | `f3a6b9d4e8b48acd531fbf1241ad9b270df6e60b6b92bdea1469f4f40899d805` | MIT OR Apache-2.0 | No |
| slint-tokio | `lyon_extra` | 1.1.0 | `7755f08423275157ad1680aaecc9ccb7e0cc633da3240fea2d1522935cc15c72` | MIT OR Apache-2.0 | No |
| slint-tokio | `lyon_geom` | 1.0.20 | `d82dd26aa4dc0b5b70b9115de59824842bcb43cf4a28e1b1e6d0ad148c93f93e` | MIT OR Apache-2.0 | No |
| slint-tokio | `lyon_path` | 1.0.19 | `5c463f9c428b7fc5ec885dcd39ce4aa61e29111d0e33483f6f98c74e89d8621e` | MIT OR Apache-2.0 | No |

The native-signal field preserves the P0.17 inventory classification. It means no native/build signal was recorded for these four rows in that inventory. It is not a universal statement about every build configuration, transitive dependency or downstream use.

## 2. Exact published crate archive evidence

The archive exporter reads `poc/slint-tokio-windows/Cargo.lock`, finds each exact Cargo registry archive in the local Cargo cache and requires its SHA-256 to equal the lockfile checksum. It validates TAR entry paths and entry types before extraction, rejects reparse points, and checks the normalized package manifest's name, version, license expression and repository identity.

For each package, the artifact retains the original `.crate` bytes, normalized and original manifests when present, the embedded `.cargo_vcs_info.json` copied byte-for-byte as non-hidden `cargo-vcs-info.json`, and any package-contained LICENSE/NOTICE candidate files. Every retained file receives a SHA-256 and byte-size record.

The archive CSV records the exact lock checksum, archive checksum, normalized SPDX expression, package repository, archive-derived immutable Git commit and repository-relative package path. Empty package candidate lists remain evidence gaps, not approvals.

## 3. Archive-derived source revision pinning

The upstream source exporter does not assume release tag names or mutable branch heads. It reopens each captured `cargo-vcs-info.json`, validates and cross-checks its `git.sha1` and `path_in_vcs` against the archive CSV, then fetches the root `Cargo.toml`, `LICENSE-APACHE`, `LICENSE-MIT` and each package manifest from the exact immutable commit.

Every fetched source file is queried through the GitHub Contents API at that commit. The exporter recomputes the Git blob SHA-1 from the downloaded bytes and requires an exact match with the API object identifier. The artifact also records byte size and SHA-256. If different crate archives resolve to different source commits, they are kept in distinct evidence groups.

Repository-root license texts are retained as upstream provenance, separate from files physically present in the published crates. Capturing them does not establish which license option applies to a downstream distribution.

## 4. Tooling and workflow

- `scripts/windows/Export-LyonCrateArchiveEvidence.ps1`: four lockfile-matched archives, safe TAR inspection, manifest identity and Cargo VCS provenance.
- `scripts/windows/Test-LyonCrateArchiveEvidence.ps1`: synthetic package archives, positive checksum/VCS/candidate tests and a corrupted-lock-checksum rejection fixture.
- `scripts/windows/Export-LyonWorkspaceSourceEvidence.ps1`: archive-derived immutable source commits, package/root manifests, alternative license texts and Git blob verification.
- `scripts/windows/Test-LyonWorkspaceSourceEvidence.ps1`: Git blob identity, VCS path parsing, mutated-source and traversal fixtures.
- `.github/workflows/dependency-license-inventory.yml`: syntax checks, positive/negative fixtures, archive/source capture and independent size/hash verification in the dependency artifact.

Archive outputs:
- `lyon-crate-archives.csv`
- `lyon-crate-evidence-files.csv`
- `lyon-crate-archive-summary.md`
- `lyon-crate-evidence-sha256.csv`
- `crate-archives/` and `package-evidence/`

Source outputs:
- `lyon-workspace-source-evidence.csv`
- `lyon-workspace-source-sha256.csv`
- `lyon-workspace-source-summary.md`
- `lyon-source-evidence/`

## 5. Evidence boundaries

This task captures exact published crate bytes and archive-derived upstream provenance. It does not select MIT or Apache-2.0, decide whether additional attribution or notice terms apply, approve redistribution, or resolve the project-wide distribution license. The source repository's root license files are not represented as package-contained files unless the actual published archive includes them.

All **four P0.17 Lyon geometry rows remain OPEN**. No Cargo manifest, Cargo.lock entry, SPDX expression or review-queue disposition is changed.

## 6. Acceptance criteria

- Four original `.crate` archives match the four exact Cargo.lock SHA-256 values above.
- Normalized manifests match exact package name, version and `MIT OR Apache-2.0` expression.
- Published repository identity is `nical/lyon` for all four packages.
- Four Cargo VCS JSON records are retained as non-hidden artifact files.
- Their immutable commits and safe source paths are revalidated from retained JSON.
- Package manifests and root MIT/Apache license texts are fetched at archive-derived commits.
- Every source file matches the GitHub Git blob SHA-1 and its recorded size/SHA-256.
- Positive and negative PowerShell fixtures pass.
- Dependency artifact independently verifies every file and compact manifest entry.
- All four P0.17 rows remain OPEN.

# P0.33 Android NDK Crate Archive and Source Evidence

## 1. Scope

P0.33 captures the three standard-SPDX P0.17 queue records in the Slint/Tokio lockfile:

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native signal |
|---|---|---:|---|---|---|
| slint-tokio | ndk | 0.9.0 | `c3f42e7bbe13d351b6bead8286a43aac9534b82bd3cc43e47037f012ebfd62d4` | MIT OR Apache-2.0 | No |
| slint-tokio | ndk-context | 0.1.1 | `27b02d87554356db9e9a873add8782d4ea6e3e58ea071a9adb9a2e8ddb884a8b` | MIT OR Apache-2.0 | No |
| slint-tokio | ndk-sys | 0.6.0+11769913 | `ee6cda3051665f1fb8d9e08fc35c96d5a244fb1be711a03b71118828afc9a873` | MIT OR Apache-2.0 | No |

The native-signal column preserves the P0.17 inventory classification. It means no native/build signal was recorded for these specific rows in that inventory; it is not a universal statement about all build configurations, transitive dependencies or downstream use.

## 2. Exact package archive evidence

The archive exporter reads `poc/slint-tokio-windows/Cargo.lock`, locates the exact Cargo registry package archives in the local Cargo cache, and requires archive SHA-256 equality with the lockfile checksum. It validates safe TAR paths, rejects non-regular TAR entry types and post-extraction reparse points, then verifies normalized `Cargo.toml` package name, version, license expression and GitHub repository identity.

For every package, the artifact retains:
- Original `.crate` archive bytes.
- Normalized and original package manifests when present.
- Embedded `.cargo_vcs_info.json` as a distinct provenance record, copied byte-for-byte into the artifact as the non-hidden `cargo-vcs-info.json` so the standard uploader retains it.
- Candidate package-contained LICENSE, LICENCE, COPYING, COPYRIGHT, NOTICE, PATENTS or UNLICENSE files.
- SHA-256 and byte size for every copied evidence file.

The archive CSV preserves the exact lock checksum, archive checksum, normalized license expression, candidate paths, repository slug, immutable Git commit and repository-relative package path. It does not infer license applicability from an empty candidate list.

## 3. Archive-derived source revision pinning

The upstream source exporter does not assume release tag names or use mutable default branches. It reads `git.sha1` and `path_in_vcs` from each archive's retained `.cargo_vcs_info.json`. It crosswalks the published package repository URL to its GitHub repository slug, validates the 40-character source commit and safe package path, then downloads the repository-root `Cargo.toml`, `LICENSE-APACHE`, `LICENSE-MIT`, and the exact package manifest at the archive-recorded commit.

For each fetched source file:
1. The GitHub Contents API is queried at the immutable commit to obtain the expected Git blob SHA-1.
2. The raw file is fetched from that exact commit.
3. The exporter recomputes the Git blob object hash from the exact bytes and requires equality with the API's blob SHA-1.
4. The artifact records repository, commit, source path, evidence type, package identity where applicable, declared SPDX expression, Git blob SHA-1, byte size and SHA-256.

The root manifest and both alternative license texts are kept as repository-level provenance, separate from files physically present in the published crate archives. Each package manifest is matched to the archive's package name, version and `MIT OR Apache-2.0` expression. Where the source package inherits the workspace license, the workspace declaration is checked separately.

## 4. Tooling and workflow

- `scripts/windows/Export-AndroidNdkCrateArchiveEvidence.ps1`: lockfile-matched archive capture, safe TAR inspection, normalized manifest checks and Cargo VCS provenance.
- `scripts/windows/Test-AndroidNdkCrateArchiveEvidence.ps1`: positive synthetic package fixtures, archive checksum and VCS provenance checks, plus a negative corrupted-checksum fixture.
- `scripts/windows/Export-AndroidNdkWorkspaceSourceEvidence.ps1`: archive-derived immutable source pinning, package/root manifest and alternative license text capture, Git blob verification.
- `scripts/windows/Test-AndroidNdkWorkspaceSourceEvidence.ps1`: Git blob identity, VCS commit/path parsing, mutated-source and path-traversal fixtures.
- `.github/workflows/dependency-license-inventory.yml`: syntax-checks the four scripts, runs both fixtures, captures and independently verifies the archive/source evidence, and includes it in the standard dependency inventory artifact.

Archive outputs:
- `android-ndk-crate-archives.csv`
- `android-ndk-crate-evidence-files.csv`
- `android-ndk-crate-archive-summary.md`
- `android-ndk-crate-evidence-sha256.csv`
- `crate-archives/` and `package-evidence/`

Source outputs:
- `android-ndk-workspace-source-evidence.csv`
- `android-ndk-workspace-source-sha256.csv`
- `android-ndk-workspace-source-summary.md`
- `android-ndk-source-evidence/`

## 5. Evidence boundaries and disposition

This work captures published archive bytes and version-specific source provenance. It does not select between MIT and Apache-2.0, determine whether additional attributions or notices apply, establish legal compatibility with a future distribution model, or approve redistribution. It does not close transitive, Android SDK, NDK toolchain or runtime component review beyond the files described here.

All **three P0.17 Android NDK rows remain OPEN**. No Cargo manifest, lockfile, license expression or queue disposition is changed.

## 6. Acceptance criteria

- Three exact package archives match their P0.17 Cargo.lock SHA-256 values.
- Normalized manifests match exact package name, version and MIT OR Apache-2.0 expression.
- Repository identities match each published package's versioned repository metadata, including the historical `rust-windowing/android-ndk-rs` identity for `ndk-context`.
- All three Cargo VCS metadata files are captured, with valid immutable commit IDs and safe repository-relative paths.
- Exact package manifests and repository-root manifests/license texts are fetched at archive-derived commits.
- Every upstream source file matches the GitHub API's Git blob SHA-1 and its recorded size/SHA-256.
- Positive and negative Windows PowerShell fixtures pass.
- Workflow independently verifies every evidence file and compact manifest row.
- All three P0.17 rows remain OPEN.


## 7. Completed integration, CI and artifact inspection

P0.33 is complete and merged to `main`. PR [#49](https://github.com/armanpreet-singh/meowCord/pull/49) merged as `b5683743204b255b8e20aba1af8ee391a141e12a`.

- Exact-head dependency inventory: [47813898606](https://github.com/armanpreet-singh/meowCord/actions/runs/47813898606), passed.
- Exact-head LiveKit Windows MSVC validation: [47813898464](https://github.com/armanpreet-singh/meowCord/actions/runs/47813898464), passed all 31 job steps, including release link, DLL import checks, WebRTC archive hash checks, linker-map member/source crosswalk and evidence upload.
- Exact-head dependency artifact: [16057287860](https://github.com/armanpreet-singh/meowCord/actions/runs/47813898606/artifacts/16057287860), 6,295,855 bytes, digest `sha256:c155128a81958203c326b4bf52791bd60da8250542f5d99dd1d5dec46f7f8027`.
- Post-merge main dependency inventory: [47816080297](https://github.com/armanpreet-singh/meowCord/actions/runs/47816080297), passed all 46 steps.
- Post-merge artifact: [16058765338](https://github.com/armanpreet-singh/meowCord/actions/runs/47816080297/artifacts/16058765338), 6,295,855 bytes, digest `sha256:3e16737bf13885a630b61032d77376cc6be322ebab410244713849b0dd3284a1`.

Independent inspection of both dependency artifacts verified three original `.crate` archives whose SHA-256 values equal Cargo.lock; 12 archive evidence records; all 15 archive manifest rows; three visible `cargo-vcs-info.json` files whose embedded commits and package paths match the archive rows; nine upstream source records whose expected/actual Git blob SHA-1 values match; and all ten source manifest rows. The archive metadata pins `ndk` and `ndk-sys` to `rust-mobile/ndk` commit `49bbbba16c58ff63cb8a0ad0eca5a9fb7ecaec25`, and `ndk-context` to `rust-windowing/android-ndk-rs` commit `10f2ba388fca20f7349996ebae26ccda7a6fda5c`.

Each published archive contains zero package-level LICENSE/NOTICE candidates. The repository-level MIT/Apache files are retained as separate upstream provenance; they are not represented as files physically present in the published archives. All three P0.17 Android NDK rows remain OPEN.

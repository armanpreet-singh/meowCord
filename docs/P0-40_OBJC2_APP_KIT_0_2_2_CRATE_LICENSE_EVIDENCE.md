# P0.40 objc2-app-kit 0.2.2 Crate Archive and Source License Evidence

## 1. Scope

P0.40 captures the single standard-SPDX P0.17 record for `objc2-app-kit 0.2.2` in the `slint-tokio` PoC.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-app-kit | 0.2.2 | `e4e89ad9e3d7d297152b17d39ed92cd50ca8063a89a9fa569046d41568891eff` | MIT | No |

The P0.17 native-build signal is preserved as an inventory classification and is not a legal conclusion. No Cargo manifest, lockfile, dependency declaration, SPDX expression or build configuration is changed.

## 2. Exact published archive

`scripts/windows/Export-Objc2FrameworkCrateArchiveEvidence.ps1` reads the Slint Cargo.lock and requires exactly one registry-sourced `objc2-app-kit 0.2.2` record. It verifies the cached `objc2-app-kit-0.2.2.crate` SHA-256 against the locked checksum, checks normalized manifest identity, MIT expression and repository, and derives immutable upstream provenance from the archive's `.cargo_vcs_info.json`.

The exporter rejects unsafe archive paths, non-regular archive entries and extracted reparse points. It retains the published archive, normalized/original manifests where present, Cargo VCS provenance, package-contained license/notice candidates, CSV crosswalks and compact byte-size/SHA-256 manifests.

Expected outputs:
- `objc2-app-kit-0.2.2-crate-archives.csv`
- `objc2-app-kit-0.2.2-project-lock-crosswalk.csv`
- `objc2-app-kit-0.2.2-crate-evidence-files.csv`
- `objc2-app-kit-0.2.2-crate-evidence-sha256.csv`
- `objc2-app-kit-0.2.2-crate-archive-summary.md`
- `crate-archives/` and `package-evidence/`

The published archive is the authority for whether a license/notice file is actually packaged. The repository root license text is not assumed to be included in the crate archive.

## 3. Archive-derived source and licensing scope

The upstream tag `frameworks-0.2.2` resolves to immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`. The exact package source path is `framework-crates/objc2-app-kit`. The source exporter verifies that the archive's embedded `.cargo_vcs_info.json` agrees with this pinned commit and package path before fetching source files.

The version-pinned package manifest at `framework-crates/objc2-app-kit/Cargo.toml` directly declares:
- package name `objc2-app-kit`, version `0.2.2`;
- `license = "MIT"`;
- `repository = "https://github.com/madsmtm/objc2"`.

The pinned workspace root includes `framework-crates/*` but has no `[workspace.package]` license metadata to inherit. The release's root `LICENSE.txt` contains the MIT grant and conditions. The source exporter captures the package manifest, workspace root manifest and root license text, verifies each downloaded file against GitHub's immutable-commit Git blob SHA-1, and records byte sizes and SHA-256 hashes.

The MIT declaration is package-specific evidence. It does not resolve the broader Apple SDK-derived material questions documented in the P0.17 Objective-C bindings review.

## 4. Tests and workflow validation

The archive fixture creates a synthetic `.crate` and a single-row Slint Cargo.lock, then checks package/version/SPDX/repository/VCS identity, the one-row crosswalk, archive manifest integrity and rejection of a mismatched lockfile checksum.

The source fixture checks Git blob identity stability and mutation detection, direct package MIT/repository declarations, framework workspace membership, absence of inherited workspace package licensing, MIT grant conditions and safe VCS paths.

The dependency-inventory workflow syntax-checks the four P0.40 scripts, runs both positive/negative fixture suites, captures the actual archive and immutable upstream source evidence, independently verifies the exported records/manifests and uploads them with the dependency inventory.

**Validation status:** implementation and exact-head GitHub Actions execution are pending. Do not treat script presence as successful validation.

## 5. Evidence boundaries and disposition

This task captures exact package archive and pinned upstream source evidence. It does not approve redistribution, resolve Apple SDK-derived source rights, or close the P0.17 package review row.

The single P0.17 `slint-tokio / objc2-app-kit 0.2.2` record remains **OPEN**. No license selection or legal approval is implied.

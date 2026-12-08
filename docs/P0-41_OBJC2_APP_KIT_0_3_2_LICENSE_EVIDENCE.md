# P0.41 objc2-app-kit 0.3.2 Crate Archive and Workspace License Evidence

## 1. Scope

P0.41 captures the single standard-SPDX P0.17 record for `objc2-app-kit 0.3.2` in the `slint-tokio` PoC.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-app-kit | 0.3.2 | `d49e936b501e5c5bf01fda3a9452ff86dc3ea98ad5f283e1455153142d97518c` | Zlib OR Apache-2.0 OR MIT | No |

The native-build signal is an inventory classification, not a legal conclusion. No Cargo manifest, lockfile, dependency, feature or build configuration is changed.

## 2. Exact published archive

`scripts/windows/Export-Objc2AppKit032CrateArchiveEvidence.ps1` requires exactly one registry-sourced Slint Cargo.lock row for `objc2-app-kit 0.3.2`. It verifies the captured archive against the exact Cargo.lock SHA-256, normalized package name/version, full SPDX expression, repository and embedded Cargo VCS provenance.

The normalized published manifest is expected to expose the resolved license expression, repository and `license-file = "LICENSE.md"`. The exporter requires that declared file to exist in the archive, retains it as package-archive evidence, and records all retained evidence with byte size and SHA-256. Tar member paths and entry types are checked before extraction, and extracted reparse points are rejected.

Expected outputs:
- `objc2-app-kit-0.3.2-crate-archives.csv`
- `objc2-app-kit-0.3.2-project-lock-crosswalk.csv`
- `objc2-app-kit-0.3.2-crate-evidence-files.csv`
- `objc2-app-kit-0.3.2-crate-evidence-sha256.csv`
- `objc2-app-kit-0.3.2-crate-archive-summary.md`
- `crate-archives/` and `package-evidence/`

## 3. Archive-derived source and inherited license scope

The annotated release tag `frameworks-0.3.2` points to immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`. The package source path is `framework-crates/objc2-app-kit`. The exporter requires the archive's embedded `.cargo_vcs_info.json` to match this exact commit and path before fetching source.

At the pinned commit, the package manifest uses `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. The package is included by the root workspace's `framework-crates/*` member glob. The workspace `[workspace.package]` defaults are version `0.3.2`, repository `https://github.com/madsmtm/objc2`, license `Zlib OR Apache-2.0 OR MIT`, and license-file `LICENSE.md`. The SPDX expression is therefore inherited from the exact pinned workspace, not directly declared by the package.

The pinned root `LICENSE.md` says that framework crates outside the named MIT-only subset are offered under Zlib, Apache-2.0 or MIT at the recipient's option. It also states that the crates are derived from Apple SDKs shipped with Xcode and that upstream is unsure whether distribution of derived works is allowed under the Xcode license. This warning remains an open rights-review issue. No license option is selected and no redistribution approval is implied.

The source exporter captures the package manifest, root workspace manifest and root LICENSE.md at the immutable commit. Each file is validated against GitHub's Git blob SHA-1 and recorded with byte size and SHA-256.

## 4. Tests and workflow validation

The archive fixture creates a synthetic `objc2-app-kit 0.3.2` archive with the full trio SPDX expression, `license-file = "LICENSE.md"`, archive-derived VCS metadata and a LICENSE.md candidate. It verifies the Slint lock checksum, one-row crosswalk, package metadata and archive manifest, and rejects a mismatched lockfile checksum.

The source fixture verifies stable and mutation-sensitive Git blob identities, package version/repository/license inheritance, exact workspace defaults, the unabridged three-license expression, the LICENSE.md mapping, the Apple SDK/Xcode caveat and rejection of altered metadata or unsafe source paths.

The dependency-inventory workflow syntax-checks all four scripts, runs positive/negative fixtures, captures the exact registry archive and immutable source files, verifies archive checksum/crosswalk/provenance, and independently checks compact file manifests before artifact upload.

**Validation status:** exact-head GitHub Actions and artifact inspection are pending.

## 5. Evidence boundaries and disposition

P0.41 captures package archive and archive-derived upstream source evidence. It does not select a license option, resolve Apple SDK-derived rights, determine native payload notice completeness or approve redistribution.

The single P0.17 `slint-tokio / objc2-app-kit 0.3.2` record remains **OPEN**.

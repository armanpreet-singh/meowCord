# P0.37 dispatch2 0.3.1 Crate Archive and Workspace License Evidence

## 1. Scope

P0.37 captures the two standard-SPDX P0.17 project/package rows for `dispatch2 0.3.1`, which is shared by the `livekit-windows` and `slint-tokio` PoCs. The package expression recorded by both Cargo.lock entries is `Zlib OR Apache-2.0 OR MIT`, with the same crate archive checksum:

`1e0e367e4e7da84520dedcac1901e4da967309406d1e51017ae1abfb97adbd38`

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | Native build signal |
|---|---|---:|---|---|---|
| livekit-windows | dispatch2 | 0.3.1 | 1e0e367e4e7da84520dedcac1901e4da967309406d1e51017ae1abfb97adbd38 | Zlib OR Apache-2.0 OR MIT | No |
| slint-tokio | dispatch2 | 0.3.1 | 1e0e367e4e7da84520dedcac1901e4da967309406d1e51017ae1abfb97adbd38 | Zlib OR Apache-2.0 OR MIT | No |

The two project records point to one published `.crate` archive. No Cargo.toml, Cargo.lock, dependency, feature or build configuration is modified. Both P0.17 review records remain OPEN.

## 2. Exact published archive evidence

`scripts/windows/Export-Dispatch2CrateArchiveEvidence.ps1` reads both project lockfiles, requires one matching `dispatch2 0.3.1` row in each, verifies the lockfile checksums agree, and captures only a Cargo registry archive whose SHA-256 equals the shared checksum.

The exporter validates the TAR member paths and entry types, rejects unsafe paths and special/link entries, checks extracted content for reparse points, verifies package name/version/SPDX/repository, and retains the original archive, normalized/original manifests when present and `.cargo_vcs_info.json`. It emits one unique archive row, a two-row project/lockfile crosswalk and a byte-size/SHA-256 manifest.

Expected archive output files:
- `dispatch2-crate-archives.csv`
- `dispatch2-project-lock-crosswalk.csv`
- `dispatch2-crate-evidence-files.csv`
- `dispatch2-crate-archive-summary.md`
- `dispatch2-crate-evidence-sha256.csv`
- `crate-archives/` and `package-evidence/`

## 3. Archive-derived upstream source and license scope

The release tag `dispatch2-0.3.1` resolves to immutable objc2 commit `8852b424193ca41602281b3d7540d7c8ed51e49a`. The matching package source path is `crates/dispatch2`. The earlier reviewed `frameworks-0.3.2` branch was not used as a substitute because its `dispatch2` manifest records version `0.3.0`, not the locked `0.3.1`.

The published archive's embedded `.cargo_vcs_info.json` is the source of truth for the commit and `path_in_vcs`; the exporter additionally requires the values to match the version-pinned release identity above. It fetches the package `Cargo.toml`, workspace root `Cargo.toml` and root `LICENSE.md` at that immutable commit. Every downloaded file is checked against the GitHub Contents API Git blob SHA-1, and its size and SHA-256 are recorded.

The package manifest at `crates/dispatch2/Cargo.toml` declares both `repository.workspace = true` and `license.workspace = true`. The pinned workspace root resolves those fields to repository `https://github.com/madsmtm/objc2` and license expression `Zlib OR Apache-2.0 OR MIT`. The pinned root `LICENSE.md` records that other framework crates use the Zlib, Apache-2.0 or MIT alternatives, and separately warns that Apple SDK-derived material may be subject to the Xcode license. This caveat is preserved, not resolved by the package SPDX expression.

Source output files:
- `dispatch2-upstream-source-evidence.csv`
- `dispatch2-upstream-source-summary.md`
- `dispatch2-upstream-source-sha256.csv`
- `dispatch2-source-evidence/`

The source evidence set contains one package manifest, one root workspace manifest and one license-scope source, all pinned to the same immutable release commit.

## 4. Tests and workflow validation

- `scripts/windows/Test-Dispatch2CrateArchiveEvidence.ps1` creates a synthetic `dispatch2 0.3.1` archive, verifies one archive/two project lock rows and the expected checksum/SPDX/VCS crosswalk, and rejects inconsistent duplicate lockfile checksums.
- `scripts/windows/Test-Dispatch2UpstreamSourceEvidence.ps1` verifies Git blob stability/mutation, package workspace inheritance, exact workspace repository/license metadata, the Zlib/Apache/MIT alternatives, preservation of the Apple SDK/Xcode caveat and safe VCS paths.
- `.github/workflows/dependency-license-inventory.yml` validates script syntax, runs positive/negative fixtures, captures exact archive/source evidence, and independently checks archive checksum, lockfile crosswalk, expected package/repository/commit/path, source Git blob IDs, file sizes and compact SHA-256 manifests.

## 5. Evidence boundaries and disposition

This task captures exact package and upstream source evidence. It does not select one of the SPDX alternatives, establish that the alternatives apply to all downstream materials, resolve Apple SDK-derived rights, or approve redistribution. The Apple SDK/Xcode caveat remains a separate review gate.

Both P0.17 `dispatch2 0.3.1` project/package records remain OPEN. The native-build signal is the limited P0.17 inventory classification and is not a universal claim about all targets or downstream builds.

## 6. Acceptance criteria

- Exactly one published `dispatch2 0.3.1` archive is retained.
- The archive SHA-256 matches both exact Cargo.lock checksum entries.
- The two project lock rows reconcile to `livekit-windows` and `slint-tokio`.
- The normalized manifest matches `dispatch2 0.3.1`, repository `madsmtm/objc2` and full SPDX expression `Zlib OR Apache-2.0 OR MIT`.
- Archive `.cargo_vcs_info.json` matches the `dispatch2-0.3.1` release tag commit and `crates/dispatch2` source path.
- The pinned package manifest, workspace root manifest and LICENSE.md are fetched from that immutable source revision.
- Workspace repository/license inheritance resolves to the expected exact values.
- All three source files match Git blob SHA-1, byte size and SHA-256.
- Positive/negative PowerShell fixtures pass.
- The workflow independently verifies all compact manifest entries.
- Both P0.17 dispatch2 records remain OPEN.
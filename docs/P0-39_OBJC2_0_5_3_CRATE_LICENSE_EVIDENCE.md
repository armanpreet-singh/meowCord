# P0.39 objc2 0.5.3 Crate Archive and Source License Evidence

## 1. Scope

P0.39 captures the remaining standard-SPDX P0.17 record for `objc2 0.5.3` in the `slint-tokio` PoC.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2 | 0.5.3 | `19d5490aaf8f1d7cf7688dfa9b0ce07900e168852c45cd2c03f534dfd27cfd0b` | MIT | No |

The `livekit-windows` lockfile has no matching `objc2 0.5.3` row. The P0.17 signal is preserved as an inventory classification and is not a legal conclusion. No Cargo manifest, lockfile, dependency declaration or build configuration is changed.

## 2. Exact published archive

`scripts/windows/Export-Objc2LegacyCrateArchiveEvidence.ps1` reads the Slint Cargo.lock and requires exactly one registry-sourced `objc2 0.5.3` row. It verifies the cached `objc2-0.5.3.crate` SHA-256 against the lockfile checksum, checks the normalized package manifest identity, SPDX declaration and repository, and derives the source commit/path from the archive's `.cargo_vcs_info.json`.

The exporter rejects unsafe archive paths, non-regular archive entries and extracted reparse points. It retains the original archive, normalized/original manifests where present, Cargo VCS provenance, package-contained license/notice candidates, CSV crosswalks and compact file-size/SHA-256 manifests.

Expected outputs:
- `objc2-0.5.3-crate-archives.csv`
- `objc2-0.5.3-project-lock-crosswalk.csv`
- `objc2-0.5.3-crate-evidence-files.csv`
- `objc2-0.5.3-crate-evidence-sha256.csv`
- `objc2-0.5.3-crate-archive-summary.md`
- `crate-archives/` and `package-evidence/`

## 3. Archive-derived source and licensing scope

The upstream tag `objc2-0.5.3` resolves to immutable commit `5237cbf081d04ef75a1f6a207b4018e7c1ae7438`. The package source path is `crates/objc2`. The source exporter checks the archive's embedded VCS commit and path before it fetches source from that exact commit.

The versioned package manifest at `crates/objc2/Cargo.toml` directly declares:
- package name `objc2`, version `0.5.3`;
- `license = "MIT"`;
- `repository = "https://github.com/madsmtm/objc2"`.

Those declarations are package-local. The pinned workspace root includes `crates/*` as a member glob but has no `[workspace.package]` license metadata to inherit. This differs from the later 0.6.5 package/workspace structure and is intentionally treated as a separate release identity.

The pinned root `LICENSE.txt` contains the MIT grant and conditions. The evidence exporter captures the package manifest, workspace root manifest and root license file, validates each downloaded file against GitHub's immutable-commit Git blob SHA-1, and records byte sizes and SHA-256 hashes.

## 4. Tests and workflow validation

The archive fixture builds a synthetic `.crate` with a matching one-row Slint lockfile, then checks the package/version/SPDX/repository/VCS identity, one-row crosswalk, archive hash manifest and rejection of a mismatched lockfile checksum.

The source fixture checks Git blob hash stability and mutation detection, direct package MIT/repository declarations, the absence of workspace license inheritance, workspace package membership, MIT grant conditions and safe VCS paths. Negative cases reject altered package metadata, unexpected workspace inheritance, modified MIT grant text and path traversal.

The dependency-inventory workflow syntax-checks all four P0.39 scripts, runs both fixture suites, captures the real archive and immutable source evidence, verifies the exported records/manifests and uploads them with the dependency inventory.

**Validation status:** completed. Exact-head dependency inventory [48055884500](https://github.com/armanpreet-singh/meowCord/actions/runs/48055884500) passed all 82 steps, and LiveKit Windows validation [48055884717](https://github.com/armanpreet-singh/meowCord/actions/runs/48055884717) passed all 31 steps. PR [#55](https://github.com/armanpreet-singh/meowCord/pull/55) merged to `main` on 2026-12-08 at 12:27:48Z as `49f276099feacddd0854d41c7c66933797943821`. The owner transitioned the PR to ready-for-review at 12:27:35Z; MergeGuard then merged after exact-head checks passed. Post-merge dependency inventory [48059880805](https://github.com/armanpreet-singh/meowCord/actions/runs/48059880805) passed all 82 steps. Artifact [16167109524](https://github.com/armanpreet-singh/meowCord/actions/runs/48059880805/artifacts/16167109524), digest `sha256:8cb74ebd4bf022bc56697237288985ec861fb8ae20c677b0f9d19b5316b09186`, was downloaded and independently verified: all 8 archive and 4 source manifest entries matched byte sizes and SHA-256 hashes; the 201,184-byte crate matched the exact Cargo.lock checksum; all 3 pinned source files matched Git blob SHA-1 identities. The P0.17 queue still contains 839 OPEN records; the `objc2 0.5.3` row remains OPEN because the archive contains no package license/notice candidate file.

## 5. Evidence boundaries and disposition

This task captures exact package archive and pinned upstream source evidence. It does not approve redistribution, establish the complete generated/native source notice scope, or close any P0.17 review row.

The single P0.17 `slint-tokio / objc2 0.5.3` record remains **OPEN**. No license selection, legal approval or change to the dependency graph is implied.

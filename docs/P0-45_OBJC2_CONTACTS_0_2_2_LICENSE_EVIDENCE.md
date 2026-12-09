# P0.45 objc2-contacts 0.2.2 Crate Archive and Pinned Source Evidence

## 1. Scope

P0.45 selects the next P0.17 Appendix A row after objc2-cloud-kit.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-contacts | 0.2.2 | a5ff520e9c33812fd374d8deecef01d4a840e7b41862d849513de77e44aa4889 | MIT | No |

The exact lockfile row is present only in `poc/slint-tokio-windows/Cargo.lock`. No Cargo manifest or lockfile, dependency declaration, SPDX expression, feature, or build configuration is changed by this evidence task.

## 2. Pinned upstream source identity

The pinned upstream `frameworks-0.2.2` source revision is repository `madsmtm/objc2`, immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, package path `framework-crates/objc2-contacts`.

The package manifest at that commit was fetched and declares package `objc2-contacts` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and license `MIT` directly. The root workspace includes `framework-crates/*` and has no `[workspace.package]` section for inherited package-license metadata. The pinned root `LICENSE.txt` contains the MIT grant and conditions.

These are version-pinned source-provenance facts. They do not establish that the published `.crate` archive includes a license or notice file. The archive's embedded `.cargo_vcs_info.json` commit/path and actual package-contained candidate count must be checked from the exact locked archive.

## 3. Capture and validation plan

The P0.45 Windows inventory integration:

- captures the exact registry archive and checks SHA-256 against the single Slint Cargo.lock checksum;
- extracts the archive's normalized manifest and embedded Cargo VCS provenance;
- validates package name, version, repository, MIT expression, single-project crosswalk and no recorded P0.17 native-build signal;
- records candidate license/notice files while excluding Rust source files with matching basenames;
- retrieves the package manifest, workspace manifest and root LICENSE.txt from the immutable commit;
- compares each downloaded source file with the Git tree blob SHA-1 and records size/SHA-256;
- tests positive and negative archive/source cases, including checksum mismatch, path traversal, mutable refs and incorrect package/workspace/license metadata;
- runs all six archive/source capture and verification stages before aggregate SPDX, source-evidence and queue validation.

## 4. Current status and evidence boundary

- Branch: `audit/p0-45-objc2-contacts-0-2-2-evidence`.
- Base: `main` at `e035d887d20a299030ec1c6bcc47423f73950b8a` (P0.44 merge commit).
- Implementation: four package-specific PowerShell exporter/fixture scripts and six workflow stages have been added. Workflow path filters and PowerShell syntax validation include the P0.45 files.
- Archive evidence is pending exact-head Windows inventory. The lockfile checksum is a confirmed project input; the embedded archive commit/path and actual license/notice candidate count are not claimed until the capture step runs.
- The P0.17 `slint-tokio / objc2-contacts 0.2.2` row remains **P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN**. The 839-row generated package review queue remains all OPEN.
- No license option is selected, and no redistribution approval or legal clearance is implied.

## 5. Next action

Validate the four new PowerShell scripts on the P0.45 branch, run the exact-head dependency inventory through all six P0.45 stages, and independently inspect the resulting artifact. Keep the target package-review row OPEN until the exact published archive and full license/notice scope have been reviewed.

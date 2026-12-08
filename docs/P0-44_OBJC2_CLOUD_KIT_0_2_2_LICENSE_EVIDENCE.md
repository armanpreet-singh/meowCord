# P0.44 objc2-cloud-kit 0.2.2 Crate Archive and Pinned Source Evidence

## 1. Scope

P0.44 targets the next package-review row in Appendix A of the P0.17 source review.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-cloud-kit | 0.2.2 | 74dd3b56391c7a0596a295029734d3c1c5e7e510a4cb30245f8221ccea96b009 | MIT | No |

The exact lockfile row is present only in `poc/slint-tokio-windows/Cargo.lock`. No Cargo manifest or lockfile, dependency declaration, SPDX expression, feature, or build configuration is changed by this evidence task.

## 2. Pinned upstream identity

The exact published crate's Cargo VCS provenance is expected to identify repository `madsmtm/objc2`, immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, and package path `framework-crates/objc2-cloud-kit` (tag `frameworks-0.2.2`).

The pinned package manifest at that commit was inspected directly. It declares:
- package name `objc2-cloud-kit` and version `0.2.2`;
- repository `https://github.com/madsmtm/objc2`;
- license expression `MIT`.

The root workspace includes `framework-crates/*` and does not define a `[workspace.package]` inheritance section. The root `LICENSE.txt` at that commit contains the MIT grant and conditions. These source facts are provenance evidence; they do not prove that a license file is included in the published crate archive.

## 3. Capture and validation plan

The P0.44 Windows inventory integration:
- captures the exact registry archive and checks its SHA-256 against the single Slint Cargo.lock checksum;
- extracts and validates the archive's embedded Cargo VCS commit and package path;
- records package metadata, archive candidate files and a compact size/SHA-256 manifest;
- retrieves the three pinned source files from the immutable commit using Git transport and commit-pinned raw URLs;
- compares downloaded file bytes against Git tree blob IDs, then records source SHA-256 values and sizes;
- tests positive and negative archive/source fixtures, including checksum mismatch, path traversal, mutable refs and incorrect package/workspace/license metadata.

The P0.40 source-fetch reliability correction is retained: the P0.44 source collector uses a shallow immutable Git fetch and local Git tree lookup, not the rate-limited unauthenticated GitHub Contents API.

## 4. Current status and evidence boundary

- Branch: `audit/p0-44-objc2-cloud-kit-0-2-2-evidence`.
- Base: `main` at `1e0dc085aa66c73e11ddaacf64f1b2b5402767af`.
- Implementation: four package-specific PowerShell exporter/fixture scripts are created and the dependency-inventory workflow now contains P0.44 syntax validation, archive capture/verification and pinned-source capture/verification steps.
- Exact-head GitHub Actions and artifact inspection are pending. No P0.44 archive size, candidate count, source blob hash, or test result is claimed in this document until CI produces and verifies that evidence.
- The P0.17 `slint-tokio / objc2-cloud-kit 0.2.2` row remains **P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN**. The 839-row package review queue remains unchanged and all records remain OPEN.
- No license option is selected, and no redistribution approval or legal clearance is implied.

## 5. Next action

Run the P0.44 exact-head Windows dependency-inventory workflow. Fix any exporter, fixture, workflow, archive checksum, source Git blob, or artifact-manifest discrepancy before updating this record with verified results.

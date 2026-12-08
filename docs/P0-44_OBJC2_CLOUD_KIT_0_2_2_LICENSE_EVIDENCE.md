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
- retrieves the three pinned source files from the immutable commit using the shared `scripts/windows/PinnedGitSourceEvidence.psm1` module and commit-pinned raw URLs;
- compares downloaded file bytes against Git tree blob IDs, then records source SHA-256 values and sizes;
- tests positive and negative archive/source fixtures, including checksum mismatch, path traversal, mutable refs and incorrect package/workspace/license metadata;
- exercises the shared Git transport with a local Git repository fixture, checking shallow-fetch/tree-blob identity, URL encoding, path traversal rejection, mutable-ref rejection and canonical blob mutation detection.

The P0.40 source-fetch reliability correction is generalized across the older source collectors. Ten previously affected exporters used by the inventory workflow (Android NDK, Lyon, r-efi, block2, dispatch2, objc2 0.6.5, objc2 0.5.3, objc2-app-kit 0.3.2, objc2-foundation 0.3.2 and objc2-foundation 0.2.2) now import the shared helper and no longer call the rate-limited GitHub Contents API. The P0.44 CloudKit source exporter already uses immutable Git transport/tree verification. The new standalone helper fixture runs before Cargo registry fetch.

## 4. Current status and evidence boundary

- Branch: `audit/p0-44-objc2-cloud-kit-0-2-2-evidence`.
- Base: `main` at `1e0dc085aa66c73e11ddaacf64f1b2b5402767af`.
- Implementation: four package-specific PowerShell exporter/fixture scripts are created. A shared pinned-source module and local-Git fixture now replace the rate-limited Contents API in ten older workflow source exporters. The dependency-inventory workflow parses the shared module, runs its regression fixture, and contains the six P0.44 archive/source capture and verification stages.
- Initial PR #61 dependency inventory [48120056160](https://github.com/armanpreet-singh/meowCord/actions/runs/48120056160) failed at existing P0.41 step 84 because `Export-Objc2AppKit032WorkspaceSourceEvidence.ps1` still called the unauthenticated Contents API. The P0.44 stages were skipped. The failure was not in the new P0.44 exporters. The separate LiveKit Windows run [48120056173](https://github.com/armanpreet-singh/meowCord/actions/runs/48120056173) passed, and MergeGuard [48120056177](https://github.com/armanpreet-singh/meowCord/actions/runs/48120056177) completed without merging the draft.
- The broadened source-fetch remediation is committed to the same draft branch. Its exact-head validation and artifact inspection are pending. No P0.44 archive size, candidate count, source blob hash, or test result is claimed in this document until CI produces and verifies that evidence.
- The P0.17 `slint-tokio / objc2-cloud-kit 0.2.2` row remains **P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN**. The 839-row package review queue remains unchanged and all records remain OPEN.
- No license option is selected, and no redistribution approval or legal clearance is implied.

## 5. Next action

Run the exact-head Windows dependency-inventory workflow after the shared source-retrieval remediation. Confirm the helper fixture and all migrated source exporters pass, then verify the P0.44 archive fixture, source fixture, Cargo.lock checksum, Git blob identities, all compact manifests and the full queue before updating this record with results.

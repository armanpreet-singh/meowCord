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

## 4. Exact-head validation results and evidence boundary

- Branch: `audit/p0-44-objc2-cloud-kit-0-2-2-evidence`.
- Base: `main` at `1e0dc085aa66c73e11ddaacf64f1b2b5402767af`.
- Validated code head: `1005fc09fb6e3394ed7ec63586a177ad012b23bc`.
- Dependency inventory run [48128189395](https://github.com/armanpreet-singh/meowCord/actions/runs/48128189395) completed successfully with 113 successful steps and no failed steps. The helper transport fixture, all ten migrated source exporters, all six P0.44 capture/verification stages, SPDX validation, source evidence validation, native-build footprint checks, and package-review queue tests passed.
- P0.44 workflow steps 100-105 passed: exact archive capture, archive fixture, archive checksum/crosswalk verification, pinned source capture, source fixture, and pinned-source verification. Steps 106-107 also passed for SPDX and aggregate source-evidence validation.
- The downloaded inventory artifact [16197513334](https://github.com/armanpreet-singh/meowCord/actions/runs/48128189395/artifacts/16197513334) is 8,887,371 bytes, with ZIP digest `sha256:172c252f7aff5bd3f477771a45c953d457488815a95e333e3d4e4172ebb52353`. Independent ZIP inspection found 32 compact size/SHA-256 manifests covering 313 entries; all referenced files exist and all sizes and hashes match.
- The published `objc2-cloud-kit 0.2.2` crate archive is 27,094 bytes and its SHA-256 `74dd3b56391c7a0596a295029734d3c1c5e7e510a4cb30245f8221ccea96b009` matches the single `slint-tokio` Cargo.lock row. Its archive-derived VCS identity matches `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-cloud-kit`.
- The archive contains zero package-level license/notice candidates. The three captured upstream source files (package `Cargo.toml`, root `Cargo.toml`, and root `LICENSE.txt`) match their pinned Git tree blob SHA-1 identities. The source manifest contains four entries, all independently verified by size and SHA-256.
- The generated package review queue has 839 rows, all OPEN. The target `slint-tokio / objc2-cloud-kit 0.2.2` row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`. Its SPDX metadata remains MIT, but no package archive license/notice candidate was found.
- LiveKit Windows run [48130079259](https://github.com/armanpreet-singh/meowCord/actions/runs/48130079259) passed all 31 steps on the doc-updated PR head. PR [#61](https://github.com/armanpreet-singh/meowCord/pull/61) was marked ready by the repository owner at 2026-12-08 18:44:12 UTC; MergeGuard then merged it as `e035d887d20a299030ec1c6bcc47423f73950b8a` at 18:44:23 UTC. Post-merge main inventory [48133799397](https://github.com/armanpreet-singh/meowCord/actions/runs/48133799397) was still running at step 95 when this record was refreshed.

No license option is selected, and no redistribution approval or legal clearance is implied. The archive and source capture task is CI-validated; the P0.17 package review remains OPEN.

## 5. Next action

Finish checking post-merge main inventory [48133799397](https://github.com/armanpreet-singh/meowCord/actions/runs/48133799397). P0.44 archive/source evidence is complete, but the target package-review row remains OPEN because the published archive has no package-contained license/notice candidate. Continue with P0.45 `slint-tokio / objc2-contacts 0.2.2` on `audit/p0-45-objc2-contacts-0-2-2-evidence`; see `docs/P0-45_OBJC2_CONTACTS_0_2_2_LICENSE_EVIDENCE.md`. Do not convert source-level MIT metadata into redistribution approval.

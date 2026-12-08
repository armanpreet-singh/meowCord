# P0.43 objc2-foundation 0.2.2 Crate Archive and Pinned Source Evidence

## 1. Scope

P0.43 targets the remaining P0.17 package-review row for objc2-foundation 0.2.2 in the slint-tokio Windows PoC.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-foundation | 0.2.2 | 0ee638a5da3799329310ad4cfa62fbf045d5f56e3ef5ba4149e7452dcf89d5a8 | MIT | No |

The task does not change Cargo manifests or lockfiles, dependency declarations, SPDX expressions, features or build configuration.

## 2. Exact published archive

Expected upstream identity is repository madsmtm/objc2, tag frameworks-0.2.2, immutable commit e282618be4c3a3b9542957e0c8540e9588472ce8, package path framework-crates/objc2-foundation.

Capture the published objc2-foundation-0.2.2.crate archive and verify its SHA-256 against the exact Cargo.lock checksum. Preserve its original and normalized package manifests, Cargo VCS metadata, archive member inventory and actual package-contained license/notice candidates. The archive-derived VCS commit and path must be checked before fetching upstream source.

## 3. Pinned source/license evidence

At the pinned commit, framework-crates/objc2-foundation/Cargo.toml directly declares package version 0.2.2, repository https://github.com/madsmtm/objc2, and license MIT. The root Cargo.toml contains workspace membership/lints and no [workspace.package] inheritance block. The root LICENSE.txt is an MIT license.

Capture these source files at the immutable commit. Verify each Git blob SHA-1 independently and record byte size and SHA-256. Do not infer that the root LICENSE.txt is physically included in the published crate; archive contents are a separate evidence boundary.

## 4. Tests and workflow validation

Add exact-lock archive capture, archive identity/VCS/member checks, package candidate inventory and a compact SHA-256 manifest. Add positive and negative archive fixtures including a mismatched checksum case. Capture the immutable package manifest, root Cargo.toml and root LICENSE.txt only after archive-derived VCS verification. Add fixtures for direct MIT metadata, non-inherited workspace license metadata, source identity and safe repository paths. Independently verify source Git blob IDs, sizes and SHA-256 hashes in CI.

**Validation status:** P0.43 evidence scripts and workflow are in progress. Exact-head CI and artifact inspection are pending.

## 5. Evidence boundaries and disposition

P0.43 does not approve redistribution, resolve platform SDK-derived rights, or close any native payload notice questions. The single P0.17 slint-tokio / objc2-foundation 0.2.2 row remains OPEN pending exact archive and source evidence verification.

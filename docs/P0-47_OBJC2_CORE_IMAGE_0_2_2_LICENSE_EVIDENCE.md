# P0.47 objc2-core-image 0.2.2 Crate Archive and Pinned Source Evidence

## 1. Scope

P0.47 selects the next legacy `0.2.2` Appendix A row after `objc2-core-data`.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-core-image | 0.2.2 | 55260963a527c99f1819c4f8e3b47fe04f9650694ef348ffd2227e8196d34c80 | MIT | No |

The exact `0.2.2` lockfile row is present only in `poc/slint-tokio-windows/Cargo.lock`. `livekit-windows` has a separate `objc2-core-image 0.3.2` row with a different checksum and dependency set; it is explicitly outside this P0.47 scope. No Cargo manifest, lockfile, dependency declaration, SPDX expression, feature, or build configuration is changed.

## 2. Pinned upstream source identity

The source map points to repository `madsmtm/objc2`, tag `frameworks-0.2.2`, immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, package path `framework-crates/objc2-core-image`.

The pinned package manifest directly declares package `objc2-core-image` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and license `MIT`. The root workspace includes `framework-crates/*` and has no `[workspace.package]` license inheritance section. The pinned root `LICENSE.txt` contains the MIT grant and conditions.

Expected Git tree blob identities at the immutable source commit:
- Package manifest: `946d1cdf4551287bbe6d883c367bbd6008da9606`
- Root workspace manifest: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

These are pinned-source expectations. Archive-derived VCS metadata and captured source blob identities must be confirmed by the P0.47 CI artifact before they are described as verified.

## 3. Implementation and validation status

- Branch: `audit/p0-47-objc2-core-image-0-2-2-evidence`, based on P0.46 merge commit `66403fec26dcfd531fa27460d8c103c1654bb2cc`.
- Draft PR: [#64](https://github.com/armanpreet-singh/meowCord/pull/64), OPEN and unmerged; exact-head CI and artifact verification are pending.
- Added four package-specific PowerShell scripts for exact registry archive capture, archive fixture validation, archive-derived source capture, and source fixture validation.
- Added six dependency-inventory stages for archive capture/test/verification and pinned-source capture/test/verification, including branch/path filters and PowerShell syntax validation.
- The source exporter and fixture pin the exact Cargo.lock checksum, immutable source commit/path, direct MIT metadata, and no workspace license inheritance.
- Exact published archive checksum, archive-derived Cargo VCS identity, package archive candidate count, exact-head CI and artifact verification remain pending.

## 4. Review boundary

The package manifest's MIT expression and the upstream root license text are source-provenance evidence only. They do not establish completeness of notices in the published package, cover third-party SDK-derived materials, select a project license, or approve redistribution. Keep the P0.17 target row `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`, and preserve all 839 generated review queue records as OPEN until evidence and scope have been reviewed.

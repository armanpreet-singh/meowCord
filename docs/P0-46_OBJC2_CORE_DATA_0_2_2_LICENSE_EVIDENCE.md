# P0.46 objc2-core-data 0.2.2 Crate Archive and Pinned Source Evidence

## 1. Scope

P0.46 selects the next P0.17 Appendix A row after objc2-contacts.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-core-data | 0.2.2 | 617fbf49e071c178c0b24c080767db52958f716d9eabdf0890523aeae54773ef | MIT | No |

The exact lockfile row is present only in `poc/slint-tokio-windows/Cargo.lock`. This evidence task does not change Cargo manifests, lockfiles, dependency declarations, SPDX expressions, features, or build configuration.

## 2. Pinned upstream source identity

The published package source map points to repository `madsmtm/objc2`, tag `frameworks-0.2.2`, immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, package path `framework-crates/objc2-core-data`.

The pinned package manifest directly declares package `objc2-core-data` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and license `MIT`. The root workspace includes `framework-crates/*` and has no `[workspace.package]` license inheritance section. The pinned root `LICENSE.txt` contains the MIT grant and conditions.

Expected Git tree blob identities at the immutable source commit:
- Package manifest: `03337329e977867c8603cbffde45ce2c546c4d61`
- Root workspace manifest: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

These source-level facts do not establish which license/notice files are present in the published crate archive.

Expected Git tree IDs above are pinned reference identities. Their byte-for-byte confirmation from the archive-derived source collector and artifact remains an acceptance check, not yet claimed as passed.

## 3. Implementation and validation status

- Branch: `audit/p0-46-objc2-core-data-0-2-2-evidence`, based on P0.45 merge commit `6766acac24aa7d31d76f800fafd80cc2b5513e84`.
- Added `Export-Objc2CoreData022CrateArchiveEvidence.ps1` and `Test-Objc2CoreData022CrateArchiveEvidence.ps1`.
- Added `Export-Objc2CoreData022UpstreamSourceEvidence.ps1` and `Test-Objc2CoreData022UpstreamSourceEvidence.ps1`.
- Added six dependency-inventory stages for archive capture/test/verification and pinned-source capture/test/verification, with push/PR path filters and PowerShell syntax validation.
- The source exporter and its fixture pin the exact Cargo.lock SHA-256 and archive-derived immutable VCS path. The source records will compare retrieved files against Git tree blob identities.
- Exact archive checksum, archive-derived Cargo VCS commit/path, package-level license/notice candidate count, exact-head CI and artifact verification remain pending.

## 4. Review boundary

The package manifest's MIT expression and the upstream root license text are source-provenance evidence only. They do not establish completeness of notices in the published package, cover third-party SDK-derived materials, select a project license, or approve redistribution. Keep the P0.17 target row `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`, and preserve all queue rows as OPEN until the relevant evidence and scope have been reviewed.

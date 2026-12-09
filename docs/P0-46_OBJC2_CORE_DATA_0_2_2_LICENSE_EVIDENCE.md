# P0.46 objc2-core-data 0.2.2 Crate Archive and Pinned Source Evidence

## 1. Scope

P0.46 captured the single `slint-tokio / objc2-core-data 0.2.2` row in Appendix A.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-core-data | 0.2.2 | 617fbf49e071c178c0b24c080767db52958f716d9eabdf0890523aeae54773ef | MIT | No |

The exact lockfile row is present only in `poc/slint-tokio-windows/Cargo.lock`. The separate `livekit-windows / objc2-core-data 0.3.2` row is a different package version and was not included in this scope. No Cargo dependency, manifest, lockfile, SPDX expression, feature, or build configuration was changed.

## 2. Pinned upstream source identity

The published package source map identifies repository `madsmtm/objc2`, tag `frameworks-0.2.2`, immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-core-data`.

The pinned package manifest directly declares package `objc2-core-data` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and license `MIT`. The root workspace includes `framework-crates/*` and has no `[workspace.package]` license inheritance section. The pinned root `LICENSE.txt` contains the MIT grant and conditions.

The captured source files match these canonical Git tree blob SHA-1 identities:
- Package manifest: `03337329e977867c8603cbffde45ce2c546c4d61`
- Root workspace manifest: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

## 3. Capture and verification results

- PR [#63](https://github.com/armanpreet-singh/meowCord/pull/63) merged on 2026-12-09 at 05:51:10 UTC as `66403fec26dcfd531fa27460d8c103c1654bb2cc`.
- Exact PR-head dependency inventory [48237302805](https://github.com/armanpreet-singh/meowCord/actions/runs/48237302805) passed 125/125 steps. Exact-head LiveKit Windows [48237302729](https://github.com/armanpreet-singh/meowCord/actions/runs/48237302729) passed 31/31 steps.
- Exact PR-head artifact [16252304727](https://github.com/armanpreet-singh/meowCord/actions/runs/48237302805/artifacts/16252304727) is 8,964,211 bytes with digest `sha256:6e5e94f98d3b946da41786369419a677730ea1e9fc00dbbebef0f058591a20ca`. Independent inspection verified 36 compact manifests and 337 file entries with zero missing files or size/hash mismatches.
- The exact published archive is 30,575 bytes and matches the Cargo.lock SHA-256. Its 62 members are regular files; no symlinks or hardlinks were found, and no package-contained license/notice candidate was found. Embedded Cargo VCS provenance identifies commit `e282618be4c3a3b9542957e0c8540e9588472ce8` and path `framework-crates/objc2-core-data`.
- The package manifest, root workspace manifest, and root `LICENSE.txt` were captured from the immutable source commit. Their canonical Git blob SHA-1 identities were independently recomputed and confirmed as listed above.
- Post-merge main dependency inventory [48239173964](https://github.com/armanpreet-singh/meowCord/actions/runs/48239173964) passed 125/125 steps. Post-merge artifact [16254081801](https://github.com/armanpreet-singh/meowCord/actions/runs/48239173964/artifacts/16254081801) is 8,964,211 bytes with digest `sha256:7cb9446d521a6c15b6a5cb231ab42cc412977db08fbcbb1c498bb62a2be52c63`. Independent ZIP inspection verified all 36 compact manifests and 337 file entries with zero missing files or hash/size mismatches.
- The post-merge package-review queue contains 839 rows, all `OPEN`. The target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`, with `LicenseFileExists=False`, `CandidateEvidenceCount=0`, and `HasNativeBuildSignal=False`.

## 4. Review boundary and next action

The archive's lack of a package-level license/notice candidate does not negate the source-level MIT declaration, but the published-package evidence gap remains unresolved. No license option is selected; no redistribution approval or legal clearance is implied. Keep the P0.17 row OPEN until applicable notice scope and rights questions have been reviewed.

P0.47 continues with `slint-tokio / objc2-core-image 0.2.2`. See `docs/P0-47_OBJC2_CORE_IMAGE_0_2_2_LICENSE_EVIDENCE.md`.

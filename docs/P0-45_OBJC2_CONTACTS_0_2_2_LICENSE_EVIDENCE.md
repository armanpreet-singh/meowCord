# P0.45 objc2-contacts 0.2.2 Crate Archive and Pinned Source Evidence

## 1. Scope

P0.45 captured the next P0.17 Appendix A row after objc2-cloud-kit.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-contacts | 0.2.2 | a5ff520e9c33812fd374d8deecef01d4a840e7b41862d849513de77e44aa4889 | MIT | No |

The exact lockfile row is present only in `poc/slint-tokio-windows/Cargo.lock`. No Cargo manifest or lockfile, dependency declaration, SPDX expression, feature, or build configuration was changed.

## 2. Pinned upstream source identity

The archive-derived upstream identity is repository `madsmtm/objc2`, tag `frameworks-0.2.2`, immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, package path `framework-crates/objc2-contacts`.

The package manifest directly declares package `objc2-contacts` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and license `MIT`. The root workspace includes `framework-crates/*` and has no `[workspace.package]` license inheritance section. The pinned root `LICENSE.txt` contains the MIT grant and conditions.

## 3. Capture and verification results

- PR [#62](https://github.com/armanpreet-singh/meowCord/pull/62) merged on 2026-12-09 at 05:26:40 UTC as `6766acac24aa7d31d76f800fafd80cc2b5513e84`.
- Exact PR-head dependency inventory [48135864779](https://github.com/armanpreet-singh/meowCord/actions/runs/48135864779) passed 119/119 steps. Exact-head LiveKit Windows [48135864760](https://github.com/armanpreet-singh/meowCord/actions/runs/48135864760) passed 31/31 steps.
- Post-merge main dependency inventory [48236057203](https://github.com/armanpreet-singh/meowCord/actions/runs/48236057203) passed 119/119 steps.
- Post-merge artifact [16252505714](https://github.com/armanpreet-singh/meowCord/actions/runs/48236057203/artifacts/16252505714) is 8,918,032 bytes with digest `sha256:ac90e063c35c0e35d22c47d58f0fb7fcd678e3a0a01074e5ab63012758b36d3a`. Independent ZIP inspection verified 34 compact manifests and 325 file entries with zero missing files or size/hash mismatches.
- The exact published archive is 17,094 bytes and matches the Cargo.lock SHA-256. Its 37 members include the normalized/original package manifests and `.cargo_vcs_info.json`; no package-contained license/notice candidate was found. Embedded Cargo VCS provenance identifies commit `e282618be4c3a3b9542957e0c8540e9588472ce8` and path `framework-crates/objc2-contacts`.
- The package manifest, workspace `Cargo.toml`, and root `LICENSE.txt` were captured from the immutable source commit. Their canonical Git blob SHA-1 values matched: `a8a30e31a52efc4616337e39bb9a1251fb9a236f`, `101da673b2274b0824e2225bc2333c86a0c7da12`, and `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`, respectively. Independent artifact inspection recomputed and confirmed all three values.
- The generated review queue contains 839 rows, all `OPEN`. The target remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`, with `LicenseFileExists=False`, `CandidateEvidenceCount=0`, and no P0.17 native-build signal.

## 4. Review boundary and next action

The archive's lack of a package-level license/notice candidate does not negate the source-level MIT declaration, but it leaves the published-package evidence gap unresolved. No license option is selected; no redistribution approval or legal clearance is implied. Keep the P0.17 row OPEN until applicable notice scope and rights questions have been reviewed.

P0.46 continues with the next Appendix A row, `slint-tokio / objc2-core-data 0.2.2`. See `docs/P0-46_OBJC2_CORE_DATA_0_2_2_LICENSE_EVIDENCE.md`.

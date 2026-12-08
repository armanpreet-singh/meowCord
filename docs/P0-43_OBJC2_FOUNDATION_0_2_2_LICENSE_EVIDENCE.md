# P0.43 objc2-foundation 0.2.2 Crate Archive and Pinned Source Evidence

## 1. Scope

P0.43 targets the remaining P0.17 package-review row for objc2-foundation 0.2.2 in the slint-tokio Windows PoC.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| slint-tokio | objc2-foundation | 0.2.2 | 0ee638a5da3799329310ad4cfa62fbf045d5f56e3ef5ba4149e7452dcf89d5a8 | MIT | No |

No Cargo manifest or lockfile, dependency declaration, SPDX expression, feature or build configuration changed.

## 2. Exact published archive

The exact registry archive is `objc2-foundation-0.2.2.crate`. Its size is **249,330 bytes** and its SHA-256, `0ee638a5da3799329310ad4cfa62fbf045d5f56e3ef5ba4149e7452dcf89d5a8`, matches the single Slint Cargo.lock row exactly. The archive contains 233 tar members.

The embedded Cargo VCS provenance resolves to repository `madsmtm/objc2`, tag `frameworks-0.2.2`, immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-foundation`. The normalized package manifest confirms package name/version and direct SPDX expression MIT.

The published archive contains **zero license/notice candidates**. Two source files have a `copying.rs` basename, under `src/` and `src/tests/`; they are Rust source files, not license documents. The archive collector now excludes source-code extensions from filename-based license candidate discovery. Its fixture includes a real `LICENSE.txt` plus Rust `copying.rs` files and asserts that exactly the license text is captured. The real archive's candidate count is zero and its candidate path list is empty.

The archive evidence contains the published crate, normalized manifest, original manifest and Cargo VCS provenance. All **8 archive compact-manifest entries** passed independent byte-size and SHA-256 verification.

## 3. Pinned source and license evidence

At the immutable commit:

- `framework-crates/objc2-foundation/Cargo.toml` directly declares version 0.2.2, repository `https://github.com/madsmtm/objc2` and license MIT.
- Root `Cargo.toml` includes the framework-crate workspace membership but has no `[workspace.package]` inheritance block.
- Root `LICENSE.txt` contains the MIT grant and conditions.

The three captured source files were independently recomputed as Git blobs:

| Source path | Bytes | Git blob SHA-1 | SHA-256 |
|---|---:|---|---|
| `framework-crates/objc2-foundation/Cargo.toml` | 9,975 | `b67c0ca67f4efb3d3e094cdab42a9632a4c18438` | `c12fb6b79564b3fec289a1c72b17014be9c698126bfb65e26fc07084f712524b` |
| `Cargo.toml` | 960 | `101da673b2274b0824e2225bc2333c86a0c7da12` | `e0f008ec377283379326ea17e89a0eb77ab0f504b6bfc7d5c4d5819f44468e63` |
| `LICENSE.txt` | 1,066 | `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad` | `e353f37b12aefbb9f9b29490e837cfee05d9bda70804b3562839a3285c1df1e5` |

All **4 source compact-manifest entries** passed independent byte-size and SHA-256 verification. Each of the 3 source Git blob IDs was recomputed from the captured bytes and matched the upstream identity. The root LICENSE.txt is separate source evidence; it is not claimed to be packaged in the published crate.

## 4. Tests and workflow validation

The dependency-inventory workflow ran all 106 steps successfully on exact head `20c5ad247681df421ae308dd3547ae349ad6768b`:

- PR dependency inventory [48092115604](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115604): **106/106 passed**.
- All six P0.43 gates passed: exact archive capture, archive fixture, archive verification, pinned source capture, source fixture and pinned source verification.
- Artifact [16183041277](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115604/artifacts/16183041277), digest `sha256:424a5acd34cc4113f258b3134acd502738d590b51dbfb702a599858779835564`, size **8,845,173 bytes**, was downloaded and independently verified against GitHub's digest. Its ZIP contains 1,695 entries.
- The archive checksum, both compact manifests, all file sizes/SHA-256 hashes, all three pinned Git blob identities and the one-row Slint crosswalk were independently verified.

LiveKit Windows validation [48092115521](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115521) is still running. At the latest check it had passed 13/30 steps and was building the executable for the environment smoke test. No failure had been reported.

## 5. Evidence boundaries and disposition

The P0.17 row remains **P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN**, with zero candidate evidence. The artifact package-review queue contains 839 records, all OPEN. The package's direct MIT SPDX metadata and root MIT license source are retained as evidence, but root license text does not establish a license or notice file inside the published crate. No redistribution approval or legal clearance is implied.

PR [#59](https://github.com/armanpreet-singh/meowCord/pull/59) remains open as a draft and has not been merged.


## 6. Post-merge status and downstream reliability repair

PR [#59](https://github.com/armanpreet-singh/meowCord/pull/59) merged as `842d771aee21ea15492be366395876cbafe1e377`. Its exact-head inventory [48092115604](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115604) passed 106/106 steps, and LiveKit Windows [48092115521](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115521) completed successfully.

The first post-merge inventory [48099727706](https://github.com/armanpreet-singh/meowCord/actions/runs/48099727706) failed before reaching the P0.43 stages because the earlier P0.40 collector exceeded the unauthenticated GitHub Contents API rate limit. PR [#60](https://github.com/armanpreet-singh/meowCord/pull/60) corrected that collector to use immutable Git transport/tree verification and merged as `1e0dc085aa66c73e11ddaacf64f1b2b5402767af`. The post-merge main inventory [48117895314](https://github.com/armanpreet-singh/meowCord/actions/runs/48117895314) passed all 106 steps. Its artifact [16194232632](https://github.com/armanpreet-singh/meowCord/actions/runs/48117895314/artifacts/16194232632) was independently checked against GitHub's digest and all 301 compact-manifest file entries; all P0.43 archive/source checks and Git blob identities are included in that successful full inventory run.

P0.43's published crate still has zero license/notice candidates. Its package row remains **P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN**. The pinned root MIT source text remains separate from archive-contained notice evidence. All 839 package-review queue records remain OPEN. No redistribution approval or legal clearance is implied.

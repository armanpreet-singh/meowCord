# meowCord Roadmap

**Last reviewed:** 2026-12-11
**Last completed merged task:** P0.68 `livekit-windows / objc2-user-notifications 0.3.2`, merged through PR [#81](https://github.com/armanpreet-singh/meowCord/pull/81) as `eccf0bf7139df15b7ed89320d52628543a5d10c9`. PR-head inventory [48645053141](https://github.com/armanpreet-singh/meowCord/actions/runs/48645053141) passed 245/245, LiveKit Windows [48645053221](https://github.com/armanpreet-singh/meowCord/actions/runs/48645053221) passed 31/31, and post-merge main inventory [48647464241](https://github.com/armanpreet-singh/meowCord/actions/runs/48647464241) passed 245/245.
**Latest implementation task:** P0.69 `slint-tokio / objc2-metal 0.3.2`, selected from the remaining P0.17 Appendix A rows. Four package-specific scripts and six inventory gates are staged on `audit/p0-69-objc2-metal-0-3-2-evidence-mainline`; exact-head CI is pending.
**Active PR:** None for P0.69 yet. P0.68 PR #81 is merged.
**Current branch:** `audit/p0-69-objc2-metal-0-3-2-evidence-mainline`, based on `main` at `eccf0bf7139df15b7ed89320d52628543a5d10c9`.



## P0.69: objc2-metal 0.3.2 archive and source evidence

- **Status:** Implementation staged on `audit/p0-69-objc2-metal-0-3-2-evidence-mainline`, based on merged main head `eccf0bf7139df15b7ed89320d52628543a5d10c9`; exact-head CI pending.
- **Selected row:** the single `slint-tokio` P0.17 record for `objc2-metal 0.3.2`, Cargo.lock SHA-256 `a0125f776a10d00af4152d74616409f0d4a2053a6f57fa5b7d6aa2854ac04794`. The distinct Slint `objc2-metal 0.2.2` identity was captured by P0.50 and is excluded.
- **SPDX / native signal:** `Zlib OR Apache-2.0 OR MIT`, inherited through workspace metadata; no P0.17 native-build signal is recorded.
- **Archive candidate:** the published crate contains zero license/notice candidates. The positive fixture contains a synthetic `LICENSE-APACHE` candidate to test detection and verifies Rust source files such as `copying.rs` are not misclassified.
- **Pinned upstream:** `madsmtm/objc2` commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-metal`.
- **Source Git blobs:** package `595142580c7bb7712a196bf45e55ec456a52454d`; workspace `2ebd2c878fc38565ec58ee7593352319344d3c37`; root LICENSE `540ae4c81adb5f64a9f61e222b688880da24300e`.
- **Implementation:** four package-specific PowerShell archive/source exporters and fixtures, six Windows workflow gates and syntax parsing for all four scripts. No Cargo manifest, lockfile or runtime source changed.
- **Queue:** selected P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN; all 839 package-review rows remain OPEN.
- **Evidence:** `docs/P0-69_OBJC2_METAL_0_3_2_LICENSE_EVIDENCE.md`.
- **Next:** run exact-head inventory and independently audit the artifact, then open a PR against `main`.

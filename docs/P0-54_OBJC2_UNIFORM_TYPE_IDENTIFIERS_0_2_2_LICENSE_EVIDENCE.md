# P0.54 objc2-uniform-type-identifiers 0.2.2 License Evidence

## 1. Exact dependency identity

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-uniform-type-identifiers` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `44fa5f9748dbfe1ca6c0b79ad20725a11eca7c2218bceb4b005cb1be26273bfe` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No signal recorded |

The target is the single Slint project lockfile row. No other package version or project lock identity is included in this scope.

No Cargo manifest/lockfile, dependency, feature, SPDX expression, build configuration, or application source is changed.

## 2. Immutable upstream source pin

The package identifies `madsmtm/objc2`, pinned to commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-uniform-type-identifiers`.

| Source | Expected Git blob SHA-1 |
|---|---|
| Package `Cargo.toml` | `fc88916c532fa31a4f187165a75512f53de341fa` |
| Workspace root `Cargo.toml` | `101da673b2274b0824e2225bc2333c86a0c7da12` |
| Root `LICENSE.txt` | `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad` |

The pinned package manifest directly declares version 0.2.2, repository and MIT. The root workspace includes `framework-crates/*` but contains no inherited package-license metadata. These are source-provenance facts, not a redistribution determination.

## 3. Implementation

Four package-specific PowerShell scripts implement exact registry archive capture, archive fixture validation, immutable Git source capture and source fixture validation. The Windows dependency-inventory workflow adds syntax checks and six archive/source capture, fixture and verification stages.

The implementation must validate the published archive against the Slint Cargo.lock SHA-256, verify embedded Cargo VCS commit/path, capture the package manifest/workspace manifest/root LICENSE, and compare all three captured files against the pinned Git blob identities.

## 4. Verification status

**Windows CI and independent artifact verification pending.** Do not mark P0.54 complete until the exact-head workflow passes and the uploaded ZIP, archive/source manifests and pinned Git blob identities have been independently inspected.

The P0.17 target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. No license clearance or redistribution approval is implied.

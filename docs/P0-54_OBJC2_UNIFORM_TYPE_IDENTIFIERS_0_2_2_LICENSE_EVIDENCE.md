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

**Verified complete on the implementation commit.** P0.54 implementation commit `d1692bfd6391989922424d79fe725d390f01e375` added the four package-specific PowerShell scripts and six Windows workflow gates. Exact-head Windows run [48273407901](https://github.com/armanpreet-singh/meowCord/actions/runs/48273407901) passed all 172/172 steps, including archive capture/fixture/verification, pinned-source capture/fixture/verification, SPDX validation, native-build footprint validation and package-review queue tests. Artifact [16268209367](https://github.com/armanpreet-singh/meowCord/actions/runs/48273407901/artifacts/16268209367) is 9,540,401 bytes with digest `sha256:b677eeb8cee71b263fef7760cf0f8d5c79ecfe1ede6108d8a5836f12f98a233f`; the downloaded ZIP digest matched and ZIP integrity validation passed. The 6,017-byte crate matched the Cargo.lock SHA-256 and contained 13 regular archive members, zero non-regular members and zero package license/notice candidates. Its embedded Cargo VCS metadata matched commit `e282618be4c3a3b9542957e0c8540e9588472ce8` and path `framework-crates/objc2-uniform-type-identifiers`. All 8 archive and 4 source manifest entries matched size/SHA-256; all three pinned source Git blob IDs matched. The 839-row package-review queue remains 839/839 OPEN; the target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN, with zero candidates and no native-build signal. No license clearance or redistribution approval is implied.

The P0.17 target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. No license clearance or redistribution approval is implied.

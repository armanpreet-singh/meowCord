# P0.65 objc2-core-location 0.3.2 archive and workspace-license evidence

**Status:** Implementation complete on `audit/p0-65-objc2-core-location-0-3-2-evidence`. Exact-head Windows CI and independent artifact audit passed. PR not yet opened.

## Selected dependency identity

P0.65 captures the single `livekit-windows` P0.17 standard-SPDX row for `objc2-core-location 0.3.2`. The distinct `slint-tokio / objc2-core-location 0.2.2` identity was already captured by P0.48 and is excluded.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `ca347214e24bc973fc025fd0d36ebb179ff30536ed1f80252706db19ee452009` |

The license expression is `Zlib OR Apache-2.0 OR MIT`, inherited from the upstream workspace. P0.17 records no native-build signal for this row.

## Pinned upstream and license scope

- Repository: `madsmtm/objc2`.
- Immutable source commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, resolved from the `frameworks-0.3.2` release source. The annotated tag is not claimed to be cryptographically signed.
- Package path: `framework-crates/objc2-core-location`.
- Package manifest Git blob: `62ab78962816aeeeee8d8729846516c3330858f7`.
- Workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package inherits version, repository and SPDX license from workspace metadata. It does not inherit the workspace `license-file = "LICENSE.md"` default.
- The root license includes the all-other-crates Zlib/Apache-2.0/MIT tri-license group and the unresolved Apple SDK/Xcode-derived-works caveat.

These are provenance facts, not legal advice, license compatibility clearance or redistribution approval.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Objc2CoreLocation032CrateArchiveEvidence.ps1`
- `Test-Objc2CoreLocation032CrateArchiveEvidence.ps1`
- `Export-Objc2CoreLocation032WorkspaceSourceEvidence.ps1`
- `Test-Objc2CoreLocation032WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source/license verification. The workflow also parses all four scripts.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Verified CI

Exact-head Dependency License Inventory [run 48580234341](https://github.com/armanpreet-singh/meowCord/actions/runs/48580234341) passed the full 225-step inventory on tested implementation commit `9be0def6fc4086d7c1598862cb08541289039804`. All six P0.65 gates passed. SPDX validation, source-license integrity, native build-footprint validation and the 839-row package-review queue test also passed.

## Artifact audit

GitHub artifact [16422233110](https://github.com/armanpreet-singh/meowCord/actions/runs/48580234341/artifacts/16422233110) is 10,224,275 bytes with SHA-256 `4a1b4ec8656f3d3610148f94579c838db71b2b8868baa54a0b4c99bd54e2db1b`.

Independent inspection confirmed:
- Downloaded artifact digest matched GitHub.
- ZIP integrity passed across 1,996 entries.
- All 70 embedded manifests and all 542 file entries passed size and SHA-256 checks.
- The published `.crate` archive is 17,032 bytes and matches the LiveKit Cargo.lock SHA-256 exactly.
- The crate contains 37 regular files, zero non-regular entries, zero unsafe paths and zero license/notice candidates.
- The exact project crosswalk contains one `livekit-windows` row.
- All three source Git blob IDs match their pinned upstream identities.

## Disposition

- Selected P0.17 target remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not clear any license or authorize redistribution.
- Slint distribution licensing and the Apple SDK/Xcode-derived-works question remain unresolved.

## Next action

Open a pull request against `main`, run the exact PR-head checks, then wait for repository-owner authorization before any merge.

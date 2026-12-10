# P0.66 objc2-quartz-core 0.3.2 archive and workspace-license evidence

**Status:** Merged through PR [#79](https://github.com/armanpreet-singh/meowCord/pull/79) as `405d6fe7911367cc89b0592a7d9fa6d8ca233f8c`. Exact PR-head Dependency License Inventory and LiveKit Windows validation both passed.

## Selected dependency identity

P0.66 captures both P0.17 standard-SPDX rows for `objc2-quartz-core 0.3.2`, one in each Windows PoC lockfile. The two rows share the same Cargo registry checksum.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `96c1358452b371bf9f104e21ec536d37a650eb10f7ee379fff67d2e08d537f1f` |
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `96c1358452b371bf9f104e21ec536d37a650eb10f7ee379fff67d2e08d537f1f` |

The license expression is `Zlib OR Apache-2.0 OR MIT`, inherited through workspace metadata. P0.17 records no native-build signal for this row. The separate `objc2-quartz-core 0.2.2` Slint row was covered by P0.51 and is not conflated with this 0.3.2 identity.

## Pinned upstream and license scope

- Repository: `madsmtm/objc2`.
- Immutable source commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, resolved from the `frameworks-0.3.2` release source. The annotated tag is not claimed to be cryptographically signed.
- Package path: `framework-crates/objc2-quartz-core`.
- Package manifest Git blob: `b00cdfe2806d5ff8c2e4975544ee7da37747c869`.
- Workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package inherits version, repository and SPDX license through `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. It does not inherit the workspace `license-file = "LICENSE.md"` default.
- Root `LICENSE.md` places Quartz Core in the all-other-crates Zlib/Apache-2.0/MIT group and retains the Apple SDK/Xcode-derived-works caveat.

These are provenance facts, not legal advice, license compatibility clearance or redistribution approval.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Objc2QuartzCore032CrateArchiveEvidence.ps1`
- `Test-Objc2QuartzCore032CrateArchiveEvidence.ps1`
- `Export-Objc2QuartzCore032WorkspaceSourceEvidence.ps1`
- `Test-Objc2QuartzCore032WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source/license verification. The workflow syntax-parses all four scripts.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Verified CI

Exact-head Dependency License Inventory [run 48584413910](https://github.com/armanpreet-singh/meowCord/actions/runs/48584413910) passed all 231 inventory steps on `488edd8322db170f7d5f96bd65ba92fdbb2e9357`. All six P0.66-specific gates passed, as did the inherited P0.65 gates, SPDX validation, source-license integrity, native build-footprint validation and the 839-row package-review queue test.

## Artifact audit

GitHub artifact [16422713636](https://github.com/armanpreet-singh/meowCord/actions/runs/48584413910/artifacts/16422713636) is 10,273,458 bytes with SHA-256 `df64d5e407f5349f68ea494bbe13e7e4d6f3fed0fe3d77127e43655a8723b9e2`.

Independent inspection confirmed:
- Downloaded artifact digest matched GitHub.
- ZIP integrity passed.
- All 72 embedded manifests and all 554 file entries passed independent size and SHA-256 checks.
- The published `.crate` archive is 30,036 bytes and matches both Cargo.lock checksums exactly.
- The crate contains 38 regular files, zero non-regular entries, zero unsafe paths and zero license/notice candidates.
- The project crosswalk contains exactly one row per project, with one shared package checksum.
- All three source Git blob IDs match their pinned upstream identities.

## Disposition

- Both selected P0.17 target rows remain `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not clear any license or authorize redistribution.
- Slint distribution licensing and the Apple SDK/Xcode-derived-works question remain unresolved.

## Merge and validation

PR [#79](https://github.com/armanpreet-singh/meowCord/pull/79) merged as `405d6fe7911367cc89b0592a7d9fa6d8ca233f8c`. Post-merge main inventory [48642805295](https://github.com/armanpreet-singh/meowCord/actions/runs/48642805295) passed 233/233.

## Next action

P0.67 `objc2-ui-kit 0.3.2` is proposed separately in PR #80 against main.


## Exact PR-head validation

PR-head Dependency License Inventory [48640302122](https://github.com/armanpreet-singh/meowCord/actions/runs/48640302122) completed successfully with 233/233 workflow steps passing. All six P0.66 gates and the inherited P0.65 gates passed, as did SPDX, source-license integrity, native-build-footprint validation and the 839-row package-review queue test.

Artifact [16452573610](https://github.com/armanpreet-singh/meowCord/actions/runs/48640302122/artifacts/16452573610) is 10,273,458 bytes with SHA-256 `791129d36df3a44d425d0f7e10a60d455ef68c755d41618060cabe43d685d34f`. Independent inspection confirmed:
- Downloaded artifact digest matched GitHub.
- ZIP integrity passed across 2,011 entries.
- All 72 embedded manifests and all 554 file entries passed size and SHA-256 checks.
- No missing, unsafe or mismatched manifest paths were found.
- The 30,036-byte crate matched both Cargo.lock rows, contained 38 regular entries, zero non-regular entries, zero unsafe paths and zero license/notice candidates.

PR-head LiveKit Windows run [48640302153](https://github.com/armanpreet-singh/meowCord/actions/runs/48640302153) passed all 31/31 steps, including release link and WebRTC provenance evidence. MergeGuard [48640302087](https://github.com/armanpreet-singh/meowCord/actions/runs/48640302087) succeeded. PR #79 merged to main as `405d6fe7911367cc89b0592a7d9fa6d8ca233f8c`; post-merge main Dependency License Inventory [48642805295](https://github.com/armanpreet-singh/meowCord/actions/runs/48642805295) passed 233/233.

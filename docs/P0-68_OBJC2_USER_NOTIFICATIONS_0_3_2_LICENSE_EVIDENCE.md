# P0.68 objc2-user-notifications 0.3.2 archive and workspace-license evidence

**Status:** Merged through PR [#81](https://github.com/armanpreet-singh/meowCord/pull/81) as `eccf0bf7139df15b7ed89320d52628543a5d10c9`. Exact-head inventory, PR-head inventory, LiveKit Windows and post-merge main inventory all passed.

## Selected dependency identity

P0.68 captures the single P0.17 standard-SPDX row for `livekit-windows / objc2-user-notifications 0.3.2`.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `9df9128cbbfef73cda168416ccf7f837b62737d748333bfe9ab71c245d76613e` |

The SPDX expression is `Zlib OR Apache-2.0 OR MIT`, inherited through workspace metadata. P0.17 records no native-build signal for this row. The distinct `slint-tokio / objc2-user-notifications 0.2.2` identity was handled by P0.55 and is not conflated with the 0.3.2 LiveKit record.

## Pinned upstream and license scope

- Repository: `madsmtm/objc2`.
- Immutable source commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, resolved from the `frameworks-0.3.2` release source. The annotated tag is not claimed to be cryptographically signed.
- Package path: `framework-crates/objc2-user-notifications`.
- Package manifest Git blob: `2b511a77a5a411ed2bb57ffbad60f27c893aad7f`.
- Workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package inherits version, repository and SPDX license through `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. It does not inherit the workspace `license-file = "LICENSE.md"` default.
- Root `LICENSE.md` places User Notifications in the all-other-crates Zlib/Apache-2.0/MIT group and retains the Apple SDK/Xcode-derived-works caveat.

These are provenance facts, not legal advice, license compatibility clearance or redistribution approval.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Objc2UserNotifications032CrateArchiveEvidence.ps1`
- `Test-Objc2UserNotifications032CrateArchiveEvidence.ps1`
- `Export-Objc2UserNotifications032WorkspaceSourceEvidence.ps1`
- `Test-Objc2UserNotifications032WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source/license verification. The workflow syntax-parses all four scripts.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Verified CI

Exact-head Dependency License Inventory [run 48643123729](https://github.com/armanpreet-singh/meowCord/actions/runs/48643123729) passed all 245 workflow steps. All six P0.68 gates passed, as did inherited P0.65, P0.66 and P0.67 gates, SPDX validation, source-license integrity, native build-footprint validation and the 839-row package-review queue test.

## Artifact audit

GitHub artifact [16454336796](https://github.com/armanpreet-singh/meowCord/actions/runs/48643123729/artifacts/16454336796) is 10,893,565 bytes with SHA-256 `4c95d9aacfc0c339ec224152c152d4f9008a124e14263acaa5a47fb721dad831`.

Independent inspection confirmed:
- Downloaded artifact digest matched GitHub.
- ZIP integrity passed across 2,041 entries.
- All 76 embedded manifests and all 578 file entries passed independent size and SHA-256 checks.
- The published `.crate` archive is 12,257 bytes and matches the LiveKit Cargo.lock checksum exactly.
- The crate contains 24 regular files, zero non-regular entries, zero unsafe paths and zero license/notice candidates.
- The archive VCS commit/path and all three pinned source Git blob IDs matched.

## Disposition

- The selected P0.17 target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not clear any license or authorize redistribution.
- Slint distribution licensing and the Apple SDK/Xcode-derived-works question remain unresolved.

## Next action

P0.69 `objc2-metal 0.3.2` is the next selected package on the new mainline branch.


## PR and post-merge validation

P0.68 PR [#81](https://github.com/armanpreet-singh/meowCord/pull/81) merged to `main` as `eccf0bf7139df15b7ed89320d52628543a5d10c9`.

- PR-head Dependency License Inventory [48645053141](https://github.com/armanpreet-singh/meowCord/actions/runs/48645053141) passed 245/245.
- PR-head LiveKit Windows [48645053221](https://github.com/armanpreet-singh/meowCord/actions/runs/48645053221) passed 31/31.
- MergeGuard [48645053061](https://github.com/armanpreet-singh/meowCord/actions/runs/48645053061) succeeded.
- Post-merge main Dependency License Inventory [48647464241](https://github.com/armanpreet-singh/meowCord/actions/runs/48647464241) passed 245/245.


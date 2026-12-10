# P0.62 objc2-cloud-kit 0.3.2 archive and source evidence

**Status:** Archive/source capture, exact-head Windows validation and independent artifact audit complete on `audit/p0-62-objc2-cloud-kit-0-3-2-evidence`. Ready for PR review against `main`.

## Selected dependency identity

P0.62 captures the remaining `livekit-windows` P0.17 standard-SPDX row for `objc2-cloud-kit 0.3.2`. The separate `slint-tokio / objc2-cloud-kit 0.2.2` row was captured by P0.44 and is deliberately excluded.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `73ad74d880bb43877038da939b7427bba67e9dd42004a18b809ba7d87cee241c` |

The selected row declares `Zlib OR Apache-2.0 OR MIT` and has no P0.17 native-build signal recorded. The registry archive matches this exact checksum. The unrelated Slint 0.2.2 row is not counted as a second 0.3.2 crosswalk row.

## License and source provenance

- Crate: `objc2-cloud-kit`, version `0.3.2`.
- Published manifest SPDX expression: `Zlib OR Apache-2.0 OR MIT`.
- Upstream repository: `madsmtm/objc2`.
- Immutable upstream commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`.
- Package path: `framework-crates/objc2-cloud-kit`.
- The package manifest inherits version, repository and license from workspace metadata.
- The pinned root workspace provides version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and workspace `license-file = "LICENSE.md"`.
- The package does not inherit the workspace `license-file` default.
- Root `LICENSE.md` places CloudKit in the all-other-crates trio-license group and preserves the Apple SDK/Xcode-derived-works caveat.

This source evidence is not legal clearance or redistribution approval.

## Implementation

Four package-specific PowerShell scripts and six dependency-inventory CI stages were added for:

1. Exact registry archive capture.
2. Archive exporter fixture validation.
3. Archive, lock checksum, package identity and single-project crosswalk verification.
4. Archive-derived pinned package/workspace/license source capture.
5. Pinned-source exporter fixture validation.
6. Source Git blob, SHA-256, size and license-scope verification.

The archive exporter reads both committed lockfiles but selects only the exact 0.3.2 package row from `livekit-windows`. It ignores the distinct Slint 0.2.2 record and fails closed if the LiveKit checksum is different.

## Verification results

- Exact-head Dependency license inventory run [48497375834](https://github.com/armanpreet-singh/meowCord/actions/runs/48497375834) completed successfully: **221/221 steps**, zero failures, on head `2f57c9ffa696e5f3d97b6640c7f7446500e49297`.
- The four PowerShell scripts passed syntax parsing; all six P0.62 archive/source capture, fixture and verification stages passed.
- SPDX validation, captured source-license verification, native-build footprint validation, queue generation and queue tests passed.
- Artifact [16378481276](https://github.com/armanpreet-singh/meowCord/actions/runs/48497375834/artifacts/16378481276): 10,161,922 bytes; GitHub SHA-256 `b615a726c97f71a3f4e2947603561a1ba0200fa627de7eb10f70dcb005400edb`. The downloaded ZIP's SHA-256 independently matched this digest, and `unzip -t` passed.
- Across the artifact, **68 manifests and 530 file entries** were checked. All 530 files existed, all sizes and SHA-256 hashes matched, with zero missing, unsafe-path or mismatched entries.
- The `.crate` archive is 68,818 bytes and has SHA-256 `73ad74d880bb43877038da939b7427bba67e9dd42004a18b809ba7d87cee241c`, matching the LiveKit Cargo.lock row.
- The archive contains 61 regular entries, zero non-regular entries and zero package license/notice candidates. Embedded Cargo VCS metadata matches commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, path `framework-crates/objc2-cloud-kit`.
- All three pinned upstream Git blob identities matched: package manifest `3050a2cce3d8a877ede29a6528457f7157285546`, workspace manifest `2ebd2c878fc38565ec58ee7593352319344d3c37`, and root license `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The resulting 839-row package review queue keeps the selected LiveKit package at **P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN**. All 839 review rows remain OPEN.
- No Cargo manifest, Cargo.lock, dependency version, runtime code or product build configuration changed.
- Evidence capture does not establish license clearance or redistribution approval; Apple SDK/Xcode-derived-work questions remain unresolved.

## Next action

Open the P0.62 evidence branch as a pull request against `main`, then validate the exact PR head. MergeGuard still requires repository-owner authorization for the exact current full head SHA.

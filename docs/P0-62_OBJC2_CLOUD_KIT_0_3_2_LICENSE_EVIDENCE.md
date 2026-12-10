# P0.62 objc2-cloud-kit 0.3.2 archive and source evidence

**Status:** Complete and merged through PR [#73](https://github.com/armanpreet-singh/meowCord/pull/73) as `851bc3de1b515d510a8cedcb73b9b059a5a08161`.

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

- Implementation-head Dependency license inventory [48497375834](https://github.com/armanpreet-singh/meowCord/actions/runs/48497375834) passed **221/221 steps** on `2f57c9ffa696e5f3d97b6640c7f7446500e49297`.
- Exact PR-head Dependency license inventory [48498848737](https://github.com/armanpreet-singh/meowCord/actions/runs/48498848737) passed **221/221 steps** on `3be520a9fe49e383c84e0b130cc176d3bda5fcd0`; LiveKit Windows Audio PoC [48498848771](https://github.com/armanpreet-singh/meowCord/actions/runs/48498848771) passed **31/31 steps**.
- PR #73 merged on 2026-12-10 at 08:36:23 UTC as `851bc3de1b515d510a8cedcb73b9b059a5a08161`.
- Post-merge `main` Dependency license inventory [48506198827](https://github.com/armanpreet-singh/meowCord/actions/runs/48506198827) passed **221/221 steps**. Its artifact [16384565928](https://github.com/armanpreet-singh/meowCord/actions/runs/48506198827/artifacts/16384565928) is 10,161,922 bytes, GitHub-reported digest `sha256:9fb037404c5440b79a6edc7ad8800fe3b751ad59ad5ca01b35d48f63cb450a6d`; that post-merge artifact was not independently re-audited.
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

P0.62 is integrated. Continue with P0.63, the separate `livekit-windows / objc2-core-data 0.3.2` P0.17 row. The `slint-tokio / objc2-core-data 0.2.2` row was separately captured by P0.46.

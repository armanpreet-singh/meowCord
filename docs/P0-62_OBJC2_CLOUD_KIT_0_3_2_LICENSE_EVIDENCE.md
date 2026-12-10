# P0.62 objc2-cloud-kit 0.3.2 archive and source evidence

**Status:** Implementation in progress on branch `audit/p0-62-objc2-cloud-kit-0-3-2-evidence`.

## Selected dependency identity

P0.62 captures the remaining `livekit-windows` P0.17 standard-SPDX row for `objc2-cloud-kit 0.3.2`. The separate `slint-tokio / objc2-cloud-kit 0.2.2` row was captured by P0.44 and is deliberately excluded.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `73ad74d880bb43877038da939b7427bba67e9dd42004a18b809ba7d87cee241c` |

The selected row declares `Zlib OR Apache-2.0 OR MIT` and has no P0.17 native-build signal recorded. The registry archive must match this exact checksum. The unrelated Slint 0.2.2 package must not be counted as a second 0.3.2 crosswalk row.

## License and source provenance

- Crate: `objc2-cloud-kit`, version `0.3.2`.
- Published manifest SPDX expression: `Zlib OR Apache-2.0 OR MIT`.
- Upstream repository: `madsmtm/objc2`.
- Immutable upstream commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`.
- Package path: `framework-crates/objc2-cloud-kit`.
- The package manifest inherits version, repository and license from workspace metadata.
- The pinned root workspace provides version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and workspace `license-file = LICENSE.md`.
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

## Verification state

- Exact-head Windows dependency inventory: pending.
- PowerShell syntax and fixture validation: pending.
- Exact archive checksum, embedded Cargo VCS metadata and archive entry-type inventory: pending Windows run.
- Pinned upstream Git blob verification: pending Windows run.
- The P0.17 `livekit-windows / objc2-cloud-kit 0.3.2` row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.
- All 839 package-review rows remain OPEN.
- No Cargo manifest or lockfile was changed.

## Exact next action

Run the P0.62 Windows dependency-license inventory workflow. Fix any failed syntax, fixture or evidence gate. Independently inspect the resulting artifact ZIP and every size/SHA-256 manifest entry before recording measured archive/source metrics. Keep the P0.17 row OPEN unless a separate evidence review justifies a disposition change.

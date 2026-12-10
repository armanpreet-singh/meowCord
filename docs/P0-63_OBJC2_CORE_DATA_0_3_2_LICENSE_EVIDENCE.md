# P0.63 objc2-core-data 0.3.2 archive and source evidence

**Status:** Implementation in progress on branch `audit/p0-63-objc2-core-data-0-3-2-evidence`. The initial 221/221 CI pass was followed by an independent artifact audit that caught a stale CloudKit-specific classification enum in the Core Data source record. The enum and workflow assertion have been corrected; the full Windows run is being repeated on the corrected head.

## Selected dependency identity

P0.63 captures the single `livekit-windows` P0.17 standard-SPDX row for `objc2-core-data 0.3.2`. The separate `slint-tokio / objc2-core-data 0.2.2` row was captured in P0.46 and is not part of this task.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `0b402a653efbb5e82ce4df10683b6b28027616a2715e90009947d50b8dd298fa` |

The selected row declares `Zlib OR Apache-2.0 OR MIT`; Appendix A records no P0.17 native-build signal for this row. The archive exporter must reconcile exactly this one row. The separate Slint 0.2.2 / MIT row must not be included as a second 0.3.2 record.

## License and source provenance

- Crate: `objc2-core-data`, version `0.3.2`.
- Published manifest SPDX expression: `Zlib OR Apache-2.0 OR MIT`.
- Upstream repository: `madsmtm/objc2`.
- Upstream tag: `frameworks-0.3.2`, resolving to immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`.
- GitHub reports the annotated tag as unsigned. The evidence pins the resolved commit SHA and does not claim signature verification.
- Package path: `framework-crates/objc2-core-data`.
- Package manifest Git blob: `5339dcdb3fea8eb2d540ddae2bbc8a2690a87ee5`.
- Root workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package manifest inherits version, repository and license from workspace metadata.
- The pinned root workspace provides version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and workspace `license-file = "LICENSE.md"`.
- The package does not inherit the workspace `license-file` default.
- Root `LICENSE.md` places Core Data in the all-other-crates trio-license group and preserves the Apple SDK/Xcode-derived-works caveat.

This source evidence is not legal clearance or redistribution approval.

## Implementation

Four package-specific PowerShell scripts and six dependency-inventory CI stages are being added for:

1. Exact registry archive capture.
2. Archive exporter fixture validation.
3. Archive, lock checksum, package identity and single-project crosswalk verification.
4. Archive-derived pinned package/workspace/license source capture.
5. Pinned-source exporter fixture validation.
6. Source Git blob, SHA-256, size and license-scope verification.

The archive exporter reads both committed lockfiles but selects only the exact 0.3.2 package row from `livekit-windows`. It ignores the distinct Slint 0.2.2 row and fails closed if the LiveKit checksum is different.

## Verification state

- Initial Windows dependency inventory [48546315535](https://github.com/armanpreet-singh/meowCord/actions/runs/48546315535) passed 221/221 on `1e6c3dbf0e88e7d56027ef8fadf658907f8bea4b`; independent artifact review found and isolated the stale `VERSIONED_CLOUD_KIT` evidence-kind label, now corrected in source exporter, fixture and workflow assertion. Corrected-head CI is pending.
- Initial PowerShell syntax and fixture validation passed; the corrected source-enum assertion must pass on the rerun.
- Initial artifact audit: ZIP SHA-256 matched GitHub (`0389a1b84d8ef1e99e85232c58e7d54fa883b49307745c34fe02ffd0ef9119b5`), ZIP integrity passed, and all 68 manifests / 530 file entries matched. The 39,186-byte crate matched the lockfile checksum; 65 regular members, zero non-regular members and zero license/notice candidates. Re-audit the corrected-run artifact after rerun.
- Initial pinned source checks matched all three source Git blob IDs; verify them again against the corrected-run artifact.
- The P0.17 `livekit-windows / objc2-core-data 0.3.2` row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.
- All 839 package-review rows remain OPEN.
- No Cargo manifest or lockfile was changed.

## Exact next action

Run the P0.63 Windows dependency-license inventory workflow. Fix any failed syntax, fixture or evidence gate. Independently inspect the resulting artifact ZIP and every size/SHA-256 manifest entry before recording measured archive/source metrics. Keep the P0.17 row OPEN unless a separate evidence review justifies a disposition change.

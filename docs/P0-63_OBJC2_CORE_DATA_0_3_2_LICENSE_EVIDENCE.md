# P0.63 objc2-core-data 0.3.2 archive and source evidence

**Status:** Complete and merged through PR [#75](https://github.com/armanpreet-singh/meowCord/pull/75) as `fcd35ed0d87a3ed33eee19aff288ee8fd9c24c12`. Final documentation PR [#76](https://github.com/armanpreet-singh/meowCord/pull/76) merged as `b5ddc261b02bc57dbb3d01731ff70dd14491c12`.

## Selected dependency identity

P0.63 captures the single `livekit-windows` P0.17 standard-SPDX row for `objc2-core-data 0.3.2`. The separate `slint-tokio / objc2-core-data 0.2.2` row was captured in P0.46 and is not part of this task.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `0b402a653efbb5e82ce4df10683b6b28027616a2715e90009947d50b8dd298fa` |

The selected row declares `Zlib OR Apache-2.0 OR MIT`; Appendix A records no P0.17 native-build signal for this row. The archive exporter reconciles exactly one LiveKit row. The distinct Slint 0.2.2 / MIT row is not counted as a second 0.3.2 record.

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

Four package-specific PowerShell scripts and six dependency-inventory CI stages were added for:

1. Exact registry archive capture.
2. Archive exporter fixture validation.
3. Archive, lock checksum, package identity and single-project crosswalk verification.
4. Archive-derived pinned package/workspace/license source capture.
5. Pinned-source exporter fixture validation.
6. Source Git blob, SHA-256, size and license-scope verification.

The archive exporter reads both committed lockfiles but selects only the exact 0.3.2 package row from `livekit-windows`. It ignores the distinct Slint 0.2.2 row and fails closed if the LiveKit checksum is different.

## Verification results

- The first implementation run [48546315535](https://github.com/armanpreet-singh/meowCord/actions/runs/48546315535) passed 221/221, but independent artifact review found the source CSV still carried a CloudKit-specific `LicenseEvidenceKind`. That artifact was superseded.
- The exporter, fixture test and workflow assertion were corrected to require `VERSIONED_CORE_DATA_TRIO_SCOPE_AND_XCODE_CAVEAT`.
- Corrected implementation-head Dependency Inventory [48547558671](https://github.com/armanpreet-singh/meowCord/actions/runs/48547558671) passed 221/221 on `6ddddc2c320afe0fcecd6aade19e376597bed507`.
- Final branch-head push Dependency Inventory [48548990042](https://github.com/armanpreet-singh/meowCord/actions/runs/48548990042) passed 221/221 on `b595d3c0eb674f1b4405df1b32a5a13d08185f79`.
- Exact PR-head Dependency Inventory [48549294748](https://github.com/armanpreet-singh/meowCord/actions/runs/48549294748) passed 221/221 on `b595d3c0eb674f1b4405df1b32a5a13d08185f79`. Exact PR-head LiveKit Windows [48549294718](https://github.com/armanpreet-singh/meowCord/actions/runs/48549294718) passed 31/31 steps, including Release link. MergeGuard [48549294701](https://github.com/armanpreet-singh/meowCord/actions/runs/48549294701) succeeded. PR #75 merged on 2026-12-10 at 12:58:51 UTC as `fcd35ed0d87a3ed33eee19aff288ee8fd9c24c12`; documentation PR #76 merged at 13:12:44 UTC as `b5ddc261b02bc57dbb3d01731ff70dd14491c12`.
- Corrected implementation artifact [16407771673](https://github.com/armanpreet-singh/meowCord/actions/runs/48547558671/artifacts/16407771673), final push artifact [16408038162](https://github.com/armanpreet-singh/meowCord/actions/runs/48548990042/artifacts/16408038162), and exact PR-head artifact [16408163122](https://github.com/armanpreet-singh/meowCord/actions/runs/48549294748/artifacts/16408163122) were downloaded and independently audited. The exact PR-head artifact is 10,133,119 bytes with GitHub SHA-256 `0bf2400bab4cb754800f127b398843edeca992467b7205a445a71ecefab51df9`; its downloaded ZIP matched this digest and `unzip -t` passed.
- Across the exact PR-head artifact, **68 manifests and 530 file entries** were checked. Every file existed and every byte count and SHA-256 matched; there were zero missing, unsafe or mismatched entries.
- Post-merge main Dependency License Inventory [48553764609](https://github.com/armanpreet-singh/meowCord/actions/runs/48553764609) passed 221/221. Artifact [16408754530](https://github.com/armanpreet-singh/meowCord/actions/runs/48553764609/artifacts/16408754530), 10,133,119 bytes, GitHub-reported SHA-256 `cea1733ad372fb32405335869696cea35f86196525dc9b75d7f294298a8b87bd`, was uploaded; it was not independently re-audited.
- The `objc2-core-data-0.3.2.crate` archive is **39,186 bytes**, SHA-256 `0b402a653efbb5e82ce4df10683b6b28027616a2715e90009947d50b8dd298fa`, matching the single `livekit-windows` Cargo.lock row. It contains 65 regular entries, zero non-regular entries, zero unsafe paths and zero license/notice candidates.
- Embedded Cargo VCS metadata identifies commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b` and path `framework-crates/objc2-core-data`. Archive and project-lock crosswalk each contain exactly one `livekit-windows / objc2-core-data / 0.3.2` record.
- All three pinned upstream Git blob SHA-1 values were independently recomputed and matched: package manifest `5339dcdb3fea8eb2d540ddae2bbc8a2690a87ee5`, workspace `Cargo.toml` `2ebd2c878fc38565ec58ee7593352319344d3c37`, and root `LICENSE.md` `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The exact PR-head source evidence CSV contains exactly three rows: one package manifest, one workspace license-scope record and one root license-scope record. The final source row carries `VERSIONED_CORE_DATA_TRIO_SCOPE_AND_XCODE_CAVEAT`, not a CloudKit label.
- The selected P0.17 record remains **P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN**. All 839 generated package-review rows remain OPEN.
- No Cargo manifest, Cargo.lock, dependency version, runtime source or product build configuration changed.
- Evidence capture is not license clearance or redistribution approval. The upstream annotated tag is unsigned, and the Apple SDK/Xcode-derived-works licensing question remains unresolved.

## Next action

P0.63 is integrated. Continue to P0.64, the separate `livekit-windows / objc2-core-image 0.3.2` row. The `slint-tokio / objc2-core-image 0.2.2` row was separately captured in P0.47.

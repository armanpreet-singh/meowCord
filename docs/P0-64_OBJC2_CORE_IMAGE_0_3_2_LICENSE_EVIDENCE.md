# P0.64 objc2-core-image 0.3.2 archive and source evidence

**Status:** Archive/source capture, exact-head Windows validation and independent artifact audit complete on `audit/p0-64-objc2-core-image-0-3-2-evidence`. Ready for PR review against `main`.

## Selected dependency identity

P0.64 captures the single `livekit-windows` P0.17 standard-SPDX row for `objc2-core-image 0.3.2`. The separate `slint-tokio / objc2-core-image 0.2.2` row was captured in P0.47 and is deliberately excluded.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `e5d563b38d2b97209f8e861173de434bd0214cf020e3423a52624cd1d989f006` |

The selected row declares `Zlib OR Apache-2.0 OR MIT`, has no P0.17 native-build signal recorded, and remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`. The archive/crosswalk records exactly one LiveKit row. The Slint 0.2.2 / MIT row is not counted as a second 0.3.2 crosswalk record.

## License and source provenance

- Crate: `objc2-core-image`, version `0.3.2`.
- Published manifest SPDX expression: `Zlib OR Apache-2.0 OR MIT`.
- Upstream repository: `madsmtm/objc2`.
- Upstream tag: `frameworks-0.3.2`, resolving to immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`.
- GitHub reports the annotated tag as unsigned. The source capture pins the resolved commit SHA and does not claim signature verification.
- Package path: `framework-crates/objc2-core-image`.
- Package manifest Git blob: `f49f6045df2419758e1ff6bdddeaa4b13d0d3f63`.
- Root workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package manifest inherits version, repository and license from workspace metadata.
- The pinned root workspace provides version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and workspace `license-file = "LICENSE.md"`.
- The package does not inherit the workspace `license-file` default.
- Root `LICENSE.md` places Core Image in the all-other-crates trio-license group and preserves the Apple SDK/Xcode-derived-works caveat.

This source evidence is not legal clearance or redistribution approval.

## Implementation

Four package-specific PowerShell scripts and six dependency-inventory CI stages were added for:

1. Exact registry archive capture.
2. Archive exporter fixture validation.
3. Archive, lock checksum, package identity and single-project crosswalk verification.
4. Archive-derived pinned package/workspace/license source capture.
5. Pinned-source exporter fixture validation.
6. Source Git blob, SHA-256, size and license-scope verification.

The archive exporter reads both committed lockfiles but selects only the exact 0.3.2 package row from `livekit-windows`. It ignores the distinct Slint 0.2.2 record and fails closed if the LiveKit checksum is different. All four scripts are parsed by the workflow's PowerShell syntax gate.

## Verification results

- Exact-head Dependency license inventory [48555927055](https://github.com/armanpreet-singh/meowCord/actions/runs/48555927055) completed successfully: **221/221 steps**, zero failures, on head `7d21082f248ea320db7fa50ac28bc04feec4ae26`.
- All six P0.64 Core Image archive/source stages passed, including the one-row LiveKit crosswalk, archive fixture, checksum/VCS verification, pinned-source fixture and Core Image-specific `VERSIONED_CORE_IMAGE_TRIO_SCOPE_AND_XCODE_CAVEAT` assertion.
- SPDX validation, captured source-license verification, native-build footprint validation, package review queue generation and queue tests passed.
- Artifact [16409314477](https://github.com/armanpreet-singh/meowCord/actions/runs/48555927055/artifacts/16409314477), **10,188,554 bytes**, GitHub SHA-256 `0e3d372a40af80c3462ad7bf05b723ff38ae1c02c1a1893abaea08cd7836ad42`, was downloaded and independently audited. The downloaded ZIP SHA-256 matched GitHub and ZIP integrity passed.
- Across the artifact, **68 manifests and 530 file entries** were checked. All 530 paths existed; every size and SHA-256 matched. There were zero missing, unsafe-path or mismatched entries.
- The `objc2-core-image-0.3.2.crate` archive is **95,862 bytes** and its SHA-256 `e5d563b38d2b97209f8e861173de434bd0214cf020e3423a52624cd1d989f006` matches the single LiveKit Cargo.lock row.
- The archive contains **33 regular entries**, zero non-regular entries, zero unsafe paths and zero license/notice candidates. Embedded Cargo VCS metadata identifies commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b` and path `framework-crates/objc2-core-image`.
- The archive CSV and project-lock crosswalk each contain exactly one `livekit-windows / objc2-core-image / 0.3.2` record. Manifest identity is `MATCH`; the selected review row remains `OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE`.
- The pinned source CSV has exactly three records: package manifest, workspace license scope and root license scope. All three canonical Git blob identities matched: package `f49f6045df2419758e1ff6bdddeaa4b13d0d3f63`, workspace `2ebd2c878fc38565ec58ee7593352319344d3c37`, and root license `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package source record carries `PACKAGE_INHERITS_WORKSPACE_TRIO_LICENSE`; the root license record carries `VERSIONED_CORE_IMAGE_TRIO_SCOPE_AND_XCODE_CAVEAT`. The workspace `license-file` default remains explicitly not inherited by the package.
- The selected P0.17 row remains **P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN**. All 839 generated package-review rows remain OPEN.
- No Cargo manifest, Cargo.lock, dependency version, runtime source or product build configuration changed.
- Evidence capture does not establish license clearance or redistribution approval. The upstream tag is unsigned, and the Apple SDK/Xcode-derived-works licensing question remains unresolved.

## Next action

Open a pull request against `main`, then validate the exact PR head. MergeGuard still requires repository-owner authorization for the exact current full head SHA.

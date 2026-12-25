# P0.28 LiveKit Rust SDK Workspace License Provenance

**Status:** Complete for automated workspace source provenance capture. Exact-head dependency-license Windows CI and the combined production artifact were independently verified. The separate LiveKit Windows build workflow for PR #44 is still running; PR #44 remains draft and unmerged.

## 1. Objective

Capture version-matched upstream workspace files for the twelve LiveKit crates whose published crate archives were captured in P0.27. Verify each source file against the Git blob SHA-1 and byte size from the immutable Git tree, compute SHA-256, and preserve the files in a separate workspace-provenance evidence package.

This is a workspace provenance record. The workspace root LICENSE and NOTICE are not represented as files shipped inside the individual crates unless P0.27 independently found them in those archives.

## 2. Immutable source identity

- Repository: [livekit/rust-sdks](https://github.com/livekit/rust-sdks)
- Tag: [livekit/v0.12.2](https://github.com/livekit/rust-sdks/tree/livekit/v0.12.2)
- Resolved immutable commit: \`2a6809013a85f75f3bc3e8767213059e7634f59e\`
- Source tree response: 1,343 entries, not truncated.

The immutable root \`Cargo.toml\` declares \`repository = "https://github.com/livekit/rust-sdks"\` and \`[workspace.package].license = "Apache-2.0"\`. The exact pinned tree contains root \`LICENSE\` and \`NOTICE\` files.

## 3. Captured paths and Git blob identities

| Evidence | Upstream path | Git blob SHA-1 | Bytes |
|---|---|---|---:|
| Workspace manifest | \`Cargo.toml\` | \`376a64f9d74c2dd8cfb68361d2798b0ae55476b8\` | 4,208 |
| Workspace license | \`LICENSE\` | \`261eeb9e9f8b2b4b0d119366dda99c6fd7d35c64\` | 11,357 |
| Workspace notice | \`NOTICE\` | \`692adc99215eab510e2f4617a132cdcdb5cda026\` | 553 |
| \`device-info 0.1.1\` | \`device-info/Cargo.toml\` | \`af3e412c1f88c6f10920d7beefef85bb5604933f\` | 877 |
| \`libwebrtc 0.4.2\` | \`libwebrtc/Cargo.toml\` | \`95e72858d0ac93652ce188655b6d5826e4467190\` | 1,914 |
| \`livekit 0.12.2\` | \`livekit/Cargo.toml\` | \`f78065aeb277c21889163abba0859f6d7dde9e9b\` | 3,608 |
| \`livekit-common 0.2.1\` | \`livekit-common/Cargo.toml\` | \`454cef8b1a94f3f13293d7f802bacd4156e90512\` | 866 |
| \`livekit-data-stream 0.3.1\` | \`livekit-data-stream/Cargo.toml\` | \`4fb72a2a23d25eea9e41d33543b060c162a01d88\` | 1,370 |
| \`livekit-datatrack 0.3.1\` | \`livekit-datatrack/Cargo.toml\` | \`bb27014dec498e163cceb78a6dfdc649cf5116a7\` | 1,476 |
| \`livekit-net 0.2.0\` | \`livekit-net/Cargo.toml\` | \`879af7bb417e58c078a4bdf97c03017752c973d7\` | 3,297 |
| \`livekit-protocol 0.10.0\` | \`livekit-protocol/Cargo.toml\` | \`1a0fb1c7232b2d8507c072f89c0083c408a905b3\` | 490 |
| \`livekit-region 0.1.2\` | \`livekit-region/Cargo.toml\` | \`c9c02a906c538adb254deaedc3b88a644476bd16\` | 506 |
| \`livekit-rpc 0.4.1\` | \`livekit-rpc/Cargo.toml\` | \`586da4e356ec6c8b309a828cbe6b0464f9805fb0\` | 935 |
| \`livekit-signaling 0.4.0\` | \`livekit-signaling/Cargo.toml\` | \`84f6eabf8795eb45ef01175788d5494b9a55f944\` | 1,962 |
| \`webrtc-sys-build 0.3.21\` | \`webrtc-sys/build/Cargo.toml\` | \`824ea98662254af118f0600f0620e2e99eb65a08\` | 498 |

All twelve member manifests were separately checked against the pinned source and contain \`license.workspace = true\`. The workspace package manifest declares the inherited expression as Apache-2.0.

## 4. Collection and verification

The exporter fetches the immutable upstream commit into an isolated shallow Git object store, then reads each expected file directly from that commit with `git cat-file blob`. The shared `PinnedGitSourceEvidence.psm1` helper verifies the canonical Git blob SHA-1 before returning the exact bytes; the exporter independently checks expected byte sizes and Git blob SHA-1 values, computes SHA-256, copies the source under the corresponding path, and writes file-level provenance CSV plus a compact hash/size manifest. It records the canonical commit-pinned raw URL as provenance metadata but does not request file content from `raw.githubusercontent.com`.

The root workspace manifest is parsed to require an Apache-2.0 declaration under \`[workspace.package]\`. Each member manifest is checked for exact package name/version and either \`license.workspace = true\` or an explicit Apache-2.0 expression.

The synthetic fixture creates a workspace manifest, LICENSE, NOTICE and member manifest. It checks the positive capture and rejects source bytes changed after the expected blob identity was recorded.

## 5. Output files

- \`livekit-workspace-source-evidence-files.csv\`: one row per captured upstream file, including immutable source identity, path, Git blob SHA-1, byte size and SHA-256.
- \`livekit-workspace-source-summary.md\`: workspace and member-manifest scope, counts and evidence limits.
- \`livekit-workspace-source-sha256.csv\`: size/SHA-256 manifest for every output file except itself.
- \`livekit-workspace-source-evidence/\`: root Cargo.toml, LICENSE, NOTICE and twelve member Cargo.toml files.

## 6. Evidence limits and queue disposition

The workspace root LICENSE and NOTICE are upstream provenance leads for the package family. They do not prove that the same bytes are included in every published crates.io archive. P0.27 remains the evidence of what is actually shipped inside each .crate archive.

The presence of a workspace-level Apache-2.0 declaration does not, by itself, resolve whether each package's notice obligations are complete, whether upstream root files apply to every artifact, or whether separately downloaded/native WebRTC payloads are covered.

All twelve P0.17 queue rows remain OPEN pending full scope review. No package is marked distribution-approved, no Cargo metadata is changed, and no licensing compatibility conclusion is made.

## 7. Acceptance criteria

- The pinned tag resolves to the immutable commit recorded above.
- All 15 expected source files match the exact Git blob SHA-1 and byte size from the pinned tree.
- The root workspace manifest declares Apache-2.0.
- All twelve member manifests match their expected package name/version and workspace license inheritance.
- The synthetic fixture verifies positive capture, file hashes/sizes and mutation rejection.
- The compact output manifest verifies every copied source file and report.
- Workspace LICENSE/NOTICE files remain separate from P0.27 published crate archive evidence.
- No P0.17 queue row is closed by this automated task.

## 7. Verified results

**Exact PR-head commit:** 587a1b2f5d1ccc69c09a4aed7f36530473501d07

**Windows dependency-inventory runs:**
- Feature-branch push run [47790133547](https://github.com/armanpreet-singh/meowCord/actions/runs/47790133547): completed successfully.
- Exact PR-head run [47790441308](https://github.com/armanpreet-singh/meowCord/actions/runs/47790441308): completed successfully. All 20 job steps passed, including syntax validation, locked Cargo fetch, P0.27 crate archive capture/fixture/integrity checks, P0.28 workspace source capture/fixture/integrity checks, SPDX validation, source-license verification, native footprint validation, package review queue generation/test, and artifact upload.

**Combined production artifact:** [16047190212](https://github.com/armanpreet-singh/meowCord/actions/runs/47790441308/artifacts/16047190212)  
**Artifact digest:** sha256:0dbcfca7ea7ae76e06188b5b459199fcdc74a209b2627569c1d5927c7285de74  
**Artifact size:** 5,350,282 bytes

Independent inspection verified:
- 15 upstream workspace source records: one root Cargo.toml, one root LICENSE, one root NOTICE, and twelve member Cargo.toml files.
- All 15 source files match their pinned Git blob SHA-1 values and byte sizes; all 15 computed SHA-256 values match the evidence CSV.
- All 17 P0.28 output manifest entries match their file size and SHA-256; zero missing files and zero integrity mismatches.
- The root workspace manifest declares Apache-2.0 under [workspace.package].
- All twelve member manifests match their expected name/version and declare license.workspace = true.
- The combined artifact also includes the P0.27 published crate evidence. Its 12 archive rows and 38 evidence records remain present, and all 41 P0.27 compact manifest size/SHA-256 entries independently match.

**Interpretation and limits:**
- The root LICENSE and NOTICE are provenance from the pinned upstream workspace. They are not evidence that those files are included inside all twelve published .crate archives.
- P0.27 remains the evidence of the actual published archive contents: eleven archives have no package-contained candidate license/notice file; only livekit-protocol 0.10.0 contains a package LICENSE and NOTICE.
- A workspace Apache-2.0 declaration and root notice files do not, by themselves, resolve per-package notice applicability, completeness, or separate native/WebRTC payload licensing.
- All twelve P0.17 queue rows remain OPEN. No Cargo metadata changed, no package is distribution-approved, and no license compatibility or redistribution conclusion is made.

## 8. Next task

P0.29: perform a package-by-package scope review of the twelve LiveKit crates using the P0.27 published archive evidence and P0.28 pinned workspace source evidence. Determine which workspace-level LICENSE/NOTICE materials are applicable to each published archive and separately track the native WebRTC payload scope. Record evidence and reasoning, but leave every queue row OPEN until the project owner approves the applicable licensing/distribution route.

The separate LiveKit Windows Rust build workflow for PR #44, run [47790441249](https://github.com/armanpreet-singh/meowCord/actions/runs/47790441249), has passed syntax validation, all existing evidence fixtures, pinned WebRTC archive verification, Format, Check, Test, environment preflight smoke test and Clippy; release link and subsequent evidence export steps are still in progress. Do not treat the dependency-license workflow result as a substitute for the unfinished LiveKit workflow or owner merge authorization.

## 9. CI source-transport reliability correction (2026-12-25)

The post-merge Dependency License Inventory run [51758588188](https://github.com/armanpreet-singh/meowCord/actions/runs/51758588188), on main commit `2ec90a296c9522f9a8953fa1118836d0d3a51b85`, failed at step 18 while capturing this pinned workspace provenance. The exporter issued a separate raw-content request for an immutable file; the GitHub edge returned `503 Backend.max_conn reached`. This was a source-transport error, not a Git blob mismatch or a Rust application build failure. The run skipped the subsequent SPDX, source-license, native-footprint and review-queue checks. Its uploaded partial artifact [17838270421](https://github.com/armanpreet-singh/meowCord/actions/runs/51758588188/artifacts/17838270421) is not a valid full inventory and must not be used as the refreshed review queue.

PR [#144](https://github.com/armanpreet-singh/meowCord/pull/144) replaces the per-file raw-content download with the existing pinned Git object-store helper. The helper already verifies the commit-pinned Git tree blob, and the exporter continues checking each expected file size, Git blob SHA-1 and SHA-256. The shared transport retry classifier is also covered for a bare `503 Backend.max_conn reached`, HTTP 429, and transient disconnect text; permanent authorization failures and missing refs must not be retried.

The P0.28 synthetic fixture remains offline and checks the positive capture, exact source identities, output manifest integrity and rejection of mutated source bytes. No Cargo manifests, lockfiles, dependency versions, license expressions, runtime code, or P0.17 review dispositions change. The twelve related queue rows remain OPEN. `ROADMAP.md` and `docs/DEVELOPMENT_HANDOFF.md` now record P0.100 as merged and PR #144 as the active transport repair; they defer selecting the next dependency target until a complete refreshed inventory is generated and reconciled against existing evidence.

## 10. Post-merge transport-fix verification (2026-12-25)

PR [#144](https://github.com/armanpreet-singh/meowCord/pull/144) merged as `73fdc50de568510f9cc49e123bb393e34eb367c6`. Exact-head Dependency License Inventory [51759862945](https://github.com/armanpreet-singh/meowCord/actions/runs/51759862945) passed 294/294, including P0.28 pinned workspace source capture and its offline regression. LiveKit Windows MSVC [51759862904](https://github.com/armanpreet-singh/meowCord/actions/runs/51759862904) passed 31/31. The post-merge main Dependency License Inventory [51760987556](https://github.com/armanpreet-singh/meowCord/actions/runs/51760987556) passed 294/294, including SPDX validation, source-license verification, native footprint, package review queue build/test and artifact upload. Main artifact [17838014753](https://github.com/armanpreet-singh/meowCord/actions/runs/51760987556/artifacts/17838014753) is 18,687,687 bytes, SHA-256 `2d6a691054ea8618014f031e677a3b7b7357076423e24bbc4196ef924e0901c4`. Its review queue contains 839 OPEN rows (45 P1, 88 P2, 706 P3). The P0.28 transport repair is verified on main; the partial artifact from failed run 51758588188 is superseded and must not be used as the latest queue.

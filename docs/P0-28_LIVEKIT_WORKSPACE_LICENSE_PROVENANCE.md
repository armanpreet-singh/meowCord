# P0.28 LiveKit Rust SDK Workspace License Provenance

**Status:** In progress. The exporter and synthetic fixture are being added on \`audit/p0-28-livekit-workspace-license-provenance\`. Exact-head Windows validation and independent artifact inspection are pending.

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

The exporter re-downloads each file from a raw URL containing the immutable commit SHA. It checks the exact byte size and Git blob SHA-1 against the tree identities above, computes SHA-256, copies the source under the corresponding path, and writes file-level provenance CSV plus a compact hash/size manifest.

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

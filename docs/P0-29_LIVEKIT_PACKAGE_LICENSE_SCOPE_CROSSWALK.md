# P0.29 LiveKit Package License and Notice Scope Crosswalk

**Status:** In progress. This report reconciles P0.27 published crate archive contents with P0.28 pinned upstream workspace provenance. It is an evidence crosswalk, not a legal compatibility or redistribution approval. All twelve package review dispositions remain OPEN.

## 1. Scope and evidence sources

This review covers the twelve crates used by the LiveKit Windows PoC:

- **P0.27 published archive evidence:** Exact crates.io .crate bytes matched to the corresponding LiveKit Cargo.lock SHA-256, normalized published Cargo.toml, and package-contained license/notice candidates.
- **P0.28 upstream workspace provenance:** The root Cargo.toml, root LICENSE, root NOTICE, and twelve member Cargo.toml files from livekit/rust-sdks tag livekit/v0.12.2, pinned to commit 2a6809013a85f75f3bc3e8767213059e7634f59e.

The two evidence sets answer different questions. P0.27 records what is physically present in each published .crate archive. P0.28 records the related upstream workspace source declarations and files. A root workspace file is not counted as an archive-contained file unless it was separately found in that archive.

## 2. Verified family-level facts

1. All 12 published archives match the exact Cargo.lock checksum and contain a normalized package manifest with the expected package name, version, and Apache-2.0 expression.
2. All 12 upstream member manifests at the pinned workspace commit declare license.workspace = true.
3. The pinned root workspace manifest declares workspace.package.license = Apache-2.0.
4. The pinned workspace root contains LICENSE and NOTICE. These are separate upstream provenance evidence, not evidence that they ship in every .crate archive.
5. Eleven of the twelve published archives contain no recognized package-level LICENSE, LICENCE, COPYING, COPYRIGHT, NOTICE, PATENTS, or UNLICENSE candidate.
6. livekit-protocol 0.10.0 is the only archive in this set that contains package-level candidates: protocol/LICENSE and protocol/NOTICE.

**Pinned workspace evidence hashes:**
- Root Cargo.toml Git blob SHA-1: 376a64f9d74c2dd8cfb68361d2798b0ae55476b8; SHA-256: f5775098475edae6bcdc13c6c69c106b6f609c0dbe200c75dbf69b15dfa84eb2.
- Root LICENSE Git blob SHA-1: 261eeb9e9f8b2b4b0d119366dda99c6fd7d35c64; SHA-256: c71d239df91726fc519c6eb72d318ec65820627232b2f796219e87dcf35d0ab4.
- Root NOTICE Git blob SHA-1: 692adc99215eab510e2f4617a132cdcdb5cda026; SHA-256: 6d0f7c5e0deb284362296c5da110dd353831da2e67ca77cb5abc051b951b0fac.

## 3. Package-by-package findings

| Package | Published archive candidates | Workspace license declaration | Review disposition |
|---|---|---|---|
| device-info 0.1.1 | None | Apache-2.0 inherited | OPEN, no in-archive license/notice file |
| libwebrtc 0.4.2 | None | Apache-2.0 inherited | OPEN, no in-archive file; native WebRTC scope separate |
| livekit 0.12.2 | None | Apache-2.0 inherited | OPEN, no in-archive license/notice file |
| livekit-common 0.2.1 | None | Apache-2.0 inherited | OPEN, no in-archive license/notice file |
| livekit-data-stream 0.3.1 | None | Apache-2.0 inherited | OPEN, no in-archive license/notice file |
| livekit-datatrack 0.3.1 | None | Apache-2.0 inherited | OPEN, no in-archive license/notice file |
| livekit-net 0.2.0 | None | Apache-2.0 inherited | OPEN, no in-archive license/notice file |
| livekit-protocol 0.10.0 | protocol/LICENSE; protocol/NOTICE | Apache-2.0 inherited | OPEN, package-contained files require scope review |
| livekit-region 0.1.2 | None | Apache-2.0 inherited | OPEN, no in-archive license/notice file |
| livekit-rpc 0.4.1 | None | Apache-2.0 inherited | OPEN, no in-archive license/notice file |
| livekit-signaling 0.4.0 | None | Apache-2.0 inherited | OPEN, no in-archive license/notice file |
| webrtc-sys-build 0.3.21 | None | Apache-2.0 inherited | OPEN, no in-archive file; native WebRTC scope separate |

The companion CSV records the exact package IDs, Cargo.lock and archive SHA-256 values, member manifest Git blob/SHA-256 identities, workspace root hashes, observed archive candidate paths, and an explicit review question for every package.

## 4. livekit-protocol file comparison

The livekit-protocol 0.10.0 archive contains:
- protocol/LICENSE, 11,358 bytes, SHA-256 cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30.
- protocol/NOTICE, 553 bytes, SHA-256 6d0f7c5e0deb284362296c5da110dd353831da2e67ca77cb5abc051b951b0fac.

Byte comparison against the P0.28 root workspace evidence found:
- protocol/NOTICE is byte-for-byte identical to the pinned workspace root NOTICE.
- protocol/LICENSE consists of one leading LF followed by the exact bytes of the pinned workspace root LICENSE. Its SHA-256 differs because of that additional leading byte.

This is a content provenance observation only. It does not decide the legal scope of these files or whether they satisfy obligations for all related packages.

## 5. Unresolved review questions

For every package, a reviewer still needs to determine:

1. Whether the upstream workspace root LICENSE and NOTICE apply to the published crate when those files are absent from its .crate archive.
2. Which notices must accompany redistribution of each package and how those notices should be delivered in the eventual product.
3. Whether crate-specific source files, generated code, protocol definitions, vendored content, or third-party dependencies introduce additional obligations not identified by the simple package manifest expression.
4. Whether the selected distribution model and the project's own license satisfy all applicable terms.

For libwebrtc and webrtc-sys-build, the package-level review must remain linked to the separate prebuilt/native WebRTC audit. The Cargo workspace Apache-2.0 declaration does not settle the license or notice scope of the native archive and its extracted members. See P0.18 Native Build/Link Audit and P0.19 Native Archive Integrity.

## 6. Required disposition and next steps

- Keep all twelve P0.17 queue rows OPEN.
- Do not convert Apache-2.0 Cargo metadata into a claim that package notices are complete.
- Do not copy root workspace LICENSE/NOTICE files into the P0.27 archive evidence set or represent them as part of a crate archive.
- Record the project owner's distribution and licensing decision separately from the evidence collection.
- Continue the independent native/WebRTC payload and third-party notice audit before binary distribution.

This crosswalk narrows the evidence gap but does not close it.

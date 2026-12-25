# P0.99 minimal-lexical 0.2.1 archive and source evidence

**Status:** Archive and pinned-source evidence capture complete and merged in PR [#139](https://github.com/armanpreet-singh/meowCord/pull/139), merge commit `5e399006821bfe62b30db1c678ab6bbeb9bbc1ed`. Human dependency license-review row remains OPEN.
**Project:** meowCord  
**PoC:** \`slint-tokio\`  
**Package:** \`minimal-lexical 0.2.1\`  
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN  
**Original Cargo expression:** \`MIT/Apache-2.0\`

## Selection basis

The target is the next unworked P1 legacy-separator dependency in the refreshed package review queue produced by Dependency License Inventory run [51722439166](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166), artifact [17824196328](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166/artifacts/17824196328).

The queue artifact was independently downloaded, checked against GitHub's SHA-256 digest \`106e6446118ccc528e85251796a3e838d38bcec8624b959756620f0f0f83ceb7\`, and passed ZIP integrity validation. It contains 839 OPEN records: 45 P1, 88 P2 and 706 P3.

The \`slint-tokio\` / \`minimal-lexical 0.2.1\` row is P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. Its Cargo.lock checksum is:

\`\`\`text
68354c5c6bd36d73ff3feceb05efa59b6acb7626617f4962be322a825e61f79a
\`\`\`

The fresh queue identifies three package-local evidence candidates: \`LICENSE-APACHE\`, \`LICENSE-MIT\` and \`LICENSE.md\`. The row has no native-build signal. These queue fields are evidence-selection metadata, not a license disposition.

## Candidate upstream source identity

The published manifest identifies:

- Repository: [Alexhuszagh/minimal-lexical](https://github.com/Alexhuszagh/minimal-lexical)
- Release tag: \`v0.2.1\`
- Immutable tag commit: \`e997c46656ebe83e696b866bd954da1fa3f64eef\`
- Package path: repository root

The upstream release tag's Cargo.toml preserves package version \`0.2.1\`, the original raw license value \`MIT/Apache-2.0\`, and the repository URL. The archive exporter verifies the Cargo.lock checksum against the exact cached crates.io archive, package identity, optional embedded Cargo VCS metadata, and the three expected package-local candidates. The source exporter accepts the candidate commit only after every non-generated published archive member matches the immutable Git tree by byte size, SHA-256 and Git blob SHA-1.

## Third-party notice boundary

The published \`LICENSE.md\` contains a separate notice that \`src/bellerophon.rs\` is loosely based on Go's \`strconv/extfloat.go\` source at:

\`\`\`text
golang/go@b10849fbb97a2244c086991b4623ae9f32c212d0/src/strconv/extfloat.go
\`\`\`

The notice identifies BSD 3-Clause terms and says that the code is used if the \`compact\` feature is enabled. The evidence exporter retains the complete \`LICENSE.md\`, captures the candidate Apache and MIT license files, and emits a distinct notice-scope record. This is source/notice provenance only. It does not determine the package-wide grant, settle license compatibility, or authorize redistribution.

## Evidence procedure

The dedicated Windows workflow:

1. Fetches the locked Slint/Tokio registry dependencies using \`cargo fetch --locked\`.
2. Verifies exactly one \`minimal-lexical 0.2.1\` crates.io lock row and its SHA-256 checksum.
3. Checks archive member paths, duplicate names, member types and reparse points before accepting the extracted package tree.
4. Preserves the published Cargo manifest, optional original manifest and Cargo VCS metadata without rewriting their content.
5. Captures \`LICENSE-APACHE\`, \`LICENSE-MIT\` and \`LICENSE.md\` with size and SHA-256 metadata.
6. Crosswalks every non-generated published package member against the immutable upstream release tree by size, SHA-256 and Git blob SHA-1.
7. Records the Go-derived BSD 3-Clause notice separately, scoped to \`src/bellerophon.rs\` and the documented \`compact\` feature.
8. Runs positive and negative fixtures for lock checksum, raw license string, required notice file and VCS commit drift.

The shared pinned-source helper reads exact file bytes from the fetched immutable Git object store, then verifies the expected Git blob SHA-1 and file SHA-256. It does not rely on a second raw-content HTTP request.

## Review boundary

Preserve \`MIT/Apache-2.0\` exactly as published and retain the inventory classification \`UNRESOLVED_LEGACY_SLASH\`. Do not infer an SPDX \`OR\` or \`AND\` operator from the slash or from the existence of two license texts.

Keep the P1 package-review row OPEN until separate human review determines the applicable grant, notice obligations and treatment of the Go-derived BSD-licensed code. Evidence capture is not license approval or redistribution clearance.

No Cargo manifest, Cargo.lock, dependency declaration, project license decision or runtime source is changed by this evidence task.


## Verified result

- PR-head Windows workflow [51724528628](https://github.com/armanpreet-singh/meowCord/actions/runs/51724528628) passed. PR [#139](https://github.com/armanpreet-singh/meowCord/pull/139) merged on 2026-12-25 04:30:12 UTC as `5e399006821bfe62b30db1c678ab6bbeb9bbc1ed`.
- Exact PR-head artifact [17824652115](https://github.com/armanpreet-singh/meowCord/actions/runs/51724528628/artifacts/17824652115) is 365,244 bytes. It was downloaded independently, its SHA-256 `1154ac906e747b5bff248f8af78ec5cfe810545d096e46dbc25f9db978d699b4` matched GitHub's digest, and ZIP integrity validation passed.
- The 94,841-byte crate archive SHA-256 equals the unique Slint/Tokio Cargo.lock checksum. All 57 archive members are accounted for: 55 original files match the pinned upstream source by byte size, SHA-256 and Git blob SHA-1; two generated Cargo metadata files are separately classified.
- Embedded Cargo VCS metadata matches the upstream `v0.2.1` tag commit. All three package-local candidate files were preserved. No `build.rs` is present.
- The raw Cargo license expression remains `MIT/Apache-2.0` and its interpretation remains `UNRESOLVED_LEGACY_SLASH`. The scoped BSD 3-Clause notice remains a distinct human-review item. The P1 package-review row remains OPEN.

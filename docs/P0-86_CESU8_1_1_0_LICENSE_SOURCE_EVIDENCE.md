# P0.86: cesu8 1.1.0 Archive and Pinned Source Evidence

**Status:** In progress. Archive and source exporters, positive/negative archive fixtures, and Dependency License Inventory workflow integration are staged on the P0.86 branch. Exact Windows CI and artifact inspection are pending.

**Branch:** \`audit/p0-86-cesu8-1-1-0-archive-source-evidence\`

**Base:** P0.85 / PR #103 merge commit \`e82e319c0bdafb55a235d6917bdd6cf9d7a3998f\`; documentation reconciliation PR #104 is merged as \`e492baec919533b6542e5ef26ae53a907bf53a8a\`.

## 1. Exact queue and package identity

P0.86 selects the first remaining P1 queue candidate in \`livekit-windows\`:

| Field | Value |
|---|---|
| Package | \`cesu8\` |
| Version | \`1.1.0\` |
| Cargo.lock SHA-256 | \`6d43a04d8753f35258c91f8ec639f792891f748a1edbd759cf1dcea3382ad83c\` |
| Original Cargo license value | \`Apache-2.0/MIT\` |
| Review priority/category | \`P1 / LEGACY_SEPARATOR_SOURCE_TEXT\` |
| Existing package-local notice candidate | \`COPYRIGHT-RUST.txt\` |
| Existing candidate SHA-256 | \`5ca77347e58205d3b543c04a9c5bdd11d20a9f3108a7b246640edffa999b5f35\` |
| Current review state | \`OPEN\` |

The published manifest identifies \`https://github.com/emk/cesu8-rs\`. The exact immutable commit and \`path_in_vcs\` are read from the published archive's \`.cargo_vcs_info.json\`; the source revision is not inferred from a branch or tag.

The existing dependency audit records that \`COPYRIGHT-RUST.txt\` carries an Apache 2.0 or MIT at-your-option notice for marked Rust-derived material. The same evidence notes adapted Rust \`libcore\` material and third-party material inside the notice. This candidate therefore requires scope review; it is not a blanket license conclusion for every file in \`cesu8\`.

## 2. Capture and verification requirements

The P0.86 scripts:

1. Locate the exact \`cesu8-1.1.0.crate\` in Cargo's registry cache and verify its SHA-256 against the unique LiveKit Cargo.lock row.
2. Validate archive member roots and paths, reject duplicate members, traversal and non-regular member types, then extract the package.
3. Verify the published package name, version, repository and raw license value in both \`Cargo.toml\` and \`Cargo.toml.orig\`.
4. Read the immutable Cargo VCS commit and optional \`path_in_vcs\` from the archive metadata.
5. Inventory all archive members, classify generated Cargo metadata separately, and copy the exact \`COPYRIGHT-RUST.txt\` candidate into the evidence bundle.
6. Crosswalk every published source member to the archive-derived immutable Git commit by byte size, SHA-256 and Git blob SHA-1.
7. Probe the pinned package path and repository root separately for license, copyright, notice and README context.
8. Test positive archive capture and negative cases for checksum drift, raw license metadata drift and a missing notice candidate.

## 3. License interpretation boundary

The original Cargo string \`Apache-2.0/MIT\` is retained verbatim as \`UNRESOLVED_LEGACY_SLASH\`. The existing notice's either-at-option wording applies to the marked Rust-derived material it describes. It does not by itself prove that all \`cesu8\` source is offered under either license, especially where the same notice includes third-party material.

P0.86 does not rewrite the Cargo metadata to SPDX \`OR\`, select a license option, close the P1 queue row or approve redistribution. The queue row remains OPEN pending review of the exact published archive, pinned source, notice scope and actual grant.

The P0.86 exact-head Dependency License Inventory and LiveKit Windows workflows, followed by independent artifact verification, are required before the engineering evidence capture is marked complete.

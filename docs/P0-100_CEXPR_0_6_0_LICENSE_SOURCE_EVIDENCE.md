# P0.100 cexpr 0.6.0 archive and source evidence

**Status:** Evidence capture in progress; the human dependency license-review row remains OPEN.  
**Project:** meowCord  
**PoC:** \`slint-tokio\`  
**Package:** \`cexpr 0.6.0\`  
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN  
**Original Cargo expression:** \`Apache-2.0/MIT\`

## Selection basis

P0.100 is selected from the refreshed Dependency License Inventory queue produced by run [51722439166](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166), artifact [17824196328](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166/artifacts/17824196328).

The queue row identifies \`slint-tokio / cexpr 0.6.0\` as P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN, with the raw Cargo expression \`Apache-2.0/MIT\`, two package-local license candidates, and no native-build signal. The Cargo.lock checksum is:

\`\`\`text
6fac387a98bb7c37292057cffc56d62ecb629900026402633ae9160df93a8766
\`\`\`

The queue fields are review-selection metadata, not a package license conclusion or proof that the package is free of all transitive native-link requirements.

## Candidate upstream identity

The published manifest points to [jethrogb/rust-cexpr](https://github.com/jethrogb/rust-cexpr). The repository has no matching \`0.6.0\` or \`v0.6.0\` tag. The release-date commit whose subject explicitly bumps the package version is:

\`\`\`text
c7ccdfbc37b508cfda1171ab4f89afaeb72e82f3
\`\`\`

This is a candidate source identity, not yet accepted as the published crate source. The archive exporter requires \`.cargo_vcs_info.json\` to be present and its embedded commit to match this candidate. The source exporter then requires every original published package member to match that immutable Git commit by byte size, SHA-256 and Git blob SHA-1. If the embedded commit differs, the capture fails and the source identity must be revisited.

## Package metadata and boundaries

The source manifest records \`nom\` as a normal dependency and \`clang-sys\` as a dev-dependency. These roles are kept distinct in the archive evidence. A dev-dependency is not reclassified as a normal dependency. The candidate upstream tree has no \`build.rs\`; the archive evidence checks this directly. This is not a complete transitive native-link or consumer-environment audit.

The expected package-local license candidates are \`LICENSE-APACHE\` and \`LICENSE-MIT\`. The archive exporter accepts exactly those two candidate paths and preserves each file with size and SHA-256 metadata.

## Evidence procedure

The dedicated Windows workflow:

1. Runs \`cargo fetch --locked\` for the Slint/Tokio PoC.
2. Verifies exactly one \`cexpr 0.6.0\` crates.io Cargo.lock row and its SHA-256 checksum.
3. Checks archive paths, duplicate names, member types and reparse points before accepting the extracted package tree.
4. Preserves the original raw package license string \`Apache-2.0/MIT\` without rewriting or inferring an SPDX operator.
5. Requires the published Cargo VCS metadata and candidate commit to match.
6. Captures the two package-local candidates \`LICENSE-APACHE\` and \`LICENSE-MIT\`.
7. Crosswalks each original published package member against the immutable Git tree by byte size, SHA-256 and Git blob SHA-1.
8. Records normal and development dependency metadata separately.
9. Runs positive and negative PowerShell fixtures for Cargo.lock checksum drift, raw license drift, missing license candidate and VCS commit mismatch.

The shared pinned-source helper reads exact bytes from the fetched immutable Git object store, then validates the expected Git blob SHA-1 and file SHA-256. It does not rely on a second raw-content HTTP request.

## Review boundary

Preserve \`Apache-2.0/MIT\` exactly as published and retain the inventory classification \`UNRESOLVED_LEGACY_SLASH\`. Do not infer SPDX \`OR\` or \`AND\` from the slash or from the existence of two license texts. The two candidate files are evidence only. Keep the P1 review row OPEN pending human review of the upstream grant, notices, compatibility and redistribution obligations.

No Cargo manifest, Cargo.lock, dependency declaration, project license decision or runtime source is changed by this evidence task.

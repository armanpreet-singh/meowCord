# P0.106 quick-error 2.0.1 archive and source evidence

**Status:** Dedicated Windows archive/source evidence capture passed on the feature branch. PR exact-head checks are pending.
**Project:** meowCord
**PoC:** \`slint-tokio\`
**Package:** \`quick-error 2.0.1\`
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN
**Original Cargo expression:** \`MIT/Apache-2.0\`

## Selection basis

The target is the next uncovered P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN package after the completed P0.105 \`plain 0.2.3\` evidence task, based on the refreshed main Dependency License Inventory [51801601723](https://github.com/armanpreet-singh/meowCord/actions/runs/51801601723), artifact [17854628133](https://github.com/armanpreet-singh/meowCord/actions/runs/51801601723/artifacts/17854628133). The inventory artifact is 18,687,687 bytes, SHA-256 \`84ddea8e9e5413b02012e9b79e80da52859bb1c7c022e49c0b558192dc210b5f\`; the downloaded ZIP digest matched GitHub's digest and ZIP integrity passed. The queue has 839 OPEN rows, including 45 P1 rows.

The selected row is \`slint-tokio / quick-error 2.0.1\`. Inventory metadata records the raw legacy separator expression and the package-local Apache/MIT candidates. This evidence capture does not change the queue row's OPEN state.

## Published archive identity

- Crates.io archive: \`quick-error-2.0.1.crate\`
- Archive size: 14,265 bytes.
- Slint/Tokio Cargo.lock SHA-256: \`a993555f31e5a609f617c12db6250dedcac1b0a85076912c436e6fc9b2c8e6a3\`.
- Observed archive SHA-256 equals that exact Cargo.lock checksum.
- Published manifest identity: package \`quick-error\`, version \`2.0.1\`, repository \`http://github.com/tailhook/quick-error\`, raw license \`MIT/Apache-2.0\`.
- Archive members: 13.
- Original published files: 10.
- Generated Cargo package metadata: 3 (\`.cargo_vcs_info.json\`, \`Cargo.lock\`, normalized \`Cargo.toml\`).
- Package-local candidate files: \`LICENSE-APACHE\` and \`LICENSE-MIT\`.
- No \`build.rs\` is present in the published archive.

The archive exporter requires one registry-sourced Cargo.lock row, validates the exact checksum, rejects unsafe/duplicate member paths and non-regular entries, extracts the package and checks package manifest identity. It separately retains the two package-local license candidates and hashes them.

Candidate hashes:
- \`LICENSE-APACHE\`: 11,358 bytes, SHA-256 \`c6596eb7be8581c18be736c846fb9173b69eccf6ef94c5135893ec56bd92ba08\`.
- \`LICENSE-MIT\`: 1,070 bytes, SHA-256 \`058f01fe181608d027fcde7e528fc03ea3cf90f30903c407644b0a9bbc54f500\`.

## Immutable upstream source identity

The published \`.cargo_vcs_info.json\` identifies \`tailhook/quick-error\` commit:

\`\`\`text
25ab982bb0c43130ae48485151f4a232eeab7d0c
\`\`\`

The upstream annotated release tag \`v2.0.1\` dereferences to the same immutable commit. GitHub reports the commit and tag unsigned; this is recorded as provenance, not treated as a source-integrity failure.

Every original published archive member matches the pinned upstream Git tree by byte size, SHA-256 and Git blob SHA-1:
- 10 original published files matched.
- Three generated Cargo metadata files are separately classified.
- Published \`Cargo.toml.orig\` maps to upstream \`Cargo.toml\`.
- The source crosswalk has 13 rows: 10 \`True\` matches and 3 \`GENERATED_PACKAGE_METADATA\` rows.

The original files are \`.gitignore\`, \`.travis.yml\`, \`bulk.yaml\`, \`Cargo.toml.orig\`, \`LICENSE-APACHE\`, \`LICENSE-MIT\`, \`README.rst\`, \`vagga.yaml\`, \`examples/context.rs\` and \`src/lib.rs\`.

## License wording found in pinned source

The archive manifest continues to declare the raw string \`MIT/Apache-2.0\`. The pinned upstream \`README.rst\` contains an explicit license section stating:

> Licensed under either of  
> Apache License, Version 2.0  
> MIT license  
> at your option.

The source README is 1,732 bytes, SHA-256 \`97f715a3a68ede33bca81c98ad791375b2bb7ad0d814377b0651f5c4de8f7d4a\`, and Git blob SHA-1 \`67773e8ab9f5455f010ee7e563b7f69f7caab672\`. This is direct upstream source evidence of recipient choice wording. It should be considered during human review, but the raw Cargo expression remains unchanged and the P1 row remains OPEN until the review process records its disposition.

The two package-local license texts are also individually present in and matched to the pinned source tree. Repository-root probes retain license, README and manifest context separately from package archive membership.

## Native-build boundary

No \`build.rs\` is present in the published archive, and the refreshed inventory row has no native-build signal. This does not establish absence of native code or native payloads elsewhere in the transitive dependency graph.

## Evidence workflow and artifact

The dedicated Windows workflow runs \`cargo fetch --locked\`, PowerShell parser and positive/negative fixtures, exact archive capture, source crosswalk and final consistency assertions.

- Successful dedicated Windows run: [51805824614](https://github.com/armanpreet-singh/meowCord/actions/runs/51805824614).
- Artifact: [17856127154](https://github.com/armanpreet-singh/meowCord/actions/runs/51805824614/artifacts/17856127154), 68,999 bytes.
- Artifact SHA-256: \`7bebfd662805365567d23ad6bdf20dbee4a38dcb773e03a83bef7e95bf862a60\`.
- The artifact was independently downloaded; its SHA-256 matched GitHub's digest and ZIP integrity validation passed.
- The upstream source evidence SHA-256 manifest contains 18 entries.
- Fixtures reject Cargo.lock checksum drift, raw license metadata drift, a missing license candidate and invalid VCS commit metadata.

## Review boundary

Preserve the raw Cargo expression \`MIT/Apache-2.0\` exactly and retain the inventory classification \`UNRESOLVED_LEGACY_SLASH\`. The upstream README's either-at-option wording is material evidence, but this engineering task does not assign an SPDX operator or close the P1 review.

Keep the P1 human review row OPEN until the separate review process records the applicable grant, notice obligations and distribution treatment. This evidence is source and archive provenance only. It is not legal approval, compatibility approval or redistribution clearance.

No Cargo manifest, Cargo.lock, dependency declaration, project license decision or runtime source is changed by this task.

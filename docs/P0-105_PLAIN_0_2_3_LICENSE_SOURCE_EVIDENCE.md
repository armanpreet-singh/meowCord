# P0.105 plain 0.2.3 archive and source evidence

**Status:** Dedicated Windows archive/source evidence capture passed on the feature branch. PR exact-head checks are pending.
**Project:** meowCord
**PoC:** \`slint-tokio\`
**Package:** \`plain 0.2.3\`
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN
**Original Cargo expression:** \`MIT/Apache-2.0\`

## Selection basis

The target is the next uncovered P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN row in the refreshed main Dependency License Inventory following P0.104. The post-merge inventory run [51793066866](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866) passed. Its artifact [17851682321](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866/artifacts/17851682321) is 18,687,688 bytes, SHA-256 \`d3ee901f711691ed96fafbd901ff1842b4857b11e46537a7d0983c63ec6bb87e\`; independent digest verification and ZIP integrity validation passed. The queue contains 839 OPEN records: 45 P1, 88 P2 and 706 P3.

The selected row is \`slint-tokio / plain 0.2.3\`. Inventory metadata records the raw legacy separator expression and two package-local candidates. This evidence-selection metadata is not a license disposition.

## Published archive identity

- Crates.io archive: \`plain-0.2.3.crate\`
- Archive size: 10,664 bytes
- Cargo.lock SHA-256: \`b4596b6d070b27117e987119b4dac604f3c58cfb0b191112e24771b2faeac1a6\`
- Observed archive SHA-256: the same value; the unique Slint/Tokio Cargo.lock row matches exactly.
- Published manifest identity: package \`plain\`, version \`0.2.3\`, repository \`https://github.com/randomites/plain\`, raw license \`MIT/Apache-2.0\`.
- Archive members: 12.
- Candidate files: \`LICENSE-APACHE\` and \`LICENSE-MIT\`.
- Cargo build script: no \`build.rs\` is present in the published archive.

The archive exporter checks for a unique registry-sourced Cargo.lock row, validates the expected checksum, checks archive member paths and duplicate entries, rejects non-regular members and reparse points, extracts the package tree, and validates the published manifest. Candidate license files are preserved independently and hashed.

Candidate hashes:
- \`LICENSE-APACHE\`: SHA-256 \`a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2\`.
- \`LICENSE-MIT\`: SHA-256 \`bc12b75fd81829814d843a03fa52aad0e53355b1f13665e309ff7fa33c66e5b5\`.

## Immutable upstream source identity

The published archive does **not** contain \`.cargo_vcs_info.json\`. The exporter records that absence rather than inventing embedded VCS metadata or treating a mutable branch as the source identity.

The upstream repository is [randomites/plain](https://github.com/randomites/plain). Its \`v0.2.3\` release tag resolves to immutable commit:

\`\`\`text
af19e083bf302343f3801afff35da660593ba504
\`\`\`

GitHub reports that commit as unsigned. The source exporter fetches this exact commit into the shared isolated Git object store and uses \`Get-PinnedGitSourceFile\` to read source bytes from the immutable tree. It does not use the current default branch.

Every original published archive member is matched against that commit by byte size, SHA-256 and Git blob SHA-1:
- 11 original package files matched.
- One generated Cargo package metadata file (\`Cargo.toml\`) is classified separately.
- Published \`Cargo.toml.orig\` is crosswalked against upstream \`Cargo.toml\`.
- The source crosswalk has 12 rows total, with 11 \`True\` rows and one \`GENERATED_PACKAGE_METADATA\` row.

The 11 original files are \`.gitignore\`, \`.travis.yml\`, \`Cargo.toml.orig\`, \`LICENSE-APACHE\`, \`LICENSE-MIT\`, \`README.md\`, \`src/error.rs\`, \`src/lib.rs\`, \`src/methods.rs\`, \`src/plain.rs\` and \`src/tests.rs\`.

Additional upstream package-root probes record the presence or absence of common license/context names. These probes are contextual evidence only and do not enlarge the package-local candidate set.

## Native-build boundary

No \`build.rs\` is present in the published archive, and the refreshed inventory row has no native-build signal. This does not establish the absence of native code or native payloads anywhere in the broader transitive dependency graph.

## Evidence workflow and artifact

The dedicated Windows workflow runs \`cargo fetch --locked\`, PowerShell parser and regression fixtures, archive capture, immutable source crosswalk, final consistency assertions and evidence artifact upload.

- Successful final-head run: [51794686904](https://github.com/armanpreet-singh/meowCord/actions/runs/51794686904).
- Artifact: [17852440635](https://github.com/armanpreet-singh/meowCord/actions/runs/51794686904/artifacts/17852440635), 61,926 bytes.
- Artifact SHA-256: \`7c4856f4351744ec6cc93d9a65b2f0de4c80d2bfa5a7983c2cc50d8c944ba9df\`.
- The artifact was independently downloaded; its SHA-256 matched GitHub's digest and ZIP integrity validation passed.
- The source evidence manifest contains 19 entries with recorded byte sizes and SHA-256 hashes.

The fixtures cover checksum mismatch, raw license metadata drift, a missing candidate file, and invalid optional VCS metadata. The positive fixture records the expected absence of archive VCS metadata and the fixed upstream release-tag identity.

## Review boundary

Preserve the original Cargo expression \`MIT/Apache-2.0\` exactly and retain the inventory classification \`UNRESOLVED_LEGACY_SLASH\`. Do not infer an SPDX \`OR\` or \`AND\` operator from the slash or from the existence of two license files.

Keep the P1 human review row OPEN until separate human review determines the applicable grant, notice obligations and distribution treatment. This evidence is source and archive provenance only. It is not license approval, compatibility approval or redistribution clearance.

No Cargo manifest, Cargo.lock, dependency declaration, project license decision or runtime source is changed by this evidence task.

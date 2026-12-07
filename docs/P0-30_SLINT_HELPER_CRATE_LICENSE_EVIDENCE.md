# P0.30 Slint Helper Crate License and Source Evidence

**Status:** In progress. Four exact crates.io archive records and six pinned upstream source files are in scope. Exact-head Windows validation and production artifact inspection are pending.

## 1. Objective

Capture package-level published archive evidence and pinned upstream license source provenance for four Slint helper crates that P0.17 identified as standard-SPDX packages without previously captured package license/notice files.

This is limited to:
- \`const-field-offset 0.2.1\`
- \`const-field-offset-macro 0.2.1\`
- \`vtable 0.5.1\`
- \`vtable-macro 0.5.1\`

All four published normalized manifests are expected to declare \`MIT OR Apache-2.0\`. The upstream source is pinned to Slint tag \`v1.19.1\`, immutable commit \`5d235f5fbf237c74d18c1c6af4dd1821fe46acd0\`.

## 2. Exact Cargo.lock archive identities

The four exact crates.io lockfile checksums in \`poc/slint-tokio-windows/Cargo.lock\` are:

| Package | Version | Cargo.lock SHA-256 |
|---|---:|---|
| \`const-field-offset\` | \`0.2.1\` | \`d535c69e75b4e3c69e17205b5b37a91936c54086cecd339b70071500786acb9c\` |
| \`const-field-offset-macro\` | \`0.2.1\` | \`93d5848843a221ac268cfdd6bfd14e68d5d3dfa79d52c880aafab93f9517fb74\` |
| \`vtable\` | \`0.5.1\` | \`b61cfbcacfc3669ee9afb88566e2b5eb7de86ebcf7b81409c3f8a767e0e0e7ce\` |
| \`vtable-macro\` | \`0.5.1\` | \`66a8daeaea1a2d710306a00be752bda09b11011e4aa0e816ad768348491a1ab6\` |

The exporter requires exactly one crates.io lockfile record for each package/version and accepts a cached archive only when the original \`.crate\` bytes match the corresponding SHA-256 checksum.

## 3. Immutable upstream source identities

- Repository: [slint-ui/slint](https://github.com/slint-ui/slint)
- Tag: [v1.19.1](https://github.com/slint-ui/slint/tree/v1.19.1)
- Immutable commit: \`5d235f5fbf237c74d18c1c6af4dd1821fe46acd0\`

The six source files are the four package member manifests plus the versioned alternative license texts.

| Evidence | Pinned upstream path | Git blob SHA-1 | Bytes |
|---|---|---|---:|
| MIT license text | \`LICENSES/MIT.txt\` | \`2071b23b0e08594ea6bc99ac71129ef992abf498\` | 1,078 |
| Apache-2.0 license text | \`LICENSES/Apache-2.0.txt\` | \`137069b823873b8bcf42979bcf8e9371052d26a2\` | 10,280 |
| \`const-field-offset 0.2.1\` manifest | \`helper_crates/const-field-offset/Cargo.toml\` | \`7e531fa04daf0ab17c2af3765213cc3f9966e495\` | 539 |
| \`const-field-offset-macro 0.2.1\` manifest | \`helper_crates/const-field-offset/macro/Cargo.toml\` | \`5e743ddc3e531c6d998cf9308a17724f7d48d142\` | 693 |
| \`vtable 0.5.1\` manifest | \`helper_crates/vtable/Cargo.toml\` | \`ac22ef9d08f3e7b5f42fe3bcbf662976e838b57c\` | 647 |
| \`vtable-macro 0.5.1\` manifest | \`helper_crates/vtable/macro/Cargo.toml\` | \`cddae7fe8d097ab374649a6429f9a0027642942f\` | 593 |

Each member manifest is expected to identify the exact package name/version and declare \`MIT OR Apache-2.0\`. The alternative license texts are preserved as separate upstream provenance, not assumed to be present in each published archive.

## 4. Collection and verification

### Published crates.io archives

1. Run \`cargo fetch --locked --manifest-path poc/slint-tokio-windows/Cargo.toml\`.
2. Parse the lockfile and require exactly one crates.io registry package/version record for each of the four expected crates.
3. Match the cached \`.crate\` SHA-256 to the lockfile checksum.
4. Inspect TAR entry names and types before extraction. Reject absolute paths, traversal, entries outside the exact package root, links and special file types.
5. Verify the normalized published \`Cargo.toml\` contains the expected package name, version and \`MIT OR Apache-2.0\` expression.
6. Retain the original archive, normalized/original manifests and package-contained LICENSE/NOTICE/COPYING candidates with byte size and SHA-256.

### Pinned upstream source files

The source exporter downloads the six files from raw URLs containing the immutable commit SHA. It verifies each file against its exact Git blob SHA-1 and expected byte size, computes SHA-256, captures the files, and emits a file-level provenance CSV plus a compact manifest.

The source test uses a synthetic source tree and expected Git blob identities, verifies the positive capture path and rejects a changed source file.

## 5. Output files

Published archive evidence:
- \`slint-helper-crate-archives.csv\`: one row per exact package/version with Cargo.lock checksum, observed archive SHA-256/size, normalized manifest identity/license and package-contained candidate count.
- \`slint-helper-crate-evidence-files.csv\`: original archives, normalized/original manifests and license/notice candidates with paths, sizes and SHA-256.
- \`slint-helper-crate-archive-summary.md\`.
- \`slint-helper-crate-evidence-sha256.csv\`.
- \`crate-archives/\` and \`slint-helper-crate-source-evidence/\`.

Pinned upstream source provenance:
- \`slint-helper-workspace-source-evidence.csv\`: source repository/tag/commit/path, evidence type, package identity, Git blob SHA-1, size and SHA-256.
- \`slint-helper-workspace-source-summary.md\`.
- \`slint-helper-workspace-source-sha256.csv\`.
- \`slint-helper-source-evidence/\`: two alternative license texts and four member manifests.

## 6. Evidence boundaries and review disposition

The presence of two alternative license texts and an \`MIT OR Apache-2.0\` Cargo expression is source/metadata provenance. This task does not decide which option is selected for distribution, whether all applicable package notices are complete, or whether other dependencies/native components impose additional requirements.

An archive omission is recorded as missing package-contained evidence, not as a conclusion that no upstream workspace/license obligation applies. All four P0.17 review rows remain OPEN until their applicable license and notice scope is explicitly reviewed. No Cargo metadata is changed, no queue row is closed, and no binary redistribution is approved by this task.

## 7. Acceptance criteria

- Four exact package/version rows are matched against \`poc/slint-tokio-windows/Cargo.lock\`.
- Every \`.crate\` SHA-256 matches its exact lockfile checksum.
- Every normalized archive manifest matches package name, version and \`MIT OR Apache-2.0\`.
- Original archives and package-contained license/notice candidates are retained with size/SHA-256 evidence.
- Two upstream license texts and four member manifests match their exact Git blob SHA-1 and byte sizes at the pinned v1.19.1 commit.
- Every member manifest matches package identity and \`MIT OR Apache-2.0\`.
- Both synthetic fixtures verify positive capture, file hash/size integrity, and rejection of an invalid lockfile checksum or mutated source file.
- No P0.17 queue row is closed by this automated evidence task.

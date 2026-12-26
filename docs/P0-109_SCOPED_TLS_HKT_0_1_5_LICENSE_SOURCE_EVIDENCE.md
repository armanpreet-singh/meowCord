# P0.109 scoped-tls-hkt 0.1.5 archive and pinned-source evidence

**Status:** Evidence capture implementation is on the P0.109 branch; exact archive/source validation is pending the dedicated Windows workflow.
**Project:** meowCord
**PoC:** `slint-tokio`
**Package:** `scoped-tls-hkt 0.1.5`
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN
**Original Cargo expression:** `MIT/Apache-2.0`

## Selection basis

Selected as the next uncovered Slint/Tokio P1 / LEGACY_SEPARATOR_SOURCE_TEXT row after P0.108 `scoped-tls 1.0.1`. The post-merge main Dependency License Inventory for P0.108 merge commit `b39049809b47973e9a0be33278c2284b1435f46a` passed 295/295 at [run 51924218781](https://github.com/armanpreet-singh/meowCord/actions/runs/51924218781). Artifact [17903416076](https://github.com/armanpreet-singh/meowCord/actions/runs/51924218781/artifacts/17903416076) is 18,687,687 bytes with GitHub SHA-256 `444a64d2c33214727bed32865496b3b35bb7232a0d8228e0ecbf3462c4c76eb7`; an independent download matched that digest and passed ZIP integrity. The queue contains 839 OPEN rows: 45 P1, 88 P2 and 706 P3.

The refreshed `package-license-review-queue.csv` selects `slint-tokio / scoped-tls-hkt 0.1.5` as the next uncovered P1 row after the completed `scoped-tls 1.0.1` task. Its record remains OPEN with exactly two package-local candidates and no native-build signal. The queue's exact record is preserved as the selection basis; it is not a legal disposition.

## Published archive identity

- Crates.io archive: `scoped-tls-hkt-0.1.5.crate`.
- Cargo.lock SHA-256: `e9603871ffe5df3ac39cb624790c296dbd47a400d202f56bf3e414045099524d`.
- Raw package metadata: `MIT/Apache-2.0`; preserve this exact text as `UNRESOLVED_LEGACY_SLASH`.
- Declared repository: `https://github.com/Diggsey/scoped-tls-hkt`.
- Expected package-local license candidates: `LICENSE-APACHE` and `LICENSE-MIT`.
- Inventory-captured candidate SHA-256:
  - `LICENSE-APACHE`: `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`.
  - `LICENSE-MIT`: `0c6dbd8f74667a3a9c112f7f87ec08d430c7ac9435012b06521ab09f1fb2b3ed`.
- The refreshed inventory records no native-build signal for this package.

The dedicated archive exporter requires exactly one registry-sourced Cargo.lock row for this package/version, matches the cached crate bytes to the exact checksum above, validates package identity/repository/raw-license metadata in both manifest forms, requires embedded Cargo VCS metadata, rejects unsafe archive paths and non-regular members, and preserves every package member with size and SHA-256.

## Immutable upstream source identity

- Repository: [Diggsey/scoped-tls-hkt](https://github.com/Diggsey/scoped-tls-hkt).
- The archive exporter reads the immutable commit from the package's published `.cargo_vcs_info.json` and requires a valid 40-character commit with an empty repository-relative package path.
- No release tag or tag-to-commit identity is asserted. Source identity is based on the embedded Cargo VCS commit and a complete original-published-file crosswalk against Git objects at that commit.
- The source exporter records the commit, package path, source file sizes, SHA-256 values and expected/actual Git blob SHA-1 values. Generated Cargo package metadata is classified separately.

The source crosswalk is not complete until the exact locked crate's original package files all match the pinned Git tree by byte size, SHA-256 and Git blob SHA-1. Both package-local license candidates must each have exactly one matching immutable-source row.

## License wording and review boundary

The refreshed inventory captures separate Apache-2.0 and MIT license candidates. Public package metadata and upstream README search results indicate either-at-option wording; the dedicated Windows workflow must assert that exact wording in both the published archive README and pinned upstream README before the evidence claim is finalized.

Preserve the original Cargo expression `MIT/Apache-2.0`. Do not infer an SPDX operator from the slash, rewrite the manifest, or close the P1 review on the basis of package metadata or automated provenance. This task records evidence only and makes no license selection, compatibility approval or redistribution-clearance decision. Keep the P1 human review OPEN.

## Validation and artifact

The dedicated Windows workflow is `.github/workflows/p0-109-scoped-tls-hkt-evidence.yml`. It runs locked Cargo fetch, PowerShell parser and positive/negative fixture tests, exact archive capture, immutable-source Git fetch, complete file-level crosswalk, README wording assertions and final consistency checks. Its artifact must be independently downloaded, matched against GitHub's SHA-256 and ZIP-tested before this note's validation status is marked complete.

No Cargo manifest, Cargo.lock, dependency version, project license decision or runtime source is changed by P0.109.

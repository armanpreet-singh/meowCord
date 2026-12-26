# P0.109 scoped-tls-hkt 0.1.5 archive and pinned-source evidence

**Status:** Dedicated Windows archive/source capture passed on branch head `162e12d1972ec112a1935eb8aa12a6ca044c19f9`; artifact [17903657947](https://github.com/armanpreet-singh/meowCord/actions/runs/51927074844/artifacts/17903657947) was independently downloaded, SHA-256 verified and ZIP-tested. A rerun is underway after final workflow wiring changes so the evidence check is also published on the final PR head.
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

The dedicated archive exporter requires exactly one registry-sourced Cargo.lock row for this package/version, matches the cached crate bytes to the exact checksum above, validates package identity/repository/raw-license metadata in both manifest forms, requires embedded Cargo VCS metadata, rejects unsafe archive paths and non-regular members, and preserves every package member with size and SHA-256. The successful capture found an 11,763-byte archive whose SHA-256 exactly equals the Cargo.lock checksum. Its embedded Cargo VCS commit is `75d420981893bce1e0a5c305898aa7f8c4255cda`; the source exporter crosswalked all eight original package files to that commit by size, SHA-256 and Git blob SHA-1, while separately classifying two generated Cargo metadata entries.

## Immutable upstream source identity

- Repository: [Diggsey/scoped-tls-hkt](https://github.com/Diggsey/scoped-tls-hkt).
- The archive exporter reads the immutable commit from the package's published `.cargo_vcs_info.json` and requires a valid 40-character commit with an empty repository-relative package path.
- No release tag or tag-to-commit identity is asserted. Source identity is based on the embedded Cargo VCS commit and a complete original-published-file crosswalk against Git objects at that commit.
- The source exporter records the commit, package path, source file sizes, SHA-256 values and expected/actual Git blob SHA-1 values. Generated Cargo package metadata is classified separately.

The source crosswalk passed for all eight original package files. Both `LICENSE-APACHE` and `LICENSE-MIT` each have exactly one matching immutable-source row. The upstream root probes independently found both candidate files and the README at the same commit; generic `LICENSE`, `LICENSE.txt`, `COPYING` and `NOTICE` files were absent.

## License wording and review boundary

The refreshed inventory captures separate Apache-2.0 and MIT license candidates. The published archive README and the README retrieved from the pinned Git commit both passed the workflow assertion for the phrase pattern `licensed under either ... at your option`. The package's source README therefore explicitly states an Apache-2.0 or MIT choice at the recipient's option. This wording is retained as source evidence only.

Preserve the original Cargo expression `MIT/Apache-2.0`. Do not infer an SPDX operator from the slash, rewrite the manifest, or close the P1 review on the basis of package metadata or automated provenance. This task records evidence only and makes no license selection, compatibility approval or redistribution-clearance decision. Keep the P1 human review OPEN.

## Validation and artifact

The dedicated Windows workflow [51927074844](https://github.com/armanpreet-singh/meowCord/actions/runs/51927074844) passed all seven operational steps: locked Cargo fetch, PowerShell parser and positive/negative fixture tests, exact archive capture, immutable-source Git fetch, complete file-level crosswalk, README wording assertions and final consistency checks. Artifact [17903657947](https://github.com/armanpreet-singh/meowCord/actions/runs/51927074844/artifacts/17903657947) is 60,893 bytes with SHA-256 `1ce909371d103abbf3bed7b7b810de692eb268f95090938257a8a6cd5bc66229`; it was independently downloaded, the digest matched GitHub and ZIP integrity passed. The evidence summary marks the P1 human review OPEN. A second run is in progress on the branch after its final workflow trigger wiring update.

No Cargo manifest, Cargo.lock, dependency version, project license decision or runtime source is changed by P0.109.

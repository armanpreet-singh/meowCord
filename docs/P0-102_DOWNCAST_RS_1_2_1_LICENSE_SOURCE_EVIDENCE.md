# P0.102 downcast-rs 1.2.1 archive and pinned-source license evidence

**Status:** Evidence capture implementation in progress; the human dependency license-review row remains OPEN.  
**Project:** meowCord  
**PoC:** slint-tokio  
**Package:** downcast-rs 1.2.1  
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN  
**Original Cargo expression:** MIT/Apache-2.0

## Selection basis

P0.102 is selected from the post-merge main Dependency License Inventory [51766850587](https://github.com/armanpreet-singh/meowCord/actions/runs/51766850587), artifact [17841785864](https://github.com/armanpreet-singh/meowCord/actions/runs/51766850587/artifacts/17841785864). The workflow passed 294/294 steps. Its refreshed queue contains 839 OPEN rows: 45 P1, 88 P2 and 706 P3. The queue identifies slint-tokio / downcast-rs 1.2.1 as P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN.

The exact Cargo.lock checksum is:

```text
75b325c5dbd37f80359721ad39aca5a29fb04c89279657cffdda8736d0c0b9d2
```

The queue preserves the original Cargo license value MIT/Apache-2.0, two package-local candidates, and no native-build signal:

| Candidate | Queue SHA-256 |
|---|---|
| LICENSE-APACHE | 8173d5c29b4f956d532781d2b86e4e30f83e6b7878dce18c919451d6ba707c90 |
| LICENSE-MIT | fb252fecf98d9af8f1d9201c5860319a514f5a8a24700dc84fc6ea287a7a4958 |

The queue reports NON_STANDARD_SEPARATOR because / is not an SPDX AND or OR operator. These queue fields are evidence-selection metadata. They do not select an applicable license option or resolve notice obligations.

## Published package and upstream identity

The published package points to [marcianx/downcast-rs](https://github.com/marcianx/downcast-rs). The upstream v1.2.1 tag resolves to candidate commit c4c48bad50482df2544115ba971acfd5916e6140. The upstream package manifest at that tag identifies downcast-rs version 1.2.1, repository https://github.com/marcianx/downcast-rs, and raw license string MIT/Apache-2.0. The upstream README and package-local license files are captured as source evidence; their wording does not replace the raw Cargo metadata or determine the downstream review outcome.

The dedicated evidence workflow obtains the exact downcast-rs-1.2.1.crate from Cargo's locked registry cache and requires its SHA-256 to equal the committed Cargo.lock checksum above.

Source identity is resolved without assuming a commit from a release date or a mutable default branch:

1. When the published crate contains .cargo_vcs_info.json, the exporter records its 40-character Git commit and safe path_in_vcs.
2. If embedded Cargo VCS metadata is absent, the source exporter queries the upstream Git remote for exact version-tag candidates 1.2.1 and v1.2.1. It requires one unique commit.
3. The candidate commit is accepted only if every original, non-generated file in the published crate matches the immutable Git tree by byte size, SHA-256 and Git blob SHA-1. A missing tag, ambiguous tag commit, missing file or byte mismatch fails the capture.

The selected source identity, repository-relative package path, commit basis and any release tag are written to a separate machine-readable record. If no unambiguous source identity can be established, the workflow fails closed rather than inventing a commit.

## Evidence procedure

The dedicated Windows workflow:

1. Runs cargo fetch --locked for the Slint/Tokio PoC.
2. Verifies exactly one downcast-rs 1.2.1 crates.io lockfile row and its SHA-256 checksum.
3. Validates TAR member paths, duplicate paths, member types and extracted reparse points before accepting the archive tree.
4. Requires the normalized and, when present, original package manifests to preserve package name, version, repository and the raw license expression MIT/Apache-2.0.
5. Preserves the two candidate files LICENSE-APACHE and LICENSE-MIT with byte sizes and SHA-256 values.
6. Crosswalks every original published package member to the immutable upstream Git tree by byte size, SHA-256 and Git blob SHA-1.
7. Captures upstream root license/notice context separately from files physically present in the crate archive.
8. Runs positive and negative offline fixtures for archive checksum, raw license string, missing candidate, invalid VCS identity, source crosswalk, and version-tag fallback.

## Review boundary

Preserve MIT/Apache-2.0 exactly as published and retain the inventory classification UNRESOLVED_LEGACY_SLASH. Do not infer an SPDX OR or AND operator from the slash, repository README wording, or the existence of two license texts.

The LICENSE-APACHE and LICENSE-MIT files are distinct evidence. Their presence does not determine which grant applies, settle notice obligations or establish compatibility with downstream distribution.

Keep the P1 package-review row OPEN pending human review. Evidence capture is not legal approval or redistribution clearance.

No Cargo manifest, Cargo.lock, dependency declaration, project license decision or runtime source is changed by this evidence task.

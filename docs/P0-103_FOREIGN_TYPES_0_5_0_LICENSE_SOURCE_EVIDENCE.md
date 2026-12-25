# P0.103 foreign-types 0.5.0 archive and pinned-source license evidence

**Status:** Evidence capture passed on exact PR head `59131aeff043cfa947e7188e6626f4c13704acdb` in Windows workflow [51784212820](https://github.com/armanpreet-singh/meowCord/actions/runs/51784212820); artifact [17847384207](https://github.com/armanpreet-singh/meowCord/actions/runs/51784212820/artifacts/17847384207) was independently downloaded, digest-verified and ZIP-tested. PR #147 remains open pending wider exact-head checks. The human dependency license-review row remains OPEN.  
**Project:** meowCord  
**PoC:** slint-tokio  
**Package:** foreign-types 0.5.0  
**Review row:** P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN  
**Original Cargo expression:** MIT/Apache-2.0

## Selection basis

P0.103 is selected from the post-merge main Dependency License Inventory [51773060154](https://github.com/armanpreet-singh/meowCord/actions/runs/51773060154), artifact [17843757821](https://github.com/armanpreet-singh/meowCord/actions/runs/51773060154/artifacts/17843757821). The inventory passed 294/294 and regenerated the package review queue with 839 OPEN rows: 45 P1, 88 P2 and 706 P3. The row identifies `slint-tokio / foreign-types 0.5.0` as P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN.

The exact Cargo.lock SHA-256 is:

```text
d737d9aa519fb7b749cbc3b962edcf310a8dd1f4b67c91c4f83975dbdd17d965
```

The original package expression remains `MIT/Apache-2.0`, classified as unresolved legacy slash text. The queue identifies exactly two package-local candidates:

| Candidate | Queue SHA-256 |
|---|---|
| `LICENSE-APACHE` | `c6596eb7be8581c18be736c846fb9173b69eccf6ef94c5135893ec56bd92ba08` |
| `LICENSE-MIT` | `333ea3aaa3cadb819f4acd9f9153f9feee060a995ca8710f32bc5bd9a4b91734` |

The inventory records no native-build signal. It also records two normal dependencies: `foreign-types-macros` and `foreign-types-shared`. These package-structure facts are evidence, not a license conclusion.

## Published package and workspace source identity

The upstream repository is [sfackler/foreign-types](https://github.com/sfackler/foreign-types). Its `v0.5.0` tag resolves to candidate commit `c5a90ed3f39dd5fe8b5af6e9cee1bc446746272c`. The crate is a member of the upstream workspace at `foreign-types/`; its package manifest identifies `foreign-types` version `0.5.0`, repository `https://github.com/sfackler/foreign-types`, and the raw license string `MIT/Apache-2.0`.

The package manifest declares normal dependencies `foreign-types-macros` (version requirement `0.2`) and `foreign-types-shared` (version requirement `0.3`). The archive exporter verifies these names in the normalized and original package manifests. It does not infer additional dependencies from the upstream workspace manifest or from unrelated lockfile rows.

Source identity is established without assuming repository-root package placement:

1. When the published crate contains `.cargo_vcs_info.json`, the source exporter records its 40-character commit. If `path_in_vcs` is present, it must equal the verified workspace member path `foreign-types`; a conflicting value is rejected.
2. The published `foreign-types 0.5.0` archive contains the exact VCS commit but omits the optional `path_in_vcs` field. In that case, the exporter binds the missing path to the known upstream workspace member `foreign-types`. It does not fall back to the repository root.
3. If embedded Cargo VCS metadata is absent, the exporter queries exact release-tag candidates `0.5.0` and `v0.5.0` and requires one unique commit. For this known workspace crate, the fallback package path remains `foreign-types`.
4. The selected revision is accepted only if every original, non-generated published package member matches the immutable Git tree by byte size, SHA-256 and Git blob SHA-1. Regular files are compared at their package-relative workspace paths. When the Git tree entry is a symlink, the exporter captures and hashes the symlink blob, resolves its relative target without allowing repository-root escape, verifies the target is a regular blob in the same commit, and compares the published archive bytes with that target's contents. The crosswalk retains both the original workspace path and the resolved target path. A missing tag, ambiguous commit, missing member, unsupported tree mode or byte mismatch fails the capture.

The `foreign-types/LICENSE-APACHE`, `foreign-types/LICENSE-MIT` and `foreign-types/README.md` entries in the pinned upstream tree are symlinks to the repository-root `LICENSE-APACHE`, `LICENSE-MIT` and `README.md` files. The crates.io archive contains their dereferenced contents, not the symlink target strings. The evidence therefore preserves each link blob and separately captures the resolved root-file contents and Git blob hashes. The two license candidates remain separate evidence. This is source provenance only, not a license conclusion.

The workspace package path is recorded separately in the source identity and every crosswalk row. This prevents an otherwise plausible repository-root match from being accepted for a crate published from a workspace subdirectory. Offline fixtures exercise missing and conflicting Cargo VCS paths, valid package license symlinks, and rejection of symlink traversal outside the repository.

## Evidence procedure

The dedicated Windows workflow:

1. Runs `cargo fetch --locked` for the Slint/Tokio PoC.
2. Verifies exactly one `foreign-types 0.5.0` crates.io row and the exact checksum above.
3. Validates TAR member paths, duplicate paths, member types and extracted reparse points before accepting the package tree.
4. Verifies package name, version, repository and raw license string in normalized and original manifests.
5. Verifies both declared normal dependency names in the published manifests.
6. Preserves `LICENSE-APACHE` and `LICENSE-MIT` as separate package-local candidates, including byte size and SHA-256.
7. Captures the exact upstream workspace package path, including the known `foreign-types/` path when Cargo's VCS metadata omits the optional path field; resolves package license symlinks to their pinned root-file targets while retaining both link and target blob evidence; and crosswalks every published file by size, SHA-256 and Git blob SHA-1.
8. Captures upstream repository-root license/notice context separately from files present in the package archive.
9. Runs positive and negative offline fixtures for checksum mismatch, changed raw license text, missing candidate, invalid VCS metadata, present/missing/conflicting workspace package paths, valid and escaping symlink targets, exact-tag fallback and mutated source bytes.

## Verified Windows run and captured artifact

- **Exact PR head:** `59131aeff043cfa947e7188e6626f4c13704acdb`.
- **PR-triggered Windows workflow:** [51784212820](https://github.com/armanpreet-singh/meowCord/actions/runs/51784212820), completed successfully. The locked Cargo fetch, positive/negative offline fixtures, production archive/source capture and artifact upload all passed.
- **Push-triggered Windows workflow:** [51784205972](https://github.com/armanpreet-singh/meowCord/actions/runs/51784205972), completed successfully.
- **Evidence artifact:** [17847384207](https://github.com/armanpreet-singh/meowCord/actions/runs/51784212820/artifacts/17847384207), 47,489 bytes. Independent download SHA-256: `86521ef06dd208f3676e091a26b2a81ec556e519e0ea91c1644f44c07d6479fa`; ZIP integrity check passed.
- **Published archive:** 7,824 bytes; archive SHA-256 exactly matches the Cargo.lock checksum `d737d9aa519fb7b749cbc3b962edcf310a8dd1f4b67c91c4f83975dbdd17d965`.
- **Crosswalk:** eight archive members, comprising six original package files with successful immutable-source crosswalks and two generated Cargo metadata members classified separately. The Apache, MIT and README workspace symlinks preserve their link blobs and resolved targets.
- **Review boundary:** Cargo expression remains `MIT/Apache-2.0`, classification `UNRESOLVED_LEGACY_SLASH`; the P1 human review remains OPEN.

## Review boundary

Preserve `MIT/Apache-2.0` exactly as published and retain the inventory classification `UNRESOLVED_LEGACY_SLASH`. Do not convert the slash to SPDX `OR` or `AND`, or infer which license grant applies based only on the two candidate files.

The package-local `LICENSE-APACHE` and `LICENSE-MIT` files remain distinct evidence. Their presence does not determine applicable terms, notice obligations, downstream compatibility or redistribution clearance.

Keep the P1 package-review row OPEN pending human review. Evidence capture is not legal approval.

No Cargo manifest, Cargo.lock, dependency declaration, license metadata, project license decision or runtime source is changed by this evidence task.

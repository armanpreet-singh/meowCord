# P0.84: from_variants 1.0.2 Archive and Source Evidence

**Status:** In progress. The paired archive/source exporters, regression fixtures and Dependency License Inventory workflow integration are staged on the P0.84 branch. Exact Windows CI and independent artifact inspection are pending.

**Branch:** `audit/p0-84-from-variants-1-0-2-pair-evidence`

**Base:** P0.83 documentation merge `1aff2a06c855ff1cde14c264e2bebae0910a1b81`.

## 1. Exact queue and package identity

P0.84 selects two records from the 839-row generated package-review queue. Both are in project `livekit-windows`, are P1, have category `LEGACY_SEPARATOR_MISSING_EVIDENCE`, contain no captured package-local license/notice candidate evidence, have no P0.17 native-build signal, and remain OPEN.

| Package | Version | Cargo.lock SHA-256 | Original Cargo license value | Interpretation |
|---|---:|---|---|---|
| `from_variants` | `1.0.2` | `4e859c8f2057687618905dbe99fc76e836e0a69738865ef90e46fc214a41bbf2` | `MIT/Apache-2.0` | Unresolved legacy slash syntax |
| `from_variants_impl` | `1.0.2` | `55a5e644a80e6d96b2b4910fa7993301d7b7926c045b475b62202b20a36ce69e` | `MIT/Apache-2.0` | Unresolved legacy slash syntax |

The lockfile entries are in `poc/livekit-windows/Cargo.lock`. Both packages identify the upstream repository as `TedDriggs/from_variants`. The exact immutable commit and package path will be taken from each published archive's `.cargo_vcs_info.json`, not guessed from a branch or tag.

## 2. Capture and verification requirements

The P0.84 scripts:

1. Locate the exact crates.io archive for each package in the Cargo registry cache and verify its SHA-256 against the matching Cargo.lock checksum.
2. Validate the archive member paths and file types before extraction. Reject duplicate members, traversal paths, symlinks, hardlinks and unexpected package roots.
3. Verify the published package name, version, repository and original license metadata. Record the exact published member inventory, byte sizes, SHA-256 values and package-local license/notice filename candidates.
4. Read each package's immutable Cargo VCS commit and `path_in_vcs` from the archive metadata.
5. Crosswalk every published source member to the pinned Git tree by byte size, SHA-256 and Git blob SHA-1. Keep generated Cargo package metadata separate from source members.
6. Probe the pinned repository root and package path for license/notice and related context files. Keep upstream repository evidence separate from files actually included in the published crate.
7. Preserve the raw `MIT/Apache-2.0` value in all evidence. Do not normalize it to SPDX `OR` or otherwise select a license option as part of this evidence-only task.

## 3. Validation and review boundary

The Dependency License Inventory workflow runs positive and negative archive fixtures, PowerShell syntax validation, locked crate fetching, exact archive checks, pinned source crosswalks and the existing SPDX/queue regression gates. The workflow artifact must then be independently checked for its GitHub digest, ZIP integrity, archive checksums, source-file manifests and crosswalk rows.

Both records remain `P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN` until exact archive/source evidence and the human license/notice review are complete. The legacy slash syntax is not itself evidence of a chosen license option.

P0.84 does not change Cargo manifests or lockfiles, does not modify the generated package-review queue, and does not grant legal clearance or redistribution approval. The separate P0.83 decision for meowCord-owned PoC packages remains blocked on an explicit project-owner rights and distribution decision.

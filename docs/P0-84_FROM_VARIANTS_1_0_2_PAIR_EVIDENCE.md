# P0.84: from_variants 1.0.2 Archive and Source Evidence

**Status:** Complete as exact-head engineering evidence capture. PR #102 merged to main as `4f70f227c0c04012a58ae07fe0c73dc83ca8b2fa`. Exact-head Inventory, LiveKit Windows and MergeGuard passed; the PR artifact passed independent digest/ZIP and manifest verification. Post-merge main Inventory [49956080804](https://github.com/armanpreet-singh/meowCord/actions/runs/49956080804) passed all 288 steps. Post-merge artifact [17073050008](https://github.com/armanpreet-singh/meowCord/actions/runs/49956080804/artifacts/17073050008), 18,266,073 bytes, SHA-256 `530d96f1b38cc76f525d4228faab9d15ca07fde14d04a2e05bdd502c53a300f4`, passed independent digest and ZIP integrity verification.

**Branch:** `audit/p0-84-from-variants-1-0-2-pair-evidence`

**Base:** P0.83 documentation merge `1aff2a06c855ff1cde14c264e2bebae0910a1b81`.

**Merge:** PR [#102](https://github.com/armanpreet-singh/meowCord/pull/102), merge commit `4f70f227c0c04012a58ae07fe0c73dc83ca8b2fa`.

**Exact-head checks:** Inventory [49954835950](https://github.com/armanpreet-singh/meowCord/actions/runs/49954835950), LiveKit Windows [49954836102](https://github.com/armanpreet-singh/meowCord/actions/runs/49954836102), and MergeGuard [49956209225](https://github.com/armanpreet-singh/meowCord/actions/runs/49956209225) passed.

**PR artifact:** [17071501810](https://github.com/armanpreet-singh/meowCord/actions/runs/49954835950/artifacts/17071501810), 18,266,080 bytes, SHA-256 `1ec1b45de747dcb7635b4f7558d7bb962e3223df609a5a61aec3ecb20cc3c746`; independently digest, ZIP, archive, crosswalk and source manifest verified.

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

## 3. Validation result and review boundary

P0.84 is complete as an exact-head engineering evidence capture:

1. Exact PR-head Dependency License Inventory passed all 288 steps. LiveKit Windows passed all 31 steps, and MergeGuard merged the exact PR head.
2. The PR artifact passed independent GitHub SHA-256 and ZIP integrity verification. Both published `.crate` files match the exact LiveKit Cargo.lock checksums.
3. Both packages identify upstream commit `5ced1950ed3f5bc01b10cf8c036588ac4b02558a`; `from_variants` maps to repository root and `from_variants_impl` maps to `from_variants_impl`.
4. The archive crosswalk has 21 rows: 16 true published-source members and five generated Cargo metadata records. Every true source member matches pinned source by size, SHA-256 and Git blob SHA-1. The source manifest has 25 records.
5. All 33 source license/context probes were retained. Five non-license context files were found (README and Cargo manifests); no probed LICENSE/COPYING/NOTICE/AUTHORS file exists at the pinned root or package paths. Both crate archives contain zero package-local license/notice candidates.

The two generated queue rows remain `P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN`, with `CandidateEvidenceCount=0`. The original `MIT/Apache-2.0` value remains unchanged and unresolved. This task does not choose a license option, close the rows, or approve redistribution.

The post-merge main Dependency License Inventory run [49956080804](https://github.com/armanpreet-singh/meowCord/actions/runs/49956080804) passed all 288 steps. Post-merge artifact [17073050008](https://github.com/armanpreet-singh/meowCord/actions/runs/49956080804/artifacts/17073050008), 18,266,073 bytes, SHA-256 `530d96f1b38cc76f525d4228faab9d15ca07fde14d04a2e05bdd502c53a300f4`, passed independent digest and ZIP integrity verification. Both crate archive checksums, the 21-row source crosswalk, 25-row source manifest and two OPEN queue rows were independently checked.
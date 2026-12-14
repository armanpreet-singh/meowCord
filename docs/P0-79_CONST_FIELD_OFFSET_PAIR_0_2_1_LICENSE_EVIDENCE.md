# P0.79 const-field-offset 0.2.1 Package-Pair Archive and Source Evidence

**Status:** In progress. The archive identities and immutable source revision have been independently recovered from the post-merge P0.78 inventory artifact. The Windows exporter, regression guards and workflow integration are staged on `audit/p0-79-const-field-offset-pair-0-2-1-evidence`; exact-head Windows validation is pending.

## 1. Scope

Capture and verify the two Slint helper crates:

- `const-field-offset 0.2.1`
- `const-field-offset-macro 0.2.1`

Both appear in `poc/slint-tokio-windows/Cargo.lock` and declare `MIT OR Apache-2.0`. The macro crate is a direct, exact-version dependency of the parent crate. This task is package provenance only. It does not select a license option or approve distribution.

## 2. Published archive identities

| Package | Archive size | Cargo.lock SHA-256 |
|---|---:|---|
| `const-field-offset 0.2.1` | 8,945 bytes | `d535c69e75b4e3c69e17205b5b37a91936c54086cecd339b70071500786acb9c` |
| `const-field-offset-macro 0.2.1` | 8,195 bytes | `93d5848843a221ac268cfdd6bfd14e68d5d3dfa79d52c880aafab93f9517fb74` |

Both SHA-256 values were independently checked against the downloaded published `.crate` bytes and the Slint Cargo.lock rows. Each archive's normalized manifest identifies the expected package/version and the `MIT OR Apache-2.0` expression.

## 3. Archive-derived immutable source identity

Both `.cargo_vcs_info.json` files embed Slint commit `b0fc6a7287a062fefb30133e6aecf0303f76357d`, with package paths:

- `helper_crates/const-field-offset`
- `helper_crates/const-field-offset/macro`

This is not the commit referenced by the `v1.19.1` tag, which points to `5d235f5fbf237c74d18c1c6af4dd1821fe46acd0`. P0.79 uses the commit embedded in each published archive, not a nearby tag or a guessed release ref.

The immutable Git tree at the embedded commit contains the expected package members. Independent local Git-blob checks matched all seven non-generated source/license members in `const-field-offset` and all four in `const-field-offset-macro`:

- Parent: `CHANGELOG.md`, original `Cargo.toml`, MIT/Apache license text, `README.md`, `src/lib.rs`, and `tests/test_field_offset.rs`.
- Macro: original `Cargo.toml`, MIT/Apache license text, and `macro.rs`.

The published normalized `Cargo.toml`, `.cargo_vcs_info.json`, and package-generated `Cargo.lock` are recorded as archive metadata/context rather than falsely treated as upstream package source files. Both package-local `LICENSES` paths are Git symlinks. The source exporter verifies their link blob identities separately, then compares the published license bytes with the resolved root license-text blobs.

## 4. Correction to the P0.30 archive record

The earlier P0.30 archive CSV reported `CandidateLicenseNoticeFileCount=0` for both packages. Inspection of the original published archive bytes shows that each package actually contains:

- `LICENSES/MIT.txt`
- `LICENSES/Apache-2.0.txt`

The P0.30 record is retained as historical evidence. P0.79 adds a fresh archive-member inventory and a source crosswalk based on the archive-derived VCS commit; it does not silently rewrite the old artifact or infer legal clearance from file presence.

## 5. Verification gates

The new Windows workflow must establish all of the following on the exact PR head:

1. Each published archive matches its unique Slint Cargo.lock SHA-256.
2. Both normalized manifests match the locked package identity and `MIT OR Apache-2.0`.
3. Both archives contain exactly the expected package-local MIT and Apache-2.0 text files.
4. Every published source member matches the embedded immutable commit by size, SHA-256 and Git blob SHA-1.
5. The package LICENSES symlink pointers and resolved target files are both verified.
6. Generated Cargo.lock and normalized package metadata remain explicitly classified as archive context.
7. The package license rows remain `OPEN`; no compatibility or redistribution conclusion is inferred.

**Current evidence boundary:** independent offline blob checks passed 7/7 and 4/4. The new Windows exact-head inventory run, LiveKit validation and MergeGuard result are pending. All 839 package-review rows remain OPEN pending human license/notice review.


## Merge governance and validation status

MergeGuard is aligned in commit `616b83e40b649b680082a37dd7e2c321734c0f77` with the project's current policy: same-repository, open, non-draft PRs targeting the default branch can be merged automatically after all published exact-head checks succeed and GitHub confirms clean mergeability. The dedicated `FunctionFox-star` bot identity remains mandatory. Forks, stale heads, pending/failed checks, and conflicts are rejected. No separate repository-owner comment is required.

The earlier MergeGuard run for PR #96 passed its own workflow but logged that the then-current owner-comment requirement prevented the merge. The updated workflow has to pass on the current exact PR head, together with Dependency License Inventory and LiveKit Windows, before P0.79 can merge.

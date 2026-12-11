# P0.69 objc2-metal 0.3.2 archive and workspace-license evidence

**Status:** Clean-mainline implementation and package-specific gates passed Dependency License Inventory [48655487815](https://github.com/armanpreet-singh/meowCord/actions/runs/48655487815), 251/251, on tested head `f8a98fa426842603934cf9b0df223c838bad16da`. Its artifact passed independent ZIP, manifest, crate and source verification. The subsequent commits through current branch head `2b935752c3066a103c5cebec136e929c1f8313cd` are documentation-only; no scripts, workflow gates, Cargo files or dependency selections changed. PR-head checks will validate the final documentation head.

## Selected dependency identity

P0.69 captures the single P0.17 standard-SPDX row for `slint-tokio / objc2-metal 0.3.2`.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `a0125f776a10d00af4152d74616409f0d4a2053a6f57fa5b7d6aa2854ac04794` |

The SPDX expression is `Zlib OR Apache-2.0 OR MIT`, inherited through workspace metadata. P0.17 records no native-build signal for this row. The distinct `objc2-metal 0.2.2` Slint identity was covered by P0.50 and is not conflated with this 0.3.2 row.

## Pinned upstream and license scope

- Repository: `madsmtm/objc2`.
- Immutable source commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, resolved from the `frameworks-0.3.2` release source. The annotated tag is not claimed to be cryptographically signed.
- Package path: `framework-crates/objc2-metal`.
- Package manifest Git blob: `595142580c7bb7712a196bf45e55ec456a52454d`.
- Workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package inherits version, repository and SPDX license through `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. It does not inherit the workspace `license-file = "LICENSE.md"` default.
- Root `LICENSE.md` places Metal in the all-other-crates Zlib/Apache-2.0/MIT group and retains the Apple SDK/Xcode-derived-works caveat.

These are provenance facts, not legal advice, license compatibility clearance or redistribution approval.

## Published archive and fixture disposition

The published `objc2-metal 0.3.2` crate is 226,999 bytes and matches the Slint Cargo.lock checksum exactly. Its archive manifest reports 116 regular files, zero non-regular entries, zero unsafe paths and **zero** license/notice candidates. The archive evidence row remains `OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE`.

The positive archive fixture separately creates a synthetic `LICENSE-APACHE` candidate to verify the detector retains a real license file. It also ensures Rust source files such as `copying.rs` are not misclassified as license candidates. That fixture candidate is not present in the published crate and must not be reported as archive evidence.

## Implementation

Added four package-specific PowerShell scripts:
- `Export-Objc2Metal032CrateArchiveEvidence.ps1`
- `Test-Objc2Metal032CrateArchiveEvidence.ps1`
- `Export-Objc2Metal032WorkspaceSourceEvidence.ps1`
- `Test-Objc2Metal032WorkspaceSourceEvidence.ps1`

Added six Windows Dependency License Inventory gates covering archive capture, archive fixture, archive/lockfile verification, pinned source capture, source fixture and pinned source/license verification. The workflow syntax-parses all four scripts and asserts exactly one `slint-tokio` crosswalk row.

No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

## Clean-mainline CI and artifact audit

Dependency License Inventory [48655487815](https://github.com/armanpreet-singh/meowCord/actions/runs/48655487815) passed all 251 workflow steps on tested head `f8a98fa426842603934cf9b0df223c838bad16da`, including all six P0.69 archive/source gates, inherited package gates, SPDX validation, native-footprint validation and the 839-row package-review queue test.

Artifact [16460652041](https://github.com/armanpreet-singh/meowCord/actions/runs/48655487815/artifacts/16460652041) is 11,141,382 bytes with SHA-256 `e46f74c553d14d8416852f8dad93982e89d4adb084f596fc331c17ec07681095`. Independent inspection confirmed ZIP integrity across 2,056 entries, zero unsafe paths, and all 590 file entries across 78 compact manifests passed size and SHA-256 checks.

The published 226,999-byte `.crate` archive matches the single Slint Cargo.lock checksum exactly. Its tar contains 116 regular files, zero directories, zero non-regular entries, zero unsafe paths, and zero license/notice candidates. Archive disposition remains `OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE`. The positive fixture's synthetic `LICENSE-APACHE` candidate is not part of the published crate.

The archive-derived package VCS identity and all three pinned source Git blob IDs match: package manifest `595142580c7bb7712a196bf45e55ec456a52454d`, workspace `2ebd2c878fc38565ec58ee7593352319344d3c37`, and root LICENSE `540ae4c81adb5f64a9f61e222b688880da24300e`.

The only changes after the tested implementation head are documentation updates, including this evidence report; the package scripts, workflow gates and dependency identity are unchanged.

## Disposition

- The selected P0.17 target row remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 package-review rows remain OPEN.
- Archive/source capture does not clear any license or authorize redistribution.
- Slint distribution licensing and the Apple SDK/Xcode-derived-works question remain unresolved.

## Next action

Open PR #82 against `main` and validate exact PR-head dependency inventory and LiveKit Windows checks. Do not merge without the required repository-owner authorization.


## PR-head validation and merge

PR-head Dependency License Inventory [48657406142](https://github.com/armanpreet-singh/meowCord/actions/runs/48657406142) passed 251/251. LiveKit Windows [48657406154](https://github.com/armanpreet-singh/meowCord/actions/runs/48657406154) passed 31/31, including release linking and WebRTC evidence upload. MergeGuard merged PR #82 as `a95fdaad9c8ebcf7f62a40ece630bc48a469912a`.

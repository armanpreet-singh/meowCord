# P0.57 objc2-core-foundation 0.3.2 archive and source evidence

**Status:** Complete. All six P0.57 archive/source stages and all 191 Windows dependency-inventory job steps passed on tested implementation head `3430c0938f15bd341e0f8491d71b6eedd7cc2a76`.

## Selected dependency identity

P0.57 covers the two matching P0.17 standard-SPDX rows for `objc2-core-foundation 0.3.2`:

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `2a180dd8642fa45cdb7dd721cd4c11b1cadd4929ce112ebd8b9f5803cc79d536` |
| `slint-tokio` | `poc/slint-tokio-windows/Cargo.lock` | 0.3.2 | `2a180dd8642fa45cdb7dd721cd4c11b1cadd4929ce112ebd8b9f5803cc79d536` |

The two lockfile rows identify one registry archive and share the same checksum. The recorded P0.17 native-build signal is `NO_P0_17_SIGNAL_RECORDED`. The task does not modify either lockfile, Cargo manifest, package metadata or review-queue disposition.

## License and source provenance

- Crate: `objc2-core-foundation`, version `0.3.2`.
- Published manifest SPDX expression: `Zlib OR Apache-2.0 OR MIT`.
- Upstream repository: `madsmtm/objc2`.
- Immutable upstream commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`.
- Package path: `framework-crates/objc2-core-foundation`.
- Package manifest declares `license.workspace = true`, `version.workspace = true`, and `repository.workspace = true`.
- The root workspace package defaults provide version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX expression `Zlib OR Apache-2.0 OR MIT`, and `license-file = "LICENSE.md"`.
- The package does not declare `license-file.workspace = true`; the workspace license-file default is not inherited by this package.
- The pinned root `LICENSE.md` places Core Foundation in the all-other-crates trio-license group. It separately records uncertainty about distributing works derived from Apple SDKs/Xcode.

The Core Foundation crate must not be described as MIT-only. That would incorrectly carry over the separate, direct-MIT exception used by `objc2-foundation`.

## Implementation

Four package-specific PowerShell scripts were added:

- `scripts/windows/Export-Objc2CoreFoundation032CrateArchiveEvidence.ps1`
- `scripts/windows/Test-Objc2CoreFoundation032CrateArchiveEvidence.ps1`
- `scripts/windows/Export-Objc2CoreFoundation032WorkspaceSourceEvidence.ps1`
- `scripts/windows/Test-Objc2CoreFoundation032WorkspaceSourceEvidence.ps1`

The archive exporter reconciles both lockfiles to one exact registry archive, validates the archive checksum, package identity and SPDX expression, inspects archive entry types and safe paths, captures Cargo VCS metadata, and records license/notice candidates with size and SHA-256 manifests.

The source exporter verifies the archive-derived VCS commit/path before capturing the package manifest, root workspace manifest and root `LICENSE.md` from that immutable commit. It records Git blob SHA-1, byte size and SHA-256 values, and checks the workspace inheritance boundary.

The fixture tests cover shared and conflicting lockfile checksums, archive-member/license-candidate classification, inherited versus direct package license metadata, workspace defaults, the Apple SDK/Xcode caveat, Git blob mutation and VCS path traversal.

The dependency-license workflow contains six package-specific stages: archive capture, archive fixture, archive verification, pinned-source capture, source fixture and source verification. The existing full inventory, SPDX and review-queue checks remain in the workflow.

## Verified Windows CI and artifact results

- **Workflow:** [48342892939](https://github.com/armanpreet-singh/meowCord/actions/runs/48342892939), branch `audit/p0-57-objc2-core-foundation-0-3-2-evidence-p056`, tested head `3430c0938f15bd341e0f8491d71b6eedd7cc2a76`.
- **Result:** success, 191/191 job steps, zero failed steps. All six P0.57 stages passed: archive capture, archive fixture, archive verification, pinned-source capture, source fixture, and pinned-source verification. SPDX validation, captured source-license validation, native-build footprint validation, package-review queue construction and queue tests also passed.
- **Artifact:** [16304107116](https://github.com/armanpreet-singh/meowCord/actions/runs/48342892939/artifacts/16304107116), 9,791,306 bytes, GitHub digest `sha256:d52db2ffba45ba3d6adf5d77ce12484b8be5ed0210dff179c2df05a1b6a59053`. Downloaded ZIP SHA-256 matched this digest; `unzip -t` reported no corrupt members.
- **Independent artifact verification:** 58 SHA-256 manifests and 470/470 file entries passed exact size and SHA-256 checks, with zero missing files or mismatches.
- **Published archive:** 180,804 bytes; SHA-256 `2a180dd8642fa45cdb7dd721cd4c11b1cadd4929ce112ebd8b9f5803cc79d536`, matching both Cargo.lock records. It contains 76 regular entries, zero non-regular entries and zero license/notice candidates.
- **Identity/VCS:** one archive reconciles the `livekit-windows` and `slint-tokio` lockfile rows. Manifest SPDX is `Zlib OR Apache-2.0 OR MIT`; the normalized manifest license-file value is empty. Embedded VCS metadata matches `madsmtm/objc2` commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b` and path `framework-crates/objc2-core-foundation`.
- **Pinned source:** package manifest Git blob `f235f792d5a173d2eec988d3860b275586bc512a`; workspace Cargo.toml blob `2ebd2c878fc38565ec58ee7593352319344d3c37`; root LICENSE.md blob `540ae4c81adb5f64a9f61e222b688880da24300e`. All three were recomputed from artifact file bytes using Git blob framing and matched their recorded IDs. Their SHA-256 values and sizes also matched the source manifest.
- **Review queue:** 839/839 package rows remain OPEN. Both target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN, with zero archive candidates and no P0.17 native-build signal.

This work records package/source license evidence only. It does not resolve the upstream Apple SDK/Xcode-derived-works caveat, select a project license, establish legal compatibility, or grant redistribution approval. No Cargo manifest or lockfile was changed.

## Exact next action

Select P0.58 by reviewing the remaining OPEN standard-SPDX package rows against the current two-lockfile inventory and the P0.17 review appendix. Verify the exact package/version/checksum/upstream identity before creating a new feature branch from this verified P0.57 head. Do not open or merge a pull request without explicit owner authorization.

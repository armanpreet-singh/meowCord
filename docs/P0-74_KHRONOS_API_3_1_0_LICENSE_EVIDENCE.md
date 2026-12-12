# P0.74 khronos_api 3.1.0 archive and registry-input provenance

**Status:** PR [#89](https://github.com/armanpreet-singh/meowCord/pull/89) is open, draft and unmerged on `audit/p0-74-khronos-api-3-1-0-evidence-mainline`, based on main commit `99a9f7fcad2a5d5ba2477dd8f9e3dbc9b2a17484`. The first exact-head Dependency License Inventory run [48839122773](https://github.com/armanpreet-singh/meowCord/actions/runs/48839122773) failed at the P0.74 archive capture gate because the exporter incorrectly required an explicit `package.build = "build.rs"` key. The pinned upstream manifest omits that optional key but includes a root `build.rs`, which Cargo auto-detects. The exporter and regression fixtures now distinguish implicit root-build detection from an explicit key and reject unsupported custom paths. The corrected run [48843351307](https://github.com/armanpreet-singh/meowCord/actions/runs/48843351307) passed Cargo's implicit root build-script check but failed because the original VCS pin used the later `gl-v0.14.0` commit. The package-specific 2019-04-01 version-bump commit `f150967b1c44ae888e6676f93f639ebc82771bdc` is now pinned. On head `63838e0`, the archive VCS comparison passed, but inventory run [48845814875](https://github.com/armanpreet-singh/meowCord/actions/runs/48845814875) found 66 archive payload files instead of the incorrect 48-file expected list. The pinned upstream trees confirm the additional 18 files are nested WebGL proposal and rejected-extension XML files covered by the package glob. The archive/source exporters and fixtures include all 66 entries and classify the 18 nested files as package-only, not runtime-discovered. Commit `8ffb177` corrected the source evidence aggregate to 82 records: 7 parent, 4 gitlinks, 66 payload and 5 context. Inventory [48848290482](https://github.com/armanpreet-singh/meowCord/actions/runs/48848290482) then exposed a separate StrictMode bug: the empty result from `Compare-Object` was not array-wrapped before accessing `.Count`. The exporter now wraps the result and a regression fixture covers empty and non-empty comparisons. Latest exact-head PR inventory [48850549974](https://github.com/armanpreet-singh/meowCord/actions/runs/48850549974) passed archive digest verification, embedded Cargo VCS identity, the implicit root build-script check and all 66 package payload paths, then failed in the archive fixture because it still pinned a raw `license = "Apache-2.0"` line. The exporter now verifies the parsed Cargo manifest license via `Get-TomlString`; the fixture has been updated to assert that comparison and the expected Apache-2.0 value. Fresh exact-head CI and independent artifact verification remain pending.

## Selected dependency identity

P0.74 selects the single P0.17 standard-SPDX review row `slint-tokio / khronos_api 3.1.0`. The crate's version-bump commit is used as its packaging provenance, distinct from the later `gl_generator` umbrella release tag.

| Field | Expected value |
|---|---|
| Project | `slint-tokio` |
| Lockfile | `poc/slint-tokio-windows/Cargo.lock` |
| Package | `khronos_api` |
| Version | `3.1.0` |
| Cargo.lock SHA-256 | `e2db585e1d738fc771bf08a151420d3ed193d9d895a36df7f6f8a9456b911ddc` |
| Cargo SPDX declaration | `Apache-2.0` |
| P0.17 native-build signal | Yes, a root `build.rs` is present. The pinned package manifest omits the optional `package.build` key, so Cargo auto-discovers the conventional root build script. |

The exact name/version/source row occurs once in the Slint lockfile and is absent from the LiveKit lockfile. The pinned upstream `Cargo.toml` does not contain an explicit `build` key; the published package includes a root `build.rs`, which Cargo recognizes by its conventional filename. The exporter records this as `IMPLICIT_ROOT_BUILD_RS` and separately checks the script's presence and contents. It accepts an explicit `build = "build.rs"` only as an equivalent representation, and rejects other custom build paths. No dependency, feature, target or lockfile is changed by this evidence task.

## Immutable package source

- Canonical upstream repository: `rust-windowing/gl-rs`.
- Package release commit: `f150967b1c44ae888e6676f93f639ebc82771bdc` (2019-04-01, "Bump crate versions").
- The later `gl-v0.14.0` commit `ea503e8d5fb6d73c6030e6191ce738cd3bf3433e` has the same package blobs and four submodule gitlinks, but it is not the package's release commit and must not be used as Cargo archive VCS provenance.
- Package path: `khronos_api/`.
- Package manifest Git blob: `17fc4705ea36bd1737cb631be3773ee218e97965`.
- Package README Git blob: `71576fa9f5194a79fec7fbfdafb467203ef8638b`.
- Build script Git blob: `54fbe012094ebdb5503296f1c82aebc57990ecff`.
- Library source Git blob: `c0bcbb3d0a811fc8ce6005ce4fa31d664078c361`.
- Parent `.gitmodules` Git blob: `b69a0bae8998aa88cb387387774948a4d989e9eb`.
- Parent workspace manifest Git blob: `b4d7ce1d2ba739177ba1974e7de299edaaba0fca`.
- Parent repository root LICENSE Git blob: `d645695673349e3947e8e5ae42332d0ac3164cd7`.

The published Cargo VCS metadata must identify the package release commit `f150967b1c44ae888e6676f93f639ebc82771bdc`; the archive exporter compares the embedded SHA exactly. The upstream workspace path `khronos_api` is verified independently from the parent commit's git tree and workspace membership; the optional `path_in_vcs` field is recorded as-is and is not treated as the sole package-path proof.

## Four pinned registry submodules

The parent commit's `.gitmodules` and gitlinks identify these exact source repositories and commits:

| Package submodule | Repository | Pinned commit |
|---|---|---|
| `api` | `KhronosGroup/OpenGL-Registry` | `85d924a5165e7206f4c73c8c10307658dc2bbe10` |
| `api_egl` | `KhronosGroup/EGL-Registry` | `b6b558e7042d67fc7543383bb0e13a075f21d8ab` |
| `api_webgl` | `KhronosGroup/WebGL` | `c987f075bfdca44119175c41f547d849c08983a3` |
| `api_angle` | `google/angle` | `7403dd2cd3764fe96660fe09892e764e9ae1dbca` |

The package manifest globs resolve to 66 expected files in the immutable submodule trees: 3 OpenGL XML registry files, 1 EGL XML registry file, 57 WebGL files, and 5 ANGLE XML registry files. The 57 WebGL files comprise two IDL files and 55 extension XML files. Those 55 XML files include 36 direct extension files discovered by the build script, one packaged template that the build script deliberately excludes, and 18 nested proposal/rejected extension files included by the Cargo glob but not discovered by the root-level extension loop. The exporter requires all 66 files and compares every published archive payload file with its exact pinned source bytes.

The library source directly includes eight files with `include_bytes!`: three OpenGL XML files, one EGL XML file, two ANGLE extension XML files, and two WebGL IDL files. The build script discovers the 36 non-template WebGL extension XML files and emits their `include_bytes!` references. The remaining three ANGLE base XML files are covered by the package include glob, but are not directly named by the current library source or extension-discovery loop.

## Notice and rights-source observations

The pinned source files inspected so far show distinct notice forms that must remain separately represented in the evidence:

- The three OpenGL XML files begin with copyright and Apache License 2.0 text in their file headers.
- The EGL `api/egl.xml` file begins with a Khronos copyright notice and an inline permission grant. No SPDX identifier was observed in that header; this record must not be relabelled as MIT or another SPDX license by inference.
- The two WebGL IDL inputs begin with a Khronos copyright notice and inline permission grant, also without an SPDX identifier in the inspected header.
- The ANGLE extension XML files `scripts/gl_angle_ext.xml` and `scripts/egl_angle_ext.xml` refer to a BSD-style license in the pinned ANGLE repository's `LICENSE`. The exact pinned `LICENSE` contains the three BSD-style redistribution conditions and disclaimer; the pinned `AUTHORS` file is also captured. Both are repository context, not assumed to be embedded in the Cargo package. The evidence records the text signal without mapping it to an SPDX identifier or deciding compatibility.
- The parent `gl-rs` root LICENSE is Apache-2.0 repository context. It is not assumed to be included in the `khronos_api` package archive or to replace the license/notice evidence for submodule payloads.
- The selected OpenGL, EGL and WebGL gitlink commits have no root-level files at the probed `LICENSE`, `LICENSE.txt`, `LICENSE-MIT`, `LICENSE-APACHE`, `COPYING`, `COPYRIGHT` or `NOTICE` paths. This root-path observation does not negate notices embedded in individual registry/specification files.

The exporter classifies only observable text signals and preserves exact source bytes, source paths, immutable commits, Git blob IDs, byte counts and SHA-256 values. A signal label is not a legal determination. Third-party source terms, notice obligations, redistribution conditions, and applicable rights in the registry/specification materials require human review.

## Implementation

The staged task adds four PowerShell files:

- `Export-KhronosApi310CrateArchiveEvidence.ps1`
- `Test-KhronosApi310CrateArchiveEvidence.ps1`
- `Export-KhronosApi310UpstreamSourceEvidence.ps1`
- `Test-KhronosApi310UpstreamSourceEvidence.ps1`

The archive exporter validates the single Cargo.lock row, finds the cached `.crate` by its exact checksum, validates safe tar entry paths and entry types, verifies package metadata and VCS provenance, captures the package tree and package-local license/notice filename candidates, and records the 66 expected payload entries with file hashes and roles.

The source exporter validates parent source blobs and workspace membership; confirms each submodule URL and parent gitlink OID; retrieves the 66 source inputs from immutable commits; compares each source SHA-256 against the extracted published package payload; and records selected README, LICENSE, AUTHORS and root-license-path evidence separately. It also retains the distinction between direct library includes, build-script-discovered WebGL extension inputs, the packaged template, and package-glob-only files.

No Cargo manifest, Cargo.lock, runtime source, dependency version, dependency selection, or distribution behavior is changed.

## Validation status

- Locked package identity and checksum: verified from the repository lockfile.
- Parent tag/commit, package source and source blob identities: verified from GitHub repository data.
- Four parent gitlink OIDs and pinned submodule tree entries: verified from GitHub repository data.
- First exact-head inventory run [48839122773](https://github.com/armanpreet-singh/meowCord/actions/runs/48839122773) reached the P0.74 capture step but failed because the exporter incorrectly required an explicit `build = "build.rs"` manifest key. The pinned source manifest omits that optional key while its root `build.rs` is present. The predicate and fixtures are corrected to distinguish implicit and explicit build-script declarations; rerun validation is required before claiming archive capture.
- 66-file archive-to-pinned-source byte comparison: pending Windows workflow.
- PowerShell regression fixtures and exact-head workflow: pending.
- Artifact size, digest and per-file manifest: pending independent artifact inspection.

## Disposition

The P0.17 `khronos_api 3.1.0` row remains `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN` until published archive evidence and all upstream payload-source evidence are captured and independently reviewed. All 839 generated package-review rows remain OPEN. The Apache-2.0 manifest expression and parent repository LICENSE do not establish legal compatibility or redistribution approval for the embedded Khronos and ANGLE registry/specification materials.

## Next action

Run exact-head Dependency License Inventory CI, inspect the published archive candidate list and payload crosswalk, then independently verify every source/artifact size and SHA-256. Preserve any ambiguous or unclassified notice as an evidence gap, and do not close the P0.17 row as a consequence of evidence collection alone.

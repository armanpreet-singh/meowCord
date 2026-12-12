# P0.74 khronos_api 3.1.0 archive and registry-input provenance

**Status:** Completed and merged through PR [#89](https://github.com/armanpreet-singh/meowCord/pull/89) as merge commit `4426a949716b9c46d5370c84a4c2483259d9a65d` on 2026-12-12 at 07:36:45 UTC. The implementation head was `4585d3ead78ffc84ff55fd9299d9a1508a1c0d7b`; PR #89's exact-head Dependency License Inventory and LiveKit Windows Audio PoC both passed, and the post-merge mainline inventory was started on the merge commit. This report records the final archive/source evidence and its boundaries; the P0.17 package-review disposition remains OPEN.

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

- **Locked identity:** one Slint Cargo.lock row for `khronos_api 3.1.0`; the published archive is 599,718 bytes and its SHA-256 `e2db585e1d738fc771bf08a151420d3ed193d9d895a36df7f6f8a9456b911ddc` matches the lockfile checksum.
- **Cargo VCS metadata:** embedded source commit `f150967b1c44ae888e6676f93f639ebc82771bdc` matches the package-specific version-bump commit. `path_in_vcs` is `NOT_RECORDED`; the package path is independently established from the pinned parent Git tree and workspace manifest.
- **Build script:** the published archive contains root `build.rs`; the manifest omits the optional `package.build` key, so Cargo auto-discovers it. The exporter records `IMPLICIT_ROOT_BUILD_RS`.
- **Package payload:** all 66 archive payload entries match immutable source bytes from four pinned submodule gitlinks: OpenGL=3, EGL=1, WebGL=57 and ANGLE=5. The WebGL extension split remains 36 runtime-discovered XML files, one packaged template excluded from discovery, and 18 nested proposal/rejected XML files included only by the Cargo package glob.
- **Source manifests:** 66/66 archive-to-source SHA-256 comparisons and 78/78 pinned Git blob identities passed. The evidence artifact contains 82 source records (7 parent, 4 gitlinks, 66 payload and 5 context), 66 package crosswalk rows and 21 verified absence probes for selected root-level license/notice paths.
- **Notice classification:** OpenGL XML Apache-2.0 header text, EGL/WebGL inline permission grants without SPDX identifiers, ANGLE BSD-style references and pinned ANGLE LICENSE/AUTHORS context are recorded separately. No SPDX license is inferred for notice text without an identifier.
- **Exact-head Dependency License Inventory:** [run 48864038986](https://github.com/armanpreet-singh/meowCord/actions/runs/48864038986) passed **276/276 steps**. Artifact [16564847408](https://github.com/armanpreet-singh/meowCord/actions/runs/48864038986/artifacts/16564847408) is 13,273,384 bytes; the downloaded ZIP SHA-256 `19878e77586a494b475cb42b399f4da988e8401aa316d0e4aea84b72a82bfdae` matches GitHub's artifact digest.
- **Exact-head LiveKit Windows validation:** [run 48864038926](https://github.com/armanpreet-singh/meowCord/actions/runs/48864038926) passed **30/30 steps**, including Format, Check, Test, environment smoke, Clippy, MSVC Release link, final linker-map capture, DLL imports, archive-member/source crosswalks and evidence uploads.
- **LiveKit artifacts:** native payload [16565790469](https://github.com/armanpreet-singh/meowCord/actions/runs/48864038926/artifacts/16565790469), 243,727,163 bytes, SHA-256 `856a0d75b838f1431be1dc0baab3d3756dbbef2b8581fc31bff6b5627101189e`; WebRTC provenance [16565154333](https://github.com/armanpreet-singh/meowCord/actions/runs/48864038926/artifacts/16565154333), 11,067,411 bytes, SHA-256 `401b206f14b11db59e6da9726150f7a4936ce14b6fa7936e4784509388540739`. Both downloaded ZIP digests match GitHub's artifact metadata.
- **Related WebRTC evidence limits:** the pinned `webrtc-win-x64-release.zip` is identified by archive SHA-256 `862403fcb248c7d8803487e4c22b8821c6130e89100cb9c69be95ef45ff46146`; one named `LICENSE.md` candidate was copied. Its `webrtc.lib` listing contains 3,156 members and has SHA-256 `3e5959b5320579814706848a0641224db22f03a374493e90cbd235948977f930`. The final linker map has 1,883 uniquely attributed members, 249 ambiguous basename matches and 1,024 members without a map symbol reference. Five selected source candidates have unique map attribution; 93 textual include directives across those files were inventoried. These records do not constitute full WebRTC source closure, a complete object-extraction trace or full third-party license coverage.
- **MergeGuard:** [run 48869599602](https://github.com/armanpreet-singh/meowCord/actions/runs/48869599602) completed successfully. PR #89 subsequently merged as the exact merge commit above.
- **Post-merge mainline inventory:** [run 48947861514](https://github.com/armanpreet-singh/meowCord/actions/runs/48947861514) passed **276/276 steps** on merge commit `4426a949716b9c46d5370c84a4c2483259d9a65d`. Artifact [16605139800](https://github.com/armanpreet-singh/meowCord/actions/runs/48947861514/artifacts/16605139800) is 13,273,384 bytes; downloaded ZIP SHA-256 `c7e9b0c8708a536c081415a2989b1d44e3f7330b8db4c4e379f7c92e45debb61` matches GitHub's artifact digest. Its generated review queue contains 839 rows, all `OPEN`.

## Disposition

The P0.17 `khronos_api 3.1.0` row remains `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`. The published crate contains zero package-local LICENSE/NOTICE filename candidates, and its Cargo VCS metadata does not record `path_in_vcs`. The upstream Khronos and ANGLE payloads have observable notice signals that require human license-scope and redistribution review. The Apache-2.0 Cargo expression and the parent repository LICENSE do not establish legal compatibility or redistribution approval for embedded registry/specification material.

All 839 generated package-review queue rows remain OPEN. Evidence collection does not close a review row and is not a legal clearance or redistribution decision.

## Next action

P0.74 is complete and merged, and the post-merge main inventory passed 276/276. The next selected evidence task is the paired `slint-tokio / libseat 0.2.4` and `libseat-sys 0.2.0` records. Verify each published archive checksum and embedded Cargo VCS metadata independently, establish each package's immutable source commit and workspace path, then inspect native build/link behavior and package/source license and notice candidates. Preserve both P0.17 rows as OPEN pending human review.


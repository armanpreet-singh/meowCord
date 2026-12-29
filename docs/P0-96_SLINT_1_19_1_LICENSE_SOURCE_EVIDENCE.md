# P0.96: Slint 1.19.1 Custom License-Reference and Source Evidence

**Status:** Complete evidence capture on exact PR head. The project owner selected the Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0 for integrating Slint 1.19.1 into the desktop application; the decision is recorded in P0.83. All thirteen package-review rows remain `P1 / OPEN`; this evidence record does not make package-level license or notice decisions.

## Decision and attribution status reconciliation (2026-12-29)

- The current owner-approved route is Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0 for Slint 1.19.1 integrated into the desktop application. The project MIT license applies to MeowCord-authored material and does not relicense Slint. See `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md` and `docs/PRODUCT_AND_DISTRIBUTION_DECISIONS.md`.
- P0.111 adds Slint's `AboutSlint` widget to the existing Slint/Tokio PoC through the top-level Help → About meowCord route. The change has not been compiled or manually exercised because testing is postponed. It is PoC-level implementation evidence, not proof that a future production client satisfies the distribution requirement.
- Before distributing a binary, the integrated production client must display the AboutSlint widget in an accessible top-level About screen/dialog, or the public download page must clearly display the Slint attribution badge.
- The owner-selected framework route and PoC attribution implementation do not close the thirteen Slint package-review rows. Keep all thirteen `P1 / OPEN`; do not alter their raw Cargo expressions or infer package-level legal clearance.

## P0.113 human review worksheet (2026-12-29)

The package-by-package review worksheet is [P0.113: Slint 1.19.1 Human License Review Worksheet](P0-113_SLINT_1_19_1_HUMAN_REVIEW_WORKSHEET.md). It records all thirteen package identities, exact archive hashes, pinned upstream subdirectories, the Windows x64 MSVC normal/build dependency-tree membership, and the separate `custom-build` signals. It also provides one blank reviewer record per package plus a consolidated notice/attribution determination.

The worksheet is a structured review aid only. The thirteen rows remain `P1 / OPEN`; no package-level conclusion, raw Cargo expression, notice disposition, or redistribution approval is inferred. The target-tree and build-script fields are engineering context, not proof of shipped binary contents.

## Why this task was selected

The post-merge Dependency License Inventory run [51011283664](https://github.com/armanpreet-singh/meowCord/actions/runs/51011283664) on main commit `2e315e49ea767d421470ded8b7fa95edf910a521` produced artifact [17527740945](https://github.com/armanpreet-singh/meowCord/actions/runs/51011283664/artifacts/17527740945), 18,444,596 bytes, GitHub-reported digest:

`sha256:6e3900a5d4e240e6fbe8acf73bea60344670c9e68480fe6afca90fdef9e2fa70`.

The artifact was downloaded and independently checked: its SHA-256 matched that digest and `unzip -t` reported no archive errors. Its package-review queue contains 839 rows, including 13 Slint 1.19.1 dependency rows classified `P1 / CUSTOM_REFERENCE_MISSING_EVIDENCE / OPEN`. Each has zero candidate license/notice files captured by the existing inventory collector and the same raw Cargo expression:

`GPL-3.0-only OR LicenseRef-Slint-Royalty-free-2.0 OR LicenseRef-Slint-Software-3.0`.

The inventory's six Slint rows with a separate `custom-build` signal are `i-slint-backend-linuxkms`, `i-slint-backend-selector`, `i-slint-backend-testing`, `i-slint-backend-winit`, `i-slint-compiler`, and `i-slint-renderer-skia`. A build-script signal is not proof that a native binary is shipped. The workflow captures target-specific Cargo dependency output so lockfile presence is not confused with the Windows normal/build dependency closure.

The inventory input lockfile copied into that artifact has SHA-256 `f8ad4ca070173533c87f2421bbb1e3dd1e65ade7c4e76f91626df42e9c86f03c`. The evidence runner fails closed if this task is run against a different lockfile; a changed lock must be re-selected from a fresh inventory.

## Exact selected package records

All records below are crates.io packages at version 1.19.1 in `poc/slint-tokio-windows/Cargo.lock`. Checksums are the exact lockfile SHA-256 values.

| Package | Pinned upstream subdirectory | Cargo.lock SHA-256 |
|---|---|---|
| `slint` | `api/rs/slint` | `1c513481458768be8e3521948c1d00d3b90b6a56df93790a77773c69cbda1a60` |
| `slint-build` | `api/rs/build` | `b4f942e3dff10848c7027e465ecdde27297cff5f8db597800d61922e8c083931` |
| `slint-macros` | `api/rs/macros` | `100eae657ddb5e10b8f3a5d61ac11ee6c8a9690d832673e89f117f1425259a66` |
| `i-slint-backend-linuxkms` | `internal/backends/linuxkms` | `8d422c55c4b1b564d5622edfbb99036a68b558dbfee3f48257cc11c6cd4ba105` |
| `i-slint-backend-selector` | `internal/backends/selector` | `413d6a72d11da38259d1b53c6a32b60dbf820aef6b95d73fc236bdf76bdae316` |
| `i-slint-backend-testing` | `internal/backends/testing` | `930e2c0fc1722c5e14b5dca9ac3e1f11e7cf60f5f8ba50bc208b0671cebcdbe2` |
| `i-slint-backend-winit` | `internal/backends/winit` | `2d170c0918bd38f3afd3dcced2056f8741b8652867ab2554d58a47ad870eab09` |
| `i-slint-common` | `internal/common` | `676891b286d16a92564780d48b8890f2eca3a49f02b5ecdaa0201e84cb9c10b0` |
| `i-slint-compiler` | `internal/compiler` | `1667da24d1930e9f28e41a987e74611c6c923598d7c67a338ed585ad8b43a900` |
| `i-slint-core` | `internal/core` | `8764dedbc051cd5813c320dfe91e0c5be99169f171e1385c6fc183ae7e1b90ba` |
| `i-slint-core-macros` | `internal/core-macros` | `c3321045008b1322dec5101fb5de8ebd32b28862ebefe4ef65ab30b6096e09ac` |
| `i-slint-renderer-skia` | `internal/renderers/skia` | `8cfe63a57dc99c4a502b5cd805458380a98bcd30c80b21260d40597026fea11b` |
| `i-slint-renderer-software` | `internal/renderers/software` | `5ec483856c0dc16a6ad3d9048162231db2e018a389625967ce975ad8025d9b33` |

## Pinned upstream source

- Repository: [slint-ui/slint](https://github.com/slint-ui/slint).
- Tag: [v1.19.1](https://github.com/slint-ui/slint/tree/v1.19.1).
- Tag commit: `5d235f5fbf237c74d18c1c6af4dd1821fe46acd0`.
- Commit tree: `43e8bd7863e68f7093a801f893d16a8ec26e72e7`.
- GitHub's commit API reports signature verification as `verified=false`, reason `unsigned`. This record deliberately does not claim a signed or cryptographically verified upstream commit.

All thirteen package manifests and Cargo VCS records identify the pinned commit and the subdirectories listed above. The runner fetched the tag ref and commit record independently, enumerated the complete, non-truncated 6,688-blob Git tree, and compared each crate's VCS metadata and original manifest to the pinned source. All thirteen original package manifests matched. The normalized manifest in a crate archive is generated package metadata and is recorded separately.

## Captured and verified license-source material

The pinned upstream tree contains:

| Source path | Git blob SHA-1 | Purpose |
|---|---|---|
| `LICENSE.md` | `ae09ae81c223c8eb1a5f90fe7254a1e8fd10442a` | Upstream license overview |
| `LICENSES/GPL-3.0-only.txt` | `d41c0bd98feb776ef7d81efbc1b5447e0284a187` | GPL text |
| `LICENSES/LicenseRef-Slint-Royalty-free-2.0.md` | `f087009734518f4b71987ca43915af1d9ed76547` | Custom royalty-free term |
| `LICENSES/LicenseRef-Slint-Software-3.0.md` | `e5db7d07d0ae98adb6341366c834169695a852ff` | Custom commercial term |
| `REUSE.toml` | `05e00faad6c6f53871c985bec73e1e449248a1f3` | File-level SPDX/REUSE metadata |
| `Cargo.toml` | `2c6a55c093aa84c587ccaff420e37e8141690fbf` | Workspace license expression |

The pinned source tree contains 39 package-local `LICENSES/` symlinks, all with Git mode `120000`. The evidence runner verified all 39 symlink targets and all 39 published crate license files. Every archive file is byte-identical to the corresponding pinned root license text (`EXACT_ROOT_LICENSE_TEXT`). The normalized archive comparison CSV now records the verified result rather than a pending placeholder. This distinguishes the upstream source-tree link from the materialized file inside each published crate.

The upstream `LICENSE.md` describes the Slint framework's three licensing routes: GPLv3, a royalty-free desktop/mobile/web license with attribution conditions and an embedded-use exclusion, and a paid commercial license. This summary is not a compatibility opinion. The project owner subsequently selected the Royalty-free Desktop, Mobile, and Web Applications License 2.0 for integrating Slint 1.19.1 into the desktop application, as recorded in P0.83. That project-level route selection remains subject to its conditions and does not resolve the thirteen package-specific human reviews.

## Validation workflow

Workflow: [P0.96 Slint 1.19.1 custom license source evidence](../.github/workflows/p0-96-slint-license-evidence.yml).

Exact PR-head validation passed on final feature head `f1bb048072ae9d1d9f21d3826d834076bc491204`:

- Push run [51021087078](https://github.com/armanpreet-singh/meowCord/actions/runs/51021087078): success.
- Pull-request run [51021096301](https://github.com/armanpreet-singh/meowCord/actions/runs/51021096301): success.
- MergeGuard run [51021115523](https://github.com/armanpreet-singh/meowCord/actions/runs/51021115523): success.
- Final exact-head evidence artifact [17531561898](https://github.com/armanpreet-singh/meowCord/actions/runs/51021096301/artifacts/17531561898), 7,049,854 bytes, GitHub SHA-256 `8964b991e3bcccc03b4860f41ea43afa4a255ed06a7beef898bd335e6837adfd`. It was downloaded independently, its SHA-256 matched GitHub, and `unzip -t` passed. The archive comparison CSV contains 39 `EXACT_ROOT_LICENSE_TEXT` rows and zero pending comparison placeholders.

The Windows job tested PowerShell syntax and fixed lockfile/hash fixtures, verified all thirteen crate archive checksums and VCS identities, captured the pinned license texts/REUSE metadata, checked 39 symlinks and 39 archive license copies, crosswalked all thirteen original manifests, and captured the `cargo tree` normal/build and feature outputs for `x86_64-pc-windows-msvc`. This establishes reproducible provenance evidence, not legal approval.

The target-specific normal/build tree contains ten of the thirteen locked Slint packages: `slint`, `slint-build`, `slint-macros`, `i-slint-backend-selector`, `i-slint-backend-winit`, `i-slint-common`, `i-slint-compiler`, `i-slint-core`, `i-slint-core-macros`, and `i-slint-renderer-software`. `i-slint-backend-linuxkms`, `i-slint-backend-testing`, and `i-slint-renderer-skia` were not present in that tree. This is graph evidence for this target and edge selection, not proof of shipped binary contents.

## Review boundary and remaining blockers

- Keep all thirteen package rows `P1 / OPEN` until a human reviews the captured package archive, upstream terms, third-party notices and the intended distribution path.
- Do not rewrite the raw Cargo expression, choose GPL/royalty-free/commercial terms, or infer that the SPDX `OR` settles product compatibility.
- Do not infer that every lockfile package is linked into the Windows executable. Use the captured target-specific normal/build dependency tree; dev-only and inactive optional/platform packages remain distinct.
- Do not interpret `custom-build` signals as proof of shipped native code. Native artifacts and upstream notices require separate review.
- P0.83 is complete for the owner-approved project license decision and repository-owned package metadata. The selected route is MIT for MeowCord-authored code plus Slint Royalty-free 2.0 for Slint integrated into the desktop application. This does not close any of the thirteen Slint package-review rows or provide blanket compatibility approval.
- P0.2 Slint GUI acceptance passed by owner-reported manual Windows 10 Enterprise testing on 2026-12-23 (see `docs/WINDOWS_PHASE0_ACCEPTANCE.md`). P0.3 remains partial: two-client room join, microphone publication, bidirectional audible playback, mute propagation, and disconnect/device lifecycle remain unverified. The owner postponed those physical checks on 2026-12-28. P0.4 remains blocked on P0.3. Do not advance Phase 1 on CI alone.

This task changes no dependency versions, manifests, Cargo.lock files, package license declarations, runtime source or architecture.

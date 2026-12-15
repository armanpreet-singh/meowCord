# P0.81 spirv 0.4.0+sdk-1.4.341.0 Archive and Source Evidence

**Status:** Exact PR-head Dependency License Inventory passed 283/283 on 2026-12-15 in run [49595473785](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473785). Artifact [16907146874](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473785/artifacts/16907146874) was downloaded, digest-verified and ZIP-tested. All 15 archive-manifest and 39 source/context-manifest entries match recorded sizes and SHA-256. LiveKit Windows run [49595473800](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473800) passed. MergeGuard [49595699749](https://github.com/armanpreet-singh/meowCord/actions/runs/49595699749) passed, and PR [#98](https://github.com/armanpreet-singh/meowCord/pull/98) merged at 4cfcfbc900a951a75e7512899de1bc506d66b968 on 2026-12-15 at 17:05:29 UTC. Post-merge main Dependency License Inventory [49597827578](https://github.com/armanpreet-singh/meowCord/actions/runs/49597827578) passed 283/283 on merge commit 4cfcfbc900a951a75e7512899de1bc506d66b968. Artifact [16907288658](https://github.com/armanpreet-singh/meowCord/actions/runs/49597827578/artifacts/16907288658), 15,045,769 bytes, SHA-256 aebd692c569db2ef877ab424cd48624167ef235cf5ff4c76de13bcce7a145951, was downloaded, digest-verified and ZIP-tested. Its regenerated queue contains 839/839 OPEN rows. The P0.81 archive checksum, five source crosswalks and 35 upstream-evidence records are present in the post-merge artifact. Keep the package-review row OPEN.

## 1. Scope and exact package identity

P0.81 captures the single standard-SPDX inventory row for slint-tokio / spirv 0.4.0+sdk-1.4.341.0.

| Field | Verified value |
|---|---|
| Cargo project | slint-tokio |
| Registry package | spirv |
| Version | 0.4.0+sdk-1.4.341.0 |
| Cargo.lock SHA-256 | d9571ea910ebd84c86af4b3ed27f9dbdc6ad06f17c5f96146b2b671e2976744f |
| Cargo SPDX expression | Apache-2.0 |
| Upstream repository | gfx-rs/rspirv |
| Release tag | rspirv-0.13.0 |
| Annotated tag object | 65633ea8a350d84f8f4a3f05c87b1a53a602eacb |
| Tag-resolved source commit | 8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4 |
| Package path in repository | spirv |
| Published archive root | spirv-0.4.0+sdk-1.4.341.0 |

The release tag object resolves to the immutable commit above. The exact spirv/Cargo.toml at that commit directly declares license = "Apache-2.0" and repository https://github.com/gfx-rs/rspirv. The crate describes Rust definitions of SPIR-V structures, enums and constants.

## 2. Published Cargo archive checks

scripts/windows/Export-Spirv040ArchiveEvidence.ps1 obtains the exact .crate bytes from Cargo's registry cache and checks the archive SHA-256 against the Slint Cargo.lock row. It inventories archive members, rejects unsafe paths, non-regular entries and reparse points, validates both normalized and original package manifests, and records all package files with byte sizes and SHA-256 values.

The capture also checks .cargo_vcs_info.json against the pinned RSPIRV release commit and package path. Package-local license/notice candidates are recorded as found or absent. The implementation does not assume the repository-root LICENSE is included inside the published crate.

The package manifest has no build or links entry. The published package is expected to have no build.rs; the exporter records those facts as package metadata and does not classify this crate as a native build/link dependency.

## 3. Pinned RSPIRV source crosswalk

scripts/windows/Export-Spirv040UpstreamSourceEvidence.ps1 crosswalks every published source member to gfx-rs/rspirv@8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4, package path spirv. Each matched source file is verified by byte size, SHA-256 and Git blob SHA-1. Normalized Cargo metadata, VCS metadata and a package-generated lockfile are kept as separate context rather than misclassified as upstream source.

The source capture retains the RSPIRV repository-root LICENSE, workspace manifest, package generator manifest, .gitmodules, generator documentation and generator source files. These are upstream context, not published package members.

## 4. Generated SPIR-V material and Khronos input provenance

The RSPIRV release pins autogen/external/SPIRV-Headers as a Git submodule. The exporter verifies that the gitlink in the exact RSPIRV release commit resolves to:

- Repository: KhronosGroup/SPIRV-Headers
- Submodule commit: 04f10f650d514df88b76d25e83db360142c7b174

The pinned autogen/external/README.md states that AutoGen uses SPIR-V grammar facts from SPIRV-Headers, with modifications to the class field of spirv.core.grammar.json. The pinned generator source reads the unified1 core grammar and discovers extended instruction set grammar JSON files.

P0.81 therefore captures the Khronos LICENSE, the unified1 core grammar, and the complete extended-instruction grammar input set used by the generator. Every captured input is pinned to the submodule commit and recorded with byte size, SHA-256 and Git blob SHA-1. These files are categorized as separate generator-input provenance, not as files included in the published Rust crate.

The Khronos license file contains scoped file-family provisions. Capturing it and the exact grammar inputs preserves evidence for a subsequent license/notice review; this task does not interpret every file-level grant or determine the legal status of all generated output.

The generated spirv/autogen_spirv.rs is separately crosswalked as a published crate file to the exact RSPIRV release source. It is not represented as a byte-for-byte copy of the Khronos JSON grammar.

## 5. Validation and evidence boundaries

The workflow executes:
- Test-Spirv040EvidenceScripts.ps1 for PowerShell syntax and helper import checks.
- Test-Spirv040ArchiveEvidence.ps1 for positive archive capture and negative Cargo.lock checksum mismatch coverage.
- Test-Spirv040UpstreamSourceEvidence.ps1 for pinned-source controls and Git blob mutation fixture.
- Invoke-Spirv040Evidence.ps1 for end-to-end archive, source crosswalk, submodule gitlink, and evidence-manifest verification.

Exact-head Dependency License Inventory run [49595473785](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473785) passed all 283 steps, including the P0.81 capture, SPDX validation, source-license checks, native-footprint inventory, review-queue generation and queue tests. Its artifact [16907146874](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473785/artifacts/16907146874) is 15,045,769 bytes with SHA-256 `720ea57dd40fa6ee2aef8ffca62d772eea097d231af5acd0bfc744cf3a1044fd`. The ZIP digest matched GitHub's digest and ZIP integrity passed. The archive evidence manifest contains 15 records and the source/context manifest contains 39 records; every referenced file matched its recorded byte size and SHA-256. The exact `.crate` archive is 41,285 bytes and its SHA-256 matches the Slint Cargo.lock checksum. All five published source members match the pinned RSPIRV source by byte size, SHA-256 and Git blob SHA-1. The upstream evidence CSV records 34 items, including the RSPIRV license/generator context and Khronos LICENSE plus 16 grammar inputs pinned to the submodule commit. The package archive has zero package-local license/notice filename candidates and no build.rs or Cargo native-build signal. LiveKit Windows run [49595473800](https://github.com/armanpreet-singh/meowCord/actions/runs/49595473800) has passed 28 steps and reached its final native binary/WebRTC artifact upload; its final conclusion remains pending. PR #98 remains open and unmerged.

No Cargo manifest, Cargo.lock, application source, runtime dependency, or license metadata is changed by this task. No performance measurement is applicable because this is evidence tooling only.

## 6. Review disposition

The P0.17 spirv 0.4.0+sdk-1.4.341.0 package-review row remains **P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN**. All 839 generated package-review rows remain OPEN pending human review of package archive contents, license and notice scope, generated material, compatibility and the project's distribution route.

This evidence capture is not legal advice, a choice of license, a compatibility determination, distribution approval, or confirmation that the repository-root and Khronos license texts are sufficient for every published or generated file.

## 7. Acceptance criteria

- The unique Slint Cargo.lock row matches the expected registry package, version and checksum.
- The original published .crate archive SHA-256 matches Cargo.lock.
- Both manifests declare the exact package identity, repository and Apache-2.0 expression.
- The Cargo VCS metadata matches the exact release commit and spirv package path.
- Every published source member is crosswalked to immutable RSPIRV source by size, SHA-256 and Git blob SHA-1.
- The package license/notice candidate inventory is retained without substituting root repository context.
- The RSPIRV submodule gitlink matches the pinned Khronos SPIRV-Headers commit.
- The Khronos license and generator grammar inputs are separately captured with exact pinned Git identities.
- Positive and negative regression fixtures pass.
- Both output manifests pass exact file-size and SHA-256 validation.
- The package-review row and all 839 review rows remain OPEN.

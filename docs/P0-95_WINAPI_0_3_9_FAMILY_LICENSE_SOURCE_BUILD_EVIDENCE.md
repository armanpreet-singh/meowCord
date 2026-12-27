# P0.95: winapi 0.3.9 Package-Family Archive, Source and Build Evidence

**Status:** Complete; PR #120 merged as `12c90997faea6cccdd99ba42ba8719e0b7302304`. Exact-head dedicated Windows validation, Dependency License Inventory, LiveKit Windows and MergeGuard checks passed.
**Selection:** Post-merge mainline Dependency License Inventory artifact [17368093368](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832841/artifacts/17368093368), 18,444,599 bytes, SHA-256 acb758dcbf35b3380c7eb8888c83418cf982b8d13673a814b8033d586033b7ff. The package-review queue contains 839 rows, all OPEN.
**Upstream repository:** https://github.com/retep998/winapi-rs.
**Pinned release:** tag 0.3.9, commit 796a8e6c2971dc2ff1bcff166e6671284f9b5b6b; GitHub reports the commit signature verified.
**Raw Cargo license:** MIT/Apache-2.0, preserved verbatim as UNRESOLVED_LEGACY_SLASH.

## Selected Cargo.lock records

| Package | Version | Cargo.lock SHA-256 | Queue classification |
|---|---:|---|---|
| winapi | 0.3.9 | 5c839a674fcd7a98952e593242ea400abe93992746761e38641405d28b00f419 | P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN |
| winapi-i686-pc-windows-gnu | 0.4.0 | ac3b87c63620426dd9b991e5ce0329eff545bccbbb34f3be09ff6fb6ab51b7b6 | P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN |
| winapi-x86_64-pc-windows-gnu | 0.4.0 | 712e227841d057c1ee1cd2fb22fa7e5a5461ae8e48fa2ca79ec42cfc1931183f | P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN |

The root winapi inventory row records two package-local candidates: LICENSE-APACHE SHA-256 b40930bbcf80744c86c46a12bc9da056641d722716c378f5659b9e555ef833e1 and LICENSE-MIT SHA-256 ce7bc3499fee93d5022ef430d5e4201e79a6d9154f3974e42f41349f0569e09b. The two GNU helper package rows have zero package-local candidates in the generated inventory. The source exporter separately captures helper subdirectory license files; repository source context is not silently promoted into package archive evidence.

All three rows carry a custom-build signal. The LiveKit MSVC native footprint records winapi features fileapi, handleapi, processthreadsapi, std, winbase and winerror. The five module-feature nodes (std is a standard Cargo feature) resolve through the root build-script DATA graph to system-library link candidates advapi32, cfgmgr32, kernel32 and user32. The root build script emits cargo:rustc-link-lib metadata; default link kind is dylib, while WINAPI_STATIC_NOBUNDLE selects static-nobundle. Its winapi_ prefix is added only for Windows GNU targets when WINAPI_NO_BUNDLED_LIBRARIES is absent.

The helper manifests are target-specific dependencies for i686-pc-windows-gnu and x86_64-pc-windows-gnu. Their build scripts add a package-local lib search path only for the matching GNU target and only when WINAPI_NO_BUNDLED_LIBRARIES is absent; they do not themselves emit cargo:rustc-link-lib. The helper source tree contains architecture-specific lib/*.a archives, which P0.95 records as GNU import-library payloads and crosswalks to the immutable source tree. This does not imply these archives are part of the current x86_64-pc-windows-msvc application link.

## Validation method

- Fetch all three locked crates from Cargo's registry cache and validate exact SHA-256 against the corresponding LiveKit Cargo.lock record.
- Reject unsafe paths, duplicate archive members, links and special entry types, and extracted reparse points.
- Validate package identity, raw license metadata, repository and Cargo VCS commit/subdirectory for each package.
- Verify the upstream 0.3.9 tag resolves to the expected signed source commit.
- Query the recursive immutable Git tree once, then crosswalk every non-generated published member by byte size and Git blob SHA-1. Classify generated Cargo metadata separately.
- Download and hash upstream root/helper manifests, build scripts, license files, README and root source-header probe against the same commit.
- Analyze root build.rs feature closure and system-library link candidates; separately validate helper GNU target-gated search-path rules.
- Enumerate and hash every lib/*.a member found in the published helper archives. Classify these as GNU import-library archives, not compiled application binaries.
- Hash generated evidence outputs in SHA-256 manifests.

## Verified workflow results

PR [#120](https://github.com/armanpreet-singh/meowCord/pull/120) merged on 2026-12-21 as `12c90997faea6cccdd99ba42ba8719e0b7302304` (feature head `65c414ed86d07c09d1e4947b7e20be3322523984`). On that exact feature head, the dedicated P0.95 Windows workflow passed on push [50828764545](https://github.com/armanpreet-singh/meowCord/actions/runs/50828764545) and pull request [50828777949](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777949). Dependency License Inventory [50828777999](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777999), LiveKit Windows [50828777917](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777917), and MergeGuard [50828777901](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777901) also passed. Post-merge on `12c90997faea6cccdd99ba42ba8719e0b7302304`, Inventory [50831695852](https://github.com/armanpreet-singh/meowCord/actions/runs/50831695852), LiveKit Windows [50831695827](https://github.com/armanpreet-singh/meowCord/actions/runs/50831695827), and MergeGuard [50833771304](https://github.com/armanpreet-singh/meowCord/actions/runs/50833771304) passed. The exact-head P0.95 PR run produced artifact [17450146130](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777949/artifacts/17450146130), 17,725,823 bytes, GitHub-reported digest `sha256:2837d27679a7af365bc64c4aeb19f4a23d1b4c387c6d30ebdd85952d8ea2ad86`. Follow-up verification on 2026-12-27 independently downloaded this artifact; the local SHA-256 matched the GitHub digest exactly and `unzip -t` reported no errors.

## Review boundary

P0.95 is provenance and build-behavior evidence only. Keep all three P1 package-review rows OPEN. Do not interpret MIT/Apache-2.0 as SPDX OR/AND, infer compatibility, or claim legal clearance or redistribution approval. No Cargo manifest, Cargo.lock, dependency version, runtime source or architecture change is in scope. P0.83 remains separately blocked on the project owner's explicit license/distribution decision for the two repository-owned PoC packages.

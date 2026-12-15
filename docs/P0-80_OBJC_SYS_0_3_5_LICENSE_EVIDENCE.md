# P0.80 objc-sys 0.3.5 Published Archive and Source Evidence

**Status:** PR [#97](https://github.com/armanpreet-singh/meowCord/pull/97) is open on branch `audit/p0-80-objc-sys-0-3-5-evidence`; current head is `f66b162cadb114d778bcde1045a7224fbb7d8dcb`. An initial push run failed at PowerShell syntax validation on `$archiveName:`; commit `b68ad998` fixes the interpolation. The LiveKit Windows branch/path filters were added in `f66b162`. Fresh exact-head Windows validation is pending.

## 1. Exact package identity

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Registry package | `objc-sys` |
| Version | `0.3.5` |
| Cargo.lock SHA-256 | `cdb91bdd390c7ce1a8607f35f3ca7151b65afc0ff5ff3b34fa350f7d7c7e4310` |
| Declared SPDX expression | `MIT` |
| Repository | `madsmtm/objc2` |
| Release tag | `objc-sys-0.3.5` |
| Tag-resolved source commit | `4fc083f1c6d6784577e38b0ee8dbd344481e2fd2` |
| Package path | `crates/objc-sys` |

The annotated tag object `977d84c13596007c88fee919d225447f3f3d676c` resolves to the exact commit above. The package manifest directly declares `license = "MIT"` and `repository = "https://github.com/madsmtm/objc2"`. It does not inherit its license from `workspace.package`.

## 2. Published archive evidence

The Windows exporter obtains the exact `objc-sys-0.3.5.crate` bytes from Cargo's registry cache and verifies the archive SHA-256 against the unique Slint Cargo.lock row. It records the package member list, entry types, sizes and SHA-256 hashes, then preserves the archive, normalized/original manifests and `.cargo_vcs_info.json`.

The P0.17 inventory says the package has zero package-local license/notice candidates. P0.80 asserts this against the actual published archive. If the archive contains a license/notice candidate, the exporter fails rather than silently accepting the old inventory finding.

The upstream repository-root `LICENSE.txt` is not inside `crates/objc-sys` and is not treated as package-local notice evidence.

## 3. Immutable source crosswalk

The source exporter reads the archive-derived VCS identity and crosswalks every published source member to `madsmtm/objc2@4fc083f1c6d6784577e38b0ee8dbd344481e2fd2`. Each member must match on byte size, SHA-256 and Git blob SHA-1.

Generated normalized Cargo metadata and `.cargo_vcs_info.json` are classified as package metadata, not upstream source. `Cargo.toml.orig` maps to the original upstream `crates/objc-sys/Cargo.toml`. A package `Cargo.lock`, if present in the archive, is retained as generated package context rather than source.

The package manifest, root workspace manifest and root `LICENSE.txt` are retained as separate evidence scopes. The pinned root license text is checked for the MIT grant and conditions. The workspace manifest includes `crates/*` and does not define a workspace package license field; the crate's own manifest directly declares MIT.

## 4. Native build and linker provenance

The package is not a pure-Rust leaf dependency. P0.80 records the package metadata and source signals independently from its SPDX expression:

- Cargo `links = "objc_0_3"`.
- Cargo `build = "build.rs"`.
- The build script emits `rustc-link-lib=dylib=objc` for Apple/GNUstep/WinObjC-style runtime selections and `rustc-link-lib=dylib=objfw-rt` for ObjFW.
- The optional `unstable-exception` feature enables optional `cc` build dependency use.
- When enabled, the build script compiles `extern/exception.m` with Objective-C exception/runtime flags.

These are source-level build/link declarations. P0.80 does not claim that ObjFW, GNUStep, WinObjC or the Apple Objective-C runtime is present in the Windows PoC binary; the exact target-specific native footprint remains separately determined by Cargo metadata/build output and Windows linker evidence.

## 5. Review disposition

The P0.17 row remains **P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN**. The archive has no package-local license/notice candidate, even though upstream repository context contains MIT text. This evidence does not determine whether repository-root text is legally sufficient for the published crate, whether all generated/SDK-derived materials are covered, or whether redistribution is approved.

All 839 generated package-review rows remain OPEN pending separate human license, notice and native-payload review.

## 6. Validation gates

The P0.80 Windows workflow must pass all of the following on the exact PR head:

1. The single `slint-tokio / objc-sys 0.3.5` Cargo.lock row matches the expected checksum; the LiveKit lockfile contains no such row.
2. The downloaded archive matches the Cargo.lock SHA-256 and contains only safe, regular archive entries.
3. Both normalized and original package manifests match the package identity, direct MIT declaration, repository, `links` and `build` metadata.
4. The archive-derived Cargo VCS commit and package path match the exact tagged source commit and `crates/objc-sys`.
5. The archive member inventory confirms zero package-local LICENSE/NOTICE candidates and retains `build.rs` and `extern/exception.m`.
6. Every published source member crosswalks to pinned Git by size, SHA-256 and Git blob SHA-1.
7. The upstream workspace and root MIT license are captured as separate context, not substituted for package members.
8. Native build/link facts are preserved, and all output file manifests pass size/SHA-256 verification.

No package-review row is closed by this task.

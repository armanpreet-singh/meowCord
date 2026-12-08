# P0.42 objc2-foundation 0.3.2 Crate Archive and Workspace License Evidence

## 1. Scope

P0.42 captures one registry archive and archive-derived upstream source for two P0.17 package-review records.

| Project | Package | Version | Cargo.lock SHA-256 | Cargo SPDX | P0.17 native-build signal |
|---|---|---:|---|---|---|
| livekit-windows | objc2-foundation | 0.3.2 | e3e0adef53c21f888deb4fa59fc59f7eb17404926ee8a6f59f5df0fd7f9f3272 | MIT | No |
| slint-tokio | objc2-foundation | 0.3.2 | e3e0adef53c21f888deb4fa59fc59f7eb17404926ee8a6f59f5df0fd7f9f3272 | MIT | No |

Both lockfiles resolve to the same package version and checksum. The task does not change either Cargo manifest or lockfile, dependency declaration, SPDX expression, feature or build configuration.

## 2. Exact published archive

scripts/windows/Export-Objc2Foundation032CrateArchiveEvidence.ps1 reads both Cargo.lock files and requires exactly one registry-sourced package record in each project. It rejects a missing row, duplicate/mismatched package mapping, or differing checksums. It locates one cached objc2-foundation-0.3.2.crate whose SHA-256 matches both lockfiles, checks package identity and direct MIT SPDX metadata, validates archive member paths/types and reparse points, and verifies the embedded Cargo VCS identity.

The exporter records the candidate license/notice files actually present inside the published archive. It does not infer that the root workspace license-file default is present in the package archive.

Expected outputs:
- objc2-foundation-0.3.2-crate-archives.csv
- objc2-foundation-0.3.2-project-lock-crosswalk.csv
- objc2-foundation-0.3.2-crate-evidence-files.csv
- objc2-foundation-0.3.2-crate-evidence-sha256.csv
- objc2-foundation-0.3.2-crate-archive-summary.md
- crate-archives/ and package-evidence/

## 3. Archive-derived upstream source and license boundary

The archive-derived VCS identity is expected to resolve to repository madsmtm/objc2, tag frameworks-0.3.2, immutable commit 7b1abfd750a2cacaea71d6a56ecfb83cb7de560b, package path framework-crates/objc2-foundation.

At that commit, the package manifest:
- declares name = "objc2-foundation";
- inherits version and repository from the root workspace;
- directly declares license = "MIT";
- has a trailing manifest comment stating that all future contributions are licensed under "Zlib OR Apache-2.0 OR MIT".

The root workspace [workspace.package] defaults are version 0.3.2, repository https://github.com/madsmtm/objc2, license Zlib OR Apache-2.0 OR MIT, and license-file LICENSE.md. These are workspace defaults, not the package's current effective SPDX declaration: the package directly declares MIT and does not set license.workspace = true or license-file.workspace = true.

The version-pinned root LICENSE.md identifies objc2-foundation among crates currently licensed under the MIT license. It separately preserves the warning that these crates derive from Apple SDKs shipped with Xcode and that the upstream license text is unclear about redistribution of derived works. The package manifest's future-contributions comment and workspace default are retained as separate evidence; they do not replace the current package MIT declaration or resolve the Xcode-derived-work caveat.

The source exporter captures the package manifest, root workspace Cargo.toml and root LICENSE.md at the immutable archive-derived commit. Each file is validated against GitHub's Git blob SHA-1 and recorded with size and SHA-256.

## 4. Tests and workflow validation

The archive fixture builds one synthetic objc2-foundation 0.3.2 crate and two Cargo.lock files with the same checksum. It verifies the single archive, two-project crosswalk, direct MIT SPDX expression, native signal, VCS identity, zero synthetic package license/notice candidates and compact archive manifest. A negative fixture confirms that the exporter rejects differing checksums across the PoC lockfiles.

The source fixture verifies stable and mutation-sensitive Git blob hashes; direct package MIT metadata; workspace-inherited version/repository; the future-contributions trio comment; the root workspace trio SPDX default; non-inherited license-file; root LICENSE.md Foundation MIT family classification and Apple SDK/Xcode caveat; and rejection of changed metadata or unsafe VCS paths.

The dependency-inventory workflow syntax-checks all four scripts, runs positive/negative fixtures, captures the exact registry archive and pinned source files, and independently checks archive/source manifests, sizes, SHA-256 hashes and Git blob identities before artifact upload.

**Validation status: merged and independently verified.**

- PR [#58](https://github.com/armanpreet-singh/meowCord/pull/58) merged to main as 2a31920b9c33aeb4a506fbb6c698ddce347395e8 at 2026-12-08 14:48:43 UTC. The owner marked the PR ready for review at 14:48:30 UTC; MergeGuard then completed the merge.
- Exact-head dependency inventory [48083035254](https://github.com/armanpreet-singh/meowCord/actions/runs/48083035254) passed 100/100 steps; LiveKit Windows [48083035296](https://github.com/armanpreet-singh/meowCord/actions/runs/48083035296) passed 31/31.
- Post-merge dependency inventory [48085867366](https://github.com/armanpreet-singh/meowCord/actions/runs/48085867366) passed 100/100 steps.
- Artifact [16178402936](https://github.com/armanpreet-singh/meowCord/actions/runs/48085867366/artifacts/16178402936), digest sha256:7c39dbd15248264eb59226226a57d36e8ba2ae572220fbb462b3f70b9fd372cf, size 8,577,415 bytes, was downloaded and independently verified. Its ZIP contains 1,680 entries. All 8 archive and 4 source manifest entries passed byte-size/SHA-256 verification; all 3 pinned source files matched their Git blob SHA-1 IDs.
- The 345,384-byte published crate matches both Cargo.lock checksums exactly and has 239 tar members. The package contains zero license/notice candidates. The two-row crosswalk matches livekit-windows and slint-tokio. The artifact queue contains 839 records, all OPEN; both objc2-foundation 0.3.2 rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidates.

## 5. Evidence boundaries and disposition

P0.42 does not approve redistribution, decide how third-party downstream native payloads must be licensed, or close the Apple SDK/Xcode-derived-work question. Both P0.17 package-review records remain OPEN because the published archive contains zero package license/notice candidates. The source evidence corroborates the direct MIT metadata but does not itself provide a package-contained notice or resolve the Apple SDK/Xcode-derived-work caveat.

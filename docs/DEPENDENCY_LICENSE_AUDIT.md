# Dependency license inventory and source-evidence procedure

The repository contains two isolated binary proof-of-concepts, each with its own Cargo manifest and committed lockfile. This procedure records the resolved Cargo dependency graph and preserves candidate license/notice files from the exact package source trees used by the inventory. It does not select a project license or make compatibility decisions.

## Run locally

From the repository root in PowerShell:

```powershell
pwsh -NoProfile -File scripts/windows/Export-DependencyLicenseInventory.ps1
```

Windows PowerShell 5.1 is also supported:

```powershell
powershell.exe -NoProfile -File scripts/windows/Export-DependencyLicenseInventory.ps1
```

The script resolves all features using `cargo metadata --all-features --locked` for both PoCs. It copies and hashes the committed `Cargo.lock` files without modifying them. For a future PoC without a lockfile, it can create a temporary lockfile, snapshot it, and remove it from the working tree after inventory generation.

By default, the Markdown report, CSV files, source-evidence copies, lockfile snapshots and Cargo diagnostics are written to a timestamped folder under the operating system's temporary directory. Supply `-OutputDirectory` to choose another location.

## Continuous integration

The `Dependency license inventory` workflow remains the broad inventory integration. The dedicated `Dependency inventory nested license evidence regression` workflow also runs on pull requests and pushes to `main` that change the inventory collector, queue builder/tests, relevant lockfiles or the regression workflow. It executes the actual inventory exporter, SPDX validator, evidence-path/hash checks, queue construction and queue tests end to end on Windows.

The regression verifies that every Slint 1.19.1 custom-reference package contains the three framework license texts while allowing additional package notices, validates that inventory evidence counts reconcile with copied files, and verifies that the thirteen Slint rows remain `P1 / CUSTOM_REFERENCE_TEXT_MATCH / OPEN`. It uploads the reports, CSV files, evidence copies and lockfile snapshots as the `meowcord-nested-license-inventory-regression` Actions artifact.

The `workflow-yaml-syntax-check.yml` workflow runs Ruby YAML parsing and actionlint on both inventory workflow definitions. The dedicated regression and actionlint workflows are enabled on `main` pushes and are the verified post-merge checks. Recent runs of the older `dependency-license-inventory.yml` push workflow on main completed with no jobs and a failure conclusion; those empty runs are not treated as inventory validation.

CI verifies that each evidence CSV row points to a copied file inside the artifact directory and that the copied file's SHA-256 matches the recorded source hash. A second CI check validates the native build/link metadata inventory.

## What the inventory records

The package CSV records package name, version, source, declared Cargo `license` expression, optional `license_file` path, whether that declared file exists, the inventory classification, and candidate evidence-file references.

The source-evidence collector captures:
- Existing in-package paths explicitly declared through Cargo's `license_file` field.
- Common package-root license and notice filenames: `LICENSE`, `LICENCE`, `COPYING`, `COPYRIGHT`, `NOTICE`, and `UNLICENSE`, including suffixed variants such as `LICENSE-MIT`, `LICENSE-APACHE` and `NOTICE.txt`.
- All regular files recursively under a package's `LICENSES/` directory, retaining their package-relative paths. Reparse-point files are excluded; the collector does not turn paths outside the resolved package directory into evidence.

The collector stores copies under `license-files/<project>/<package-version-id>/`. The `dependency-license-evidence-files.csv` file records the package ID, evidence origin, source-relative path, artifact path, byte count and SHA-256. Repeated references to the same file for one package are recorded once. Paths outside the resolved package directory are not copied. The nested `LICENSES/` scan is important for packages that publish SPDX `LicenseRef` definition texts outside the package root.

These are candidate files only. A package can contain license material under other names or in subdirectories, and a package's metadata or source archive can omit relevant notices. A captured file is not proof of completeness, legal authority, or license compatibility. Review the exact package source, bundled native/WebRTC components, generated binaries, attribution and notice obligations separately.

When a valid Cargo expression uses a custom `LicenseRef`, captured nested license text is classified as `CUSTOM_REFERENCE_TEXT_MATCH` rather than `CUSTOM_REFERENCE_MISSING_EVIDENCE`. The review remains P1 / OPEN until a human confirms which terms apply to the package and the intended distribution. Capturing text is not a license selection or compatibility decision.

## Native build and link signals

The `native-build-footprint.csv` output lists resolved packages whose Cargo metadata indicates at least one of these signals:
- A non-empty Cargo `links` field, which declares a native library name for linking.
- A `custom-build` target, which indicates that Cargo runs a package build script.
- A target that declares a native library crate type: `cdylib`, `staticlib` or `dylib`.

For each package, the CSV records project, package ID, source, `links` value, build-script targets, native crate types, target summary, resolved features and the signal(s) that caused inclusion. Windows CI checks that the CSV exists, contains records, has unique package identities per project, and that every row has a valid signal.

This is a prioritization aid, not a complete native dependency or redistribution manifest. A build script can download or generate code, invoke an external compiler, or copy native assets without exposing Cargo `links`; a Cargo target does not prove that its output is linked into or shipped with the PoC. The CSV does not enumerate actual DLLs, static archives, object files or license files embedded in final executables. Inspect Windows build outputs and upstream native/WebRTC notices separately.

## Native binary imports from Windows release executables

After building the release executable for a PoC, run the import inventory from the repository root in PowerShell:

```powershell
cargo build --locked --manifest-path poc/slint-tokio-windows/Cargo.toml --target x86_64-pc-windows-msvc --release
pwsh -NoProfile -File scripts/windows/Export-NativeBinaryInventory.ps1 -Project slint-tokio

cargo build --locked --manifest-path poc/livekit-windows/Cargo.toml --target x86_64-pc-windows-msvc --release
pwsh -NoProfile -File scripts/windows/Export-NativeBinaryInventory.ps1 -Project livekit-windows
```

The script uses the Visual Studio x64 `dumpbin.exe` tool to inspect the exact release executable with `/DEPENDENTS`. It writes `native-binary-executables.csv` (including the executable SHA-256 and size), `native-binary-imports.csv` (one row per direct imported DLL), `native-binary-local-dlls.csv` (DLL files located beside the executable, including hashes), a Markdown report and the raw tool output. By default, output is written to a timestamped folder under the operating system's temporary directory; pass `-OutputDirectory` to choose a destination.

The Slint and LiveKit Windows workflows run this script after their release builds, verify the executable hash and imported-DLL row count, and upload separate short-lived Actions artifacts.

Each imported DLL is now classified by a bounded resolution search in this order: application directory, Windows `System32`, Windows directory, and the current process `PATH`. The report records the resolved path, file size, SHA-256, product name and file version where a physical file was found. Windows API-set contracts (`api-ms-win-*` and `ext-ms-win-*`) are identified separately because they are loader-managed contracts, not necessarily physical DLL files.

CI rejects a direct import classified as `UNRESOLVED` on its Windows runner. This is a useful build-environment check, not a guarantee that the application can load on every supported Windows version or on a clean user machine.

## Reviewed Windows direct-import baseline

The initial reviewed direct-import baseline is stored in `docs/windows-native-import-baseline.csv`, captured from the final Windows release executables for both proof-of-concepts. The observed baseline contains 18 Slint + Tokio imports and 12 LiveKit imports. Every captured import resolved either to Windows `System32` or to a Windows API-set contract; neither release directory contained a sibling DLL.

The Windows workflows compare each executable's direct import names and resolution classes against this CSV. They also reject imports resolved from the application directory, the general Windows directory or PATH, and reject sibling DLL files in the release directory. A new import or resolution class therefore requires a reviewed baseline change in the same pull request.

This baseline is evidence from the configured Windows CI runner, not a promise that no runtime-loaded DLL, delay-loaded dependency, transitive dependency, static library or OS-version-specific dependency exists. Review changes to this file as changes to the native dependency surface.

This is direct PE import evidence for the built executable, not a complete runtime dependency graph. It does not resolve transitive DLL dependencies, attribute imported DLLs to Cargo packages, identify static libraries or object files, detect every runtime-loaded library, or determine Windows system-DLL redistribution obligations. Review the executable, local DLL files, native/WebRTC notices and applicable licenses separately.

## SPDX license-expression syntax validation

The dependency inventory workflow validates each Cargo `license` expression against a pinned SPDX identifier index at `scripts/windows/data/spdx-license-list-3.29.0.json`. The index is derived from the official SPDX `license-list-data` repository, tag `v3.29.0`, commit `31ba1a50e5397e00a304dbadc76531740e89ee48`. It includes license IDs and exception IDs with deprecation flags; the index records the source blob hashes so the snapshot can be traced to its published source.

Run the validator after creating the dependency inventory:

```powershell
pwsh -NoProfile -File scripts/windows/Export-DependencyLicenseInventory.ps1 -OutputDirectory "$env:TEMP/meowCord-license-inventory"
pwsh -NoProfile -File scripts/windows/Validate-DependencyLicenseExpressions.ps1 -InventoryCsvPath "$env:TEMP/meowCord-license-inventory/dependency-license-inventory.csv" -OutputDirectory "$env:TEMP/meowCord-license-inventory"
```

The validator writes `spdx-license-expression-validation.csv` and `spdx-license-expression-validation.md`. It checks the SPDX expression operators and grouping, validates standard license and exception identifiers, preserves valid `LicenseRef` / `AdditionRef` syntax as custom references, and records deprecated identifiers. Parser smoke tests cover valid alternatives, grouping, `WITH` exceptions, custom references, malformed expressions, unknown identifiers and slash-separated legacy metadata.

Statuses are deliberately distinct:
- `VALID`: syntax and standard identifiers match the pinned SPDX list.
- `VALID_WITH_CUSTOM_REFERENCE`: syntax is valid, but custom reference text still needs package-level review.
- `DEPRECATED_IDENTIFIER`: listed identifier is deprecated and needs review.
- `UNKNOWN_IDENTIFIER` or `INVALID_SYNTAX`: strict CI failures.
- `NON_STANDARD_SEPARATOR`: a slash-separated Cargo metadata value is preserved unchanged for human review; it is not silently converted to an SPDX expression.
- `NO_LICENSE_DECLARATION`: Cargo metadata contains no expression.

The validator checks spelling and syntax only. It does not match an identifier to the actual package license text, resolve a custom reference, establish evidence completeness, evaluate license compatibility or select a project distribution license. Deprecated identifiers, custom references, slash-separated strings and missing declarations remain human-review items. Passing CI is not legal approval.

## Package-level license source review queue

After the SPDX validator and native build-footprint inventory run, generate a joined review queue:

```powershell
$outputDirectory = Join-Path $env:TEMP "meowCord-license-inventory"
pwsh -NoProfile -File scripts/windows/New-PackageLicenseReviewQueue.ps1 -InventoryCsvPath (Join-Path $outputDirectory "dependency-license-inventory.csv") -SpdxValidationCsvPath (Join-Path $outputDirectory "spdx-license-expression-validation.csv") -EvidenceCsvPath (Join-Path $outputDirectory "dependency-license-evidence-files.csv") -NativeBuildFootprintCsvPath (Join-Path $outputDirectory "native-build-footprint.csv") -OutputDirectory $outputDirectory
pwsh -NoProfile -File scripts/windows/Test-PackageLicenseReviewQueue.ps1
```

The generator joins inventory and SPDX rows by the composite `Project + PackageId` identity. It checks row counts, duplicate identities, metadata-expression consistency, evidence counts, evidence SHA-256 formatting and package references. It joins captured license/notice paths and hashes and adds any matching Cargo native build/link signals.

The output consists of:
- `package-license-review-queue.csv`: one row for every package, sorted by review priority, with package metadata, SPDX status, custom references, candidate evidence paths and SHA-256 values, native build signals, recommended manual action and an initial `OPEN` state.
- `package-license-review-queue.md`: summary counts by priority, category and project.

Priority is triage, not legal risk scoring. P0 covers missing declarations and SPDX metadata errors. P1 covers custom references and slash-separated legacy metadata. P2 covers standard SPDX identifiers for which the collector captured no candidate source file or a declared license_file is missing. P3 covers standard identifiers with candidate files that still need direct text matching. Native build/link packages receive an additional review action regardless of their SPDX priority.

All queue records remain open. Captured candidate files may be incomplete, may not be authoritative and may not include nested notices or bundled native components. The queue does not rewrite Cargo metadata, infer what a slash means, resolve custom Slint terms, evaluate license compatibility or select the Slint licensing route. Human review is mandatory before distribution.

## Slint 1.19.1 custom license-reference review (P0.15)

### Scope and upstream provenance

The P0.14 queue identifies 13 `slint-tokio` packages at version `1.19.1` with the same Cargo license expression:

`GPL-3.0-only OR LicenseRef-Slint-Royalty-free-2.0 OR LicenseRef-Slint-Software-3.0`.

All 13 rows were classified `P1 / CUSTOM_REFERENCE_MISSING_EVIDENCE`, remained `OPEN`, and had `CandidateEvidenceCount=0` in the package artifact. This means the package-source evidence collector did not capture candidate files for those rows. It does not mean the upstream project has no license texts.

The versioned upstream source was inspected at the official Slint tag [`v1.19.1`](https://github.com/slint-ui/slint/tree/v1.19.1), which resolves to commit `5d235f5fbf237c74d18c1c6af4dd1821fe46acd0`. The tag's root [`Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/Cargo.toml) sets the shared `workspace.package.license` field to the expression above. The package manifests for all 13 crates carry the same SPDX header and inherit the workspace license through `license.workspace = true`.

| Cargo package | Upstream manifest at `v1.19.1` |
|---|---|
| `i-slint-backend-linuxkms` | [`internal/backends/linuxkms/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/backends/linuxkms/Cargo.toml) |
| `i-slint-backend-selector` | [`internal/backends/selector/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/backends/selector/Cargo.toml) |
| `i-slint-backend-testing` | [`internal/backends/testing/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/backends/testing/Cargo.toml) |
| `i-slint-backend-winit` | [`internal/backends/winit/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/backends/winit/Cargo.toml) |
| `i-slint-common` | [`internal/common/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/common/Cargo.toml) |
| `i-slint-compiler` | [`internal/compiler/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/compiler/Cargo.toml) |
| `i-slint-core` | [`internal/core/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/core/Cargo.toml) |
| `i-slint-core-macros` | [`internal/core-macros/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/core-macros/Cargo.toml) |
| `i-slint-renderer-skia` | [`internal/renderers/skia/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/renderers/skia/Cargo.toml) |
| `i-slint-renderer-software` | [`internal/renderers/software/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/internal/renderers/software/Cargo.toml) |
| `slint` | [`api/rs/slint/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/api/rs/slint/Cargo.toml) |
| `slint-build` | [`api/rs/build/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/api/rs/build/Cargo.toml) |
| `slint-macros` | [`api/rs/macros/Cargo.toml`](https://github.com/slint-ui/slint/blob/v1.19.1/api/rs/macros/Cargo.toml) |

The authoritative license material is present in the same upstream tag:

- [`LICENSE.md`](https://github.com/slint-ui/slint/blob/v1.19.1/LICENSE.md) explains that the Slint framework is offered under GPLv3, the royalty-free desktop/mobile/web license, or the commercial software license.
- [`LICENSES/LicenseRef-Slint-Royalty-free-2.0.md`](https://github.com/slint-ui/slint/blob/v1.19.1/LICENSES/LicenseRef-Slint-Royalty-free-2.0.md) is version 2.0.
- [`LICENSES/LicenseRef-Slint-Software-3.0.md`](https://github.com/slint-ui/slint/blob/v1.19.1/LICENSES/LicenseRef-Slint-Software-3.0.md) contains Slint Software License version 3.0.5.

### Terms identified in the versioned texts

| SPDX option | What the `v1.19.1` source says | Review consequence |
|---|---|---|
| `GPL-3.0-only` | GPLv3 is offered for open-source software under GPL-compatible terms, including desktop, mobile, web and embedded targets. | The project would need an intentional GPL-compatible distribution decision. The repository currently has no project-wide root license. |
| `LicenseRef-Slint-Royalty-free-2.0` | Grants royalty-free use of Slint as part of a desktop, mobile or web application. It requires either the `AboutSlint` widget in an accessible top-level About dialog (or the splash screen if there is no such dialog), or the Slint attribution badge on a public webpage. It excludes embedded systems, standalone distribution of Slint, and applications that expose Slint APIs. Existing license notices must be preserved. | The initial Windows general-purpose desktop target appears to fit the license's defined desktop category, but the attribution requirement and all limitations must be met. This is an option to evaluate, not an automatic selection. |
| `LicenseRef-Slint-Software-3.0` | The versioned text requires an appropriate paid license plan and enough seats to cover each individual involved in designing, developing or testing the application. Embedded-system distribution also requires the appropriate per-device royalties, subject to the text's stated non-commercial, personal and open-source royalty exception. The grant is limited to Slint versions made available under the paid plan. | Do not treat this as a free alternative. Any selection requires confirmation of the applicable paid plan, covered version and seat scope. |

### meowCord applicability and unresolved decision

meowCord's stated initial target is a native Windows application running on a general-purpose PC; Android and iOS are future targets. The `v1.19.1` royalty-free license explicitly defines desktop and mobile applications, while excluding embedded systems. This provides a plausible licensing path for those stated targets if the project and distribution satisfy the license conditions. It does not establish that meowCord has selected that path or fulfilled attribution obligations.

The repository still does not declare whether meowCord will be distributed under GPL-compatible open-source terms or as a proprietary application, and it does not contain a project-wide root `LICENSE`. No Slint license option is selected by this review. The project owner must record the intended distribution model and approve the corresponding license route before binary distribution. The P0.14 queue remains a review tracker; its 13 rows must not be marked legally approved merely because their upstream texts were located.

**P0.15 result:** the two custom references and all 13 affected package manifests are now mapped to authoritative, version-matched upstream source material. License-route selection, complete dependency compatibility analysis, third-party notices, and native-component redistribution review remain open.
## Inventory classifications

Statuses are evidence labels, not approval:

- `SPDX_DECLARED_UNVALIDATED`: Cargo declares a license expression. The script does not validate SPDX syntax or compatibility.
- `LICENSE_FILE_PRESENT_REVIEW_REQUIRED`: no expression is declared, but the declared file exists and must be inspected manually.
- `LICENSE_FILE_MISSING`: Cargo declares a license-file path that could not be found.
- `LICENSE_UNDECLARED`: neither a license expression nor a license file is declared.

The report is not a legal opinion and does not determine whether dependencies are compatible with a selected distribution license. No automated status means "approved".

## Decisions still required

The project owner must select the intended Slint licensing route before distributing binaries. The initial choices and links are recorded in `docs/architecture/TECHNOLOGY_EVALUATION.md`. Do not assume that a successful inventory workflow resolves that decision.

The committed lockfiles are the dependency-resolution source of truth for CI and local PoC builds. All Windows validation workflows and documented local build commands use `--locked` so Cargo fails instead of silently changing the resolved graph. Review lockfile updates as explicit dependency changes.

## Legacy slash-separated license metadata review (P0.16)

### Inventory scope and method

The merged-main inventory artifact from run [47631035552](https://github.com/armanpreet-singh/meowCord/actions/runs/47631035552), artifact [15979359567](https://github.com/armanpreet-singh/meowCord/actions/runs/47631035552/artifacts/15979359567), contains 32 `NON_STANDARD_SEPARATOR` review rows: 14 from `livekit-windows` and 18 from `slint-tokio`. Twenty-eight rows have candidate license files in the package artifact; four have `CandidateEvidenceCount=0`. The table below preserves the exact package identity, version and Cargo value from the queue.

Cargo's manifest `license` field expects an SPDX license expression. SPDX conjunction and disjunction are represented by the `AND` and `OR` operators, not `/`. See the [Cargo manifest reference](https://doc.rust-lang.org/cargo/reference/manifest.html#the-license-and-license-file-fields). A package containing two license texts does not, by itself, establish whether a recipient may choose either license or must comply with both. The review therefore looks for a package-level or authoritative upstream statement about the grant and its scope.

All findings below are evidence classifications only. They do not establish compatibility with a future meowCord distribution license, do not alter any lockfile or upstream package metadata, and do not close the corresponding P0.14 queue records.

### Package-by-package source findings

| Project | Package | Version | Raw Cargo value | Versioned source evidence and disposition |
|---|---|---:|---|---|
| `livekit-windows` | `cesu8` | 1.1.0 | `Apache-2.0/MIT` | Captured `COPYRIGHT-RUST.txt` carries the Rust Project Apache 2.0 or MIT at-your-option notice for the marked Rust-derived material. The [1.1.0 package source](https://docs.rs/crate/cesu8/1.1.0) also describes adapted Rust `libcore` material. The notice contains third-party material, so component scope still requires review. Explicit choice wording located for the marked source; queue row remains OPEN. |
| `livekit-windows` | `fnv` | 1.0.7 | `Apache-2.0 / MIT` | Both license texts were captured. The [1.0.7 manifest source](https://docs.rs/crate/fnv/1.0.7/source/Cargo.toml.orig) preserves the slash form, but the reviewed release evidence did not establish an explicit either-at-option grant. Keep OPEN; do not infer `OR` from the two files. |
| `livekit-windows` | `from_variants` | 1.0.2 | `MIT/Apache-2.0` | The [v1.0.2 manifest](https://github.com/TedDriggs/from_variants/blob/v1.0.2/Cargo.toml) declares the legacy value. The [tagged source tree](https://github.com/TedDriggs/from_variants/tree/v1.0.2) has no package-captured license file. Keep OPEN pending authoritative license text or confirmation from the rights holder. |
| `livekit-windows` | `from_variants_impl` | 1.0.2 | `MIT/Apache-2.0` | The helper crate's [v1.0.2 manifest](https://github.com/TedDriggs/from_variants/blob/v1.0.2/from_variants_impl/Cargo.toml) declares the same value. The tagged source tree has no package-captured license file. Its internal-helper role does not resolve the missing grant. Keep OPEN. |
| `livekit-windows` | `fs2` | 0.4.3 | `MIT/Apache-2.0` | Both license texts were captured. The [0.4.3 README](https://docs.rs/crate/fs2/0.4.3/source/README.md) says the project is distributed under the terms of **both** MIT and Apache 2.0. This does not establish an either-at-option grant and may imply cumulative terms. Keep OPEN; do not convert to `OR`. |
| `livekit-windows` | `ident_case` | 1.0.1 | `MIT/Apache-2.0` | The [upstream manifest](https://github.com/TedDriggs/ident_case/blob/master/Cargo.toml) carries the slash value, while the captured source evidence and [repository LICENSE](https://github.com/TedDriggs/ident_case/blob/master/LICENSE) provide MIT text only. The README does not clarify the second license. This is an evidence mismatch. Keep OPEN. |
| `livekit-windows` | `jni` | 0.21.1 | `MIT/Apache-2.0` | The release-pinned [v0.21.1 README](https://github.com/jni-rs/jni-rs/blob/v0.21.1/README.md) explicitly offers Apache 2.0 or MIT at the user's option; the [v0.21.1 manifest](https://github.com/jni-rs/jni-rs/blob/v0.21.1/Cargo.toml) matches the queue version. Explicit choice wording located. Keep OPEN. |
| `livekit-windows` | `same-file` | 1.0.6 | `Unlicense/MIT` | Captured `COPYING` states that the project is dual-licensed under Unlicense and MIT and permits use under either. The [1.0.6 package page](https://docs.rs/crate/same-file/1.0.6) identifies the release. Explicit choice wording located. Keep OPEN. |
| `livekit-windows` | `serde_urlencoded` | 0.7.1 | `MIT/Apache-2.0` | The [0.7.1 package page](https://docs.rs/crate/serde_urlencoded/0.7.1) states that the crate is licensed under either Apache 2.0 or MIT, at the user's option. Explicit choice wording located. Keep OPEN. |
| `livekit-windows` | `version_check` | 0.9.5 | `MIT/Apache-2.0` | The [0.9.5 package page](https://docs.rs/crate/version_check/0.9.5) states either Apache 2.0 or MIT, at the user's option. Explicit choice wording located. Keep OPEN. |
| `livekit-windows` | `walkdir` | 2.5.1 | `Unlicense/MIT` | Captured `COPYING` states the project is dual-licensed under Unlicense and MIT and permits use under either. The [2.5.1 package page](https://docs.rs/crate/walkdir/2.5.1) identifies the release. Explicit choice wording located. Keep OPEN. |
| `livekit-windows` | `winapi` | 0.3.9 | `MIT/Apache-2.0` | Both texts were captured. The [0.3.9 source manifest](https://docs.rs/crate/winapi/0.3.9/source/Cargo.toml.orig) includes both license files; source headers such as [the `um` module header](https://docs.rs/crate/winapi/0.3.9/source/src/um/mod.rs) explicitly offer Apache 2.0 or MIT at the user's option for the marked files. Scope beyond those marked files remains a review point. Keep OPEN. |
| `livekit-windows` | `winapi-i686-pc-windows-gnu` | 0.4.0 | `MIT/Apache-2.0` | The package artifact captured no candidate license file. The [upstream i686 manifest](https://github.com/retep998/winapi-rs/blob/0.3/i686/Cargo.toml) declares the legacy value and includes root `LICENSE-MIT` and `LICENSE-APACHE` paths. This is an upstream evidence lead, not package-artifact evidence or a completed package-scope match. Keep OPEN. |
| `livekit-windows` | `winapi-x86_64-pc-windows-gnu` | 0.4.0 | `MIT/Apache-2.0` | The package artifact captured no candidate license file. The [upstream x86_64 manifest](https://github.com/retep998/winapi-rs/blob/0.3/x86_64/Cargo.toml) declares the legacy value and includes root `LICENSE-MIT` and `LICENSE-APACHE` paths. This is an upstream evidence lead, not package-artifact evidence or a completed package-scope match. Keep OPEN. |
| `slint-tokio` | `bitflags` | 1.3.2 | `MIT/Apache-2.0` | Both license texts were captured. The exact [1.3.2 manifest](https://github.com/bitflags/bitflags/blob/1.3.2/Cargo.toml) preserves the slash form; the reviewed README does not state an explicit either-at-option grant. Keep OPEN. |
| `slint-tokio` | `cexpr` | 0.6.0 | `Apache-2.0/MIT` | Both license texts were captured. The [0.6.0 package source](https://docs.rs/crate/cexpr/0.6.0) is the versioned package reference; the candidate evidence reviewed did not establish a clear either-at-option clause. Keep OPEN. |
| `slint-tokio` | `cgl` | 0.3.2 | `MIT / Apache-2.0` | Captured `COPYING` explicitly offers Apache 2.0 or MIT at the user's option; both standard license texts are also present. Explicit choice wording located. Keep OPEN. |
| `slint-tokio` | `downcast-rs` | 1.2.1 | `MIT/Apache-2.0` | Both texts were captured. The [1.2.1 package page](https://docs.rs/crate/downcast-rs/1.2.1) describes the crate as dual-licensed under MIT and Apache 2.0, but the reviewed wording does not clearly state the choice mechanism. Keep OPEN. |
| `slint-tokio` | `filetime` | 0.2.30 | `MIT/Apache-2.0` | The upstream [README](https://github.com/alexcrichton/filetime/blob/main/README.md) says the project is licensed under either Apache 2.0 or MIT, at the user's option; its [manifest](https://github.com/alexcrichton/filetime/blob/main/Cargo.toml) identifies version 0.2.30 and the queue expression. Explicit choice wording located. Keep OPEN. |
| `slint-tokio` | `foreign-types` | 0.5.0 | `MIT/Apache-2.0` | The [0.5.0 package manifest](https://github.com/sfackler/foreign-types/blob/master/foreign-types/Cargo.toml) matches the queue row. The upstream [workspace README](https://github.com/sfackler/foreign-types/blob/master/README.md) offers Apache 2.0 or MIT at the user's option. Explicit workspace-level choice wording located. Keep OPEN. |
| `slint-tokio` | `foreign-types-macros` | 0.2.4 | `MIT/Apache-2.0` | The [0.2.4 manifest](https://github.com/sfackler/foreign-types/blob/master/foreign-types-macros/Cargo.toml) identifies this crate as a member of the workspace whose [README](https://github.com/sfackler/foreign-types/blob/master/README.md) expressly offers either Apache 2.0 or MIT at the user's option. Explicit workspace-level choice wording located. Keep OPEN. |
| `slint-tokio` | `foreign-types-shared` | 0.3.1 | `MIT/Apache-2.0` | The [0.3.1 manifest](https://github.com/sfackler/foreign-types/blob/master/foreign-types-shared/Cargo.toml) identifies this crate as a member of the workspace whose [README](https://github.com/sfackler/foreign-types/blob/master/README.md) expressly offers either Apache 2.0 or MIT at the user's option. Explicit workspace-level choice wording located. Keep OPEN. |
| `slint-tokio` | `minimal-lexical` | 0.2.1 | `MIT/Apache-2.0` | Both texts were captured. The package's `LICENSE.md` describes the project as dual-licensed under Apache 2.0 as well as MIT, but the reviewed wording does not clearly say the licenses are an option. The [0.2.1 package page](https://docs.rs/crate/minimal-lexical/0.2.1) identifies the release. Keep OPEN. |
| `slint-tokio` | `plain` | 0.2.3 | `MIT/Apache-2.0` | Both texts were captured. The [0.2.3 package page](https://docs.rs/crate/plain/0.2.3) identifies the exact release, but the reviewed evidence did not establish an explicit either-at-option grant. Keep OPEN. |
| `slint-tokio` | `quick-error` | 2.0.1 | `MIT/Apache-2.0` | P0.106 pins the published archive and 10 original files to `tailhook/quick-error@25ab982bb0c43130ae48485151f4a232eeab7d0c`; both package-local license texts match. The pinned `README.rst` explicitly says the work is licensed under either Apache-2.0 or MIT at the recipient's option. Preserve raw metadata and keep OPEN pending human review. See `docs/P0-106_QUICK_ERROR_2_0_1_LICENSE_SOURCE_EVIDENCE.md`. |
| `slint-tokio` | `rustc-hash` | 1.1.0 | `Apache-2.0/MIT` | P0.107 verified the 9,331-byte published archive against Cargo.lock and captured both package-local license texts. The archive embeds VCS commit `6fc9a706a9312ee801c7e77ca06c0782fa9eadef`; an Android Gitiles snapshot's own `.cargo_vcs_info.json` repeats that commit and all seven original package files match the snapshot by size, SHA-256 and Git blob SHA-1. The README has no explicit either-at-option wording. Preserve the raw expression and keep OPEN for human review. See `docs/P0-107_RUSTC_HASH_1_1_0_LICENSE_SOURCE_EVIDENCE.md`. |
| `slint-tokio` | `same-file` | 1.0.6 | `Unlicense/MIT` | Captured `COPYING` explicitly permits use under either the Unlicense or MIT; the [1.0.6 package page](https://docs.rs/crate/same-file/1.0.6) identifies the release. Explicit choice wording located. Keep OPEN. |
| `slint-tokio` | `scoped-tls` | 1.0.1 | `MIT/Apache-2.0` | The [1.0.1 README source](https://docs.rs/crate/scoped-tls/1.0.1/source/README.md) says the crate is licensed under either Apache 2.0 or MIT, at the user's option. Explicit choice wording located. Keep OPEN. |
| `slint-tokio` | `scoped-tls-hkt` | 0.1.5 | `MIT/Apache-2.0` | P0.109 verified the 11,763-byte published archive against Cargo.lock checksum `e9603871ffe5df3ac39cb624790c296dbd47a400d202f56bf3e414045099524d`; both package-local license candidates were captured and all eight original published files crosswalked to the embedded immutable Cargo VCS commit `75d420981893bce1e0a5c305898aa7f8c4255cda` by size, SHA-256 and Git blob SHA-1. The published and pinned README state either Apache-2.0 or MIT at the recipient's option. Preserve raw `MIT/Apache-2.0`; keep the P1 human review OPEN. See `docs/P0-109_SCOPED_TLS_HKT_0_1_5_LICENSE_SOURCE_EVIDENCE.md`. |
| `slint-tokio` | `unicode-vo` | 0.1.0 | `MIT/Apache-2.0` | The [0.1.0 package page](https://docs.rs/crate/unicode-vo/0.1.0) states that the crate is licensed under either Apache 2.0 or MIT, at the user's option. Explicit choice wording located. Keep OPEN. |
| `slint-tokio` | `version_check` | 0.9.5 | `MIT/Apache-2.0` | The [0.9.5 package page](https://docs.rs/crate/version_check/0.9.5) states either Apache 2.0 or MIT, at the user's option. Explicit choice wording located. Keep OPEN. |
| `slint-tokio` | `walkdir` | 2.5.1 | `Unlicense/MIT` | Captured `COPYING` explicitly permits use under either the Unlicense or MIT; the [2.5.1 package page](https://docs.rs/crate/walkdir/2.5.1) identifies the release. Explicit choice wording located. Keep OPEN. |

### P0.16 outcome and decision boundary

The 32 queue rows fall into four evidence groups:

- **17 rows:** explicit either-at-option language was found in package or authoritative upstream material for the stated package or workspace scope.
- **2 rows:** dual-license wording was found, but it did not clearly state whether the recipient may choose one license (`downcast-rs`, `minimal-lexical`).
- **9 rows:** license texts and/or metadata were found, but the reviewed evidence did not establish an either-at-option grant. This includes `fs2`, whose README refers to the terms of both licenses, and `ident_case`, whose captured/repository license file is MIT only despite the slash metadata.
- **4 rows:** no candidate license file was captured with the package. The two Windows GNU winapi helper manifests point to shared repository license paths, but package-level evidence matching remains incomplete; the two `from_variants` v1.0.2 source trees contain no captured license file.

These counts refer to queue rows, not unique crate names. A crate resolved by both PoCs appears once in each project inventory and is counted twice.

**No Cargo license expression was rewritten. All 32 rows remain OPEN.** The 17 explicit option statements are source-provenance findings only, not approval of meowCord's dependency compatibility or an instruction to normalize metadata. The unresolved cases remain open for further package-scope/legal review. Candidate files and recorded hashes remain in the P0.14 artifact; this review did not alter that artifact or either `Cargo.lock`.

**P0.16 result:** complete as a version-specific source-evidence and ambiguity review. No legacy slash value was converted to SPDX `AND` or `OR`. P0.17 was subsequently completed as a source-provenance survey; all 92 queue rows remain OPEN pending exact package/archive evidence capture. The next task is P0.18: audit native build/link dependencies and bundled native payloads.


## Standard-SPDX packages with no captured evidence (P0.17)

P0.17 reviewed all 92 `STANDARD_ID_MISSING_EVIDENCE` records from the merged-main inventory run [47635013786](https://github.com/armanpreet-singh/meowCord/actions/runs/47635013786), artifact [15981074521](https://github.com/armanpreet-singh/meowCord/actions/runs/47635013786/artifacts/15981074521). The rows comprise 34 LiveKit and 58 Slint/Tokio records, covering 79 package/version identities. Versioned upstream source leads, package families, evidence gaps, native-build flags and the full 92-row selection are recorded in [P0.17 Standard-SPDX Package Source Review](P0-17_STANDARD_SPDX_SOURCE_REVIEW.md).

The source review found versioned or version-matched upstream license provenance for several groups, including the LiveKit v0.12.2 workspace, JNI v0.22.4 / jni-sys v0.4.1, Slint v1.19.1 helper crates, pbjson v0.9.0, r-efi v5.3.0 / v6.0.0 and other packages described in the P0.17 report. It also documented limitations that prevent closing a package row: Apple SDK-derived Objective-C bindings, current-branch rather than release-pinned source, repository files excluded from a crate archive, missing libseat license text, unresolved crate provenance, and separately built/downloaded Skia native payloads.

**All 92 P0.17 queue records remain OPEN.** The report is source-provenance research, not the package evidence artifact. Do not mark a row complete until its exact package/archive or correctly scoped upstream source file is captured with path, size and SHA-256, then the queue is regenerated and reviewed. No Cargo expression, lockfile or queue-state change was made.

P0.35 has been merged as PR [#51](https://github.com/armanpreet-singh/meowCord/pull/51), merge commit `0d34022385d182dee8fffc4647f47fd9e691068d`. Exact-head dependency inventory [47827082351](https://github.com/armanpreet-singh/meowCord/actions/runs/47827082351), LiveKit Windows [47827082511](https://github.com/armanpreet-singh/meowCord/actions/runs/47827082511), and post-merge dependency inventory [47830276815](https://github.com/armanpreet-singh/meowCord/actions/runs/47830276815) passed. The post-merge inventory completed all 58 steps. The full expression `MIT OR Apache-2.0 OR LGPL-2.1-or-later` and all three OPEN queue rows are preserved. See `docs/P0-35_REFI_CRATE_LICENSE_EVIDENCE.md`.

P0.36 merged as PR [#52](https://github.com/armanpreet-singh/meowCord/pull/52), commit `2928280bc87a53741ef133db0031fd4643470b18`. Exact-head dependency inventory [47837964990] (64 steps), LiveKit Windows [47837964971] (31 steps), and post-merge inventory [47840727749] (64 steps) passed. Post-merge artifact [16067818773](https://github.com/armanpreet-singh/meowCord/actions/runs/47840727749/artifacts/16067818773) was independently inspected: two archive checksums and three lockfile rows matched; six pinned source records matched Git blob IDs; all 19 archive/source manifest entries matched byte sizes and SHA-256. The 0.6.2 LICENSE.md preserves the Apple SDK/Xcode caveat; no license distribution decision is inferred. All three block2 rows remain OPEN. See `docs/P0-36_BLOCK2_CRATE_LICENSE_EVIDENCE.md`.

P0.37 is complete. PR [#53](https://github.com/armanpreet-singh/meowCord/pull/53) merged as `33e5c14f45d1f680abd9416fe0e75424c9f6d0ed`. Exact-head dependency inventory [47846868796](https://github.com/armanpreet-singh/meowCord/actions/runs/47846868796) (70 steps), LiveKit Windows [47846868958](https://github.com/armanpreet-singh/meowCord/actions/runs/47846868958) (31 steps), MergeGuard [47846869002](https://github.com/armanpreet-singh/meowCord/actions/runs/47846869002), and post-merge inventory [47849910224](https://github.com/armanpreet-singh/meowCord/actions/runs/47849910224) (70 steps) passed. Post-merge artifact [16073891814](https://github.com/armanpreet-singh/meowCord/actions/runs/47849910224/artifacts/16073891814), digest `sha256:4dd57b1c8a375be96e77a110f5ea14a0db416e263ce8eab867d9b23c09ade3c0`, was independently inspected; all 18 archive/source compact manifests matched member sizes and SHA-256 values. The two dispatch2 rows remain OPEN. See `docs/P0-37_DISPATCH2_CRATE_LICENSE_EVIDENCE.md`.

P0.38 is complete for exact `objc2 0.6.5` archive and pinned source evidence in both PoCs. PR [#54](https://github.com/armanpreet-singh/meowCord/pull/54) merged as `39a1fd9527e1040e4f57fbe31d92f604835495b2`. Post-merge inventory [47856832485](https://github.com/armanpreet-singh/meowCord/actions/runs/47856832485) passed 76 steps. Artifact [16075793453](https://github.com/armanpreet-singh/meowCord/actions/runs/47856832485/artifacts/16075793453), digest `sha256:f95bda875f0748543f069bf887f2aecb0ec1bb9d45516c64d7d5f86200f83756`, was independently inspected: all 8 archive and 4 source manifest entries matched sizes/SHA-256, the archive checksum reconciled both lock rows, and the three source Git blob identities matched. The explicit package MIT declaration remains distinct from the workspace triple-license default. The pinned `LICENSE.md` preserves the Apple SDK/Xcode caveat. Both P0.17 records remain OPEN.

P0.39 is complete for the single `slint-tokio` `objc2 0.5.3` P0.17 row. PR [#55](https://github.com/armanpreet-singh/meowCord/pull/55) merged as `49f276099feacddd0854d41c7c66933797943821`; exact-head dependency inventory [48055884500] (82 steps), LiveKit Windows [48055884717] (31 steps), and post-merge inventory [48059880805] (82 steps) passed. Artifact [16167109524](https://github.com/armanpreet-singh/meowCord/actions/runs/48059880805/artifacts/16167109524), digest `sha256:8cb74ebd4bf022bc56697237288985ec861fb8ae20c677b0f9d19b5316b09186`, was independently inspected: all 8 archive and 4 source manifest entries matched sizes/SHA-256, the crate matched the Cargo.lock checksum, and all 3 source Git blob identities matched. The P0.17 row remains OPEN because the published archive contains no candidate license/notice file.

P0.40 is complete for the single slint-tokio objc2-app-kit 0.2.2 package-review row (Cargo SPDX MIT, checksum e4e89ad9e3d7d297152b17d39ed92cd50ca8063a89a9fa569046d41568891eff). PR [#56](https://github.com/armanpreet-singh/meowCord/pull/56) merged as 5b5595ba5afcf11079c440476caf5e1de1c64a26; exact-head inventory [48062622098] (88 steps), LiveKit Windows [48062621958] (30 steps), and post-merge inventory [48065537198] (88 steps) passed. Artifact [16168997826](https://github.com/armanpreet-singh/meowCord/actions/runs/48065537198/artifacts/16168997826), digest sha256:d1ed742cf30455ba04c489e5e4cc963d07f370a51c0327fc6d2994bcbe5d09b1, was independently verified. The 337,435-byte archive matches Cargo.lock; all 8 archive and 4 source compact-manifest entries and all 3 Git blob identities matched. The archive contains zero license/notice candidates, so the row remains OPEN despite the package's MIT declaration and pinned root LICENSE.txt. See docs/P0-40_OBJC2_APP_KIT_0_2_2_CRATE_LICENSE_EVIDENCE.md.

P0.41 completed and merged for the single slint-tokio objc2-app-kit 0.3.2 package-review row. PR [#57](https://github.com/armanpreet-singh/meowCord/pull/57) merged as f9873ea45dd1d5b98c5c72e71548f5801d696d45. Exact-head dependency inventory [48072884763](https://github.com/armanpreet-singh/meowCord/actions/runs/48072884763) passed 94/94 steps, LiveKit Windows [48072884838](https://github.com/armanpreet-singh/meowCord/actions/runs/48072884838) passed 31/31, and post-merge dependency inventory [48075695154](https://github.com/armanpreet-singh/meowCord/actions/runs/48075695154) passed 94/94. Post-merge artifact [16174162541](https://github.com/armanpreet-singh/meowCord/actions/runs/48075695154/artifacts/16174162541), digest sha256:53d0b3168d9878402419d42b0ce93944da543cab10ffafbeffed8a74806570d1, was independently verified. The 531,744-byte archive matches the Slint Cargo.lock checksum and has 309 members, zero license/notice candidates. All 8 archive and 4 source manifest entries and all 3 source Git blob identities matched. Its P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidates. The package inherits version, repository and license from the pinned workspace but not license-file. Root LICENSE.md retains the trio-license options and Apple SDK/Xcode caveat.

P0.42 completed and merged for objc2-foundation 0.3.2 in both livekit-windows and slint-tokio. PR [#58](https://github.com/armanpreet-singh/meowCord/pull/58) merged as 2a31920b9c33aeb4a506fbb6c698ddce347395e8. Exact-head dependency inventory [48083035254](https://github.com/armanpreet-singh/meowCord/actions/runs/48083035254) passed 100/100, LiveKit Windows [48083035296](https://github.com/armanpreet-singh/meowCord/actions/runs/48083035296) passed 31/31, and post-merge inventory [48085867366](https://github.com/armanpreet-singh/meowCord/actions/runs/48085867366) passed 100/100. Artifact [16178402936](https://github.com/armanpreet-singh/meowCord/actions/runs/48085867366/artifacts/16178402936), digest sha256:7c39dbd15248264eb59226226a57d36e8ba2ae572220fbb462b3f70b9fd372cf, was independently verified. Its 8 archive and 4 source manifests matched all sizes/SHA-256 hashes, and all 3 pinned Git blob SHA-1 values matched. The 345,384-byte crate matched both Cargo.lock checksums, contained 239 members and had zero license/notice candidates. Both target queue rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidate evidence. All 839 records in the artifact queue remain OPEN. The package manifest directly declares MIT; the workspace trio expression applies to the workspace default/future contributions, not the member's effective SPDX. Root LICENSE.md contains the Foundation MIT family assignment and Xcode caveat.

P0.43 exact archive and pinned source evidence is validated for the remaining slint-tokio / objc2-foundation 0.2.2 row. Cargo.lock SHA-256 is 0ee638a5da3799329310ad4cfa62fbf045d5f56e3ef5ba4149e7452dcf89d5a8, SPDX MIT, and no P0.17 native-build signal is recorded. The pinned source is repository madsmtm/objc2, tag frameworks-0.2.2, commit e282618be4c3a3b9542957e0c8540e9588472ce8, path framework-crates/objc2-foundation. The package directly declares MIT/version/repository; root Cargo.toml has no [workspace.package] inheritance block; root LICENSE.txt is MIT.

Dependency inventory [48092115604](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115604) passed 106/106 steps on exact head 20c5ad247681df421ae308dd3547ae349ad6768b. All six P0.43 evidence stages passed. Artifact [16183041277](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115604/artifacts/16183041277), digest sha256:424a5acd34cc4113f258b3134acd502738d590b51dbfb702a599858779835564, size 8,845,173 bytes, was downloaded and independently verified. All 8 archive and 4 source manifest entries passed byte-size/SHA-256 verification, and all 3 pinned source files matched recomputed Git blob SHA-1. The 249,330-byte crate matches Cargo.lock, has 233 members and zero license/notice candidates. The archive candidate filter excludes Rust source-code extensions, and its fixture retains a real LICENSE.txt while excluding Rust copying.rs files. The P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidate evidence. All 839 artifact queue rows remain OPEN.

LiveKit Windows validation [48092115521](https://github.com/armanpreet-singh/meowCord/actions/runs/48092115521) remains in progress. PR [#59](https://github.com/armanpreet-singh/meowCord/pull/59) remains draft and unmerged. See docs/P0-43_OBJC2_FOUNDATION_0_2_2_LICENSE_EVIDENCE.md.


## Native build/link and bundled payload audit (P0.18)

P0.18 reviewed the merged-main inventory run [47645345378](https://github.com/armanpreet-singh/meowCord/actions/runs/47645345378), artifact [15985334904](https://github.com/armanpreet-singh/meowCord/actions/runs/47645345378/artifacts/15985334904). The broad all-features/all-target metadata report contains 167 native build/link signal rows: 62 LiveKit and 105 Slint/Tokio. These include 166 custom-build targets, 13 Cargo `links` rows and one `cdylib` metadata row; they are not a count of Windows native libraries shipped by the PoCs.

The audit traces LiveKit's `webrtc-sys` build path, which downloads a platform-specific prebuilt WebRTC ZIP and statically links the native `webrtc` library. The exact Windows x64 release asset and GitHub-published SHA-256 are recorded, along with the source-code gap that the inspected build helper does not verify that hash before extraction. The report also records the versioned WebRTC NOTICE file and the need to inspect the exact archive's complete third-party notices.

The current Slint PoC explicitly selects `backend-winit` and `renderer-software`; `renderer-skia` is optional, so `skia-bindings` in the broad all-features inventory is not treated as a current Windows payload. The same inventory includes Linux-, Apple-, Android- and WebAssembly-specific target paths.

Historical Windows MSVC import artifacts were checked against current `main`: the 14 compared tracked paths spanning both PoC trees, `.cargo/config.toml`, the native import script and import baseline are identical to the build commit. The Slint Release executable had 18 direct PE imports and no sibling DLLs; the LiveKit executable had 12 direct imports and no sibling DLLs. All direct imports resolved as Windows System32 or API-set contracts on the runner. These scans do not inspect static archive internals, recursively resolve transitive imports, discover every runtime-loaded module or establish OS-version/audio acceptance.

**P0.18 result:** complete as a source/build-path and direct-import audit. No Cargo manifest, lockfile, build script, application source or license metadata was changed. The 167 broad metadata rows remain a conservative signal set; no native component is marked legally approved. See [P0.18 Native Build, Link and Payload Audit](P0-18_NATIVE_BUILD_LINK_AUDIT.md). P0.19 now implements archive hash verification and member-level provenance for the current Windows native build path, while preserving the distinction between captured evidence and legal review.


## Native archive integrity and target-filtered Windows inventory (P0.19)

The LiveKit Windows workflow pins the native payload input to the `webrtc-a545de4` release asset `webrtc-win-x64-release.zip`. Before any ZIP extraction, `scripts/windows/Initialize-VerifiedWebRtcArchive.ps1` checks the expected 114,348,165-byte size and SHA-256 `862403fcb248c7d8803487e4c22b8821c6130e89100cb9c69be95ef45ff46146`. The workflow then sets `LK_CUSTOM_WEBRTC` to the extracted, verified `win-x64-release` directory so the pinned `webrtc-sys` build helper consumes that exact directory and skips its own unverified download path.

The extractor rejects rooted or traversal member paths, unexpected ZIP roots, duplicate member paths and symbolic-link entries. It verifies expected build metadata, the `include` tree, `lib/webrtc.lib` and `LICENSE.md`, and exports `native-webrtc-archive-members.csv` with every regular member path, compressed/uncompressed size and SHA-256. The LiveKit workflow recomputes each extracted member hash after the MSVC builds, then uploads the archive, extracted tree, member manifest and executable import evidence together.

The dependency inventory additionally exports `windows-x64-msvc-native-build-footprint.csv` from `cargo metadata --all-features --filter-platform x86_64-pc-windows-msvc --format-version 1 --locked`. It is distinct from `native-build-footprint.csv`, which remains the broad all-target graph. Cargo's `--filter-platform` narrows the resolved dependency graph, but its `packages` array continues to contain package manifest definitions; the filtered CSV is therefore a target-filtered Cargo metadata signal inventory, not proof of exact object compilation or final static/dynamic payload closure. See the [Cargo metadata reference](https://doc.rust-lang.org/cargo/commands/cargo-metadata.html).

The archive member hash manifest supplies reproducible file-level inputs for later license/notice mapping. It does not establish that the archive's `LICENSE.md` is the complete notice set for every bundled component, nor does it close any P0.14 review queue row or approve binary redistribution. Runtime-loaded modules, device/driver dependencies, transitive imports, and static archive symbol/object closure remain separate audit surfaces. P0.19 remains in progress until exact PR-head CI passes and the generated archive artifact is inspected.


## P0.19 verified native archive evidence

P0.19 is complete for the pinned Windows x64 archive integrity and target-filtered Cargo metadata scope. PR #30 merged as `ea17300512ca9b01c2ff1902773691a9d252a188`; exact-head LiveKit, dependency-inventory and post-merge LiveKit checks passed (runs [47655892298](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892298), [47655892289](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892289), and [47657133345](https://github.com/armanpreet-singh/meowCord/actions/runs/47657133345)). The post-build step rechecked all 38,755 extracted archive members against their P0.19 SHA-256 records. The target-filtered x64 MSVC native metadata CSV contained 92 signal rows (56 Slint/Tokio and 36 LiveKit). Native evidence artifact [15991255211](https://github.com/armanpreet-singh/meowCord/actions/runs/47655892298/artifacts/15991255211) contains the pinned ZIP, extracted payload, member manifest and PE import inventory. This is build-integrity evidence, not legal approval or a complete component SBOM.

## P0.20 WebRTC archive notice and static-library evidence

P0.20 adds an automated pass over the verified P0.19 extraction. The evidence exporter selects files whose names indicate licenses, notices, patents, copyright, authorship, contributors or third-party acknowledgements; it also captures README files within explicit third-party/license/notice directories as supporting source leads. Each selected file is checked against its P0.19 member size and SHA-256 before being copied into a path-preserving evidence directory. A CSV records archive path, target-relative path, candidate class, size and SHA-256.

The task also verifies the exact `lib/webrtc.lib` file against the archive member manifest and records its size and SHA-256. The first implementation invoked `dumpbin /LIST`, but artifact inspection revealed that DUMPBIN ignored `/LIST` with warning `LNK4044` and returned a PE section summary, not archive member names. PR #32 corrects the tool/option pairing to Visual Studio `lib.exe /nologo /LIST` and validates that at least one `.obj` member name is present before downstream crosswalking. The corrected archive-member inventory is not accepted until exact-head CI passes. File-name matching can miss notices embedded in source files or generated binaries, and a candidate notice list does not prove completeness. Human review and rights/attribution mapping remain required before binary redistribution.


## P0.20 WebRTC notice candidate and static-library evidence result

PR [#31](https://github.com/armanpreet-singh/meowCord/pull/31) merged as 0580ef43c0686673dc3e74939e5c14b37ff7a502. Exact-head LiveKit Windows run [47658910862](https://github.com/armanpreet-singh/meowCord/actions/runs/47658910862), dependency inventory run [47658910879](https://github.com/armanpreet-singh/meowCord/actions/runs/47658910879), and MergeGuard run [47658910848](https://github.com/armanpreet-singh/meowCord/actions/runs/47658910848) passed. The archive/member integrity step rechecked 38,755 extracted file hashes. The WebRTC notice-name collector found one candidate; the exact lib/webrtc.lib matched its P0.19 size/hash record and Visual Studio dumpbin /LIST generated the COFF member listing. Artifact [15991918368](https://github.com/armanpreet-singh/meowCord/actions/runs/47658910862/artifacts/15991918368) is 223,970,006 bytes, digest b4d01efa7c003870528c6a79e87fe9fe008f8c0f430d80bbc0c5f60faf4debfc.

The single candidate is not a finding that only one license or notice applies. The selector is filename/directory-based and may miss embedded, generated, binary or otherwise unrecognized notices. No package/license review queue row is closed by this native archive evidence.

## P0.21 WebRTC static archive member provenance

P0.21 adds a source-provenance lead crosswalk between the COFF archive member names and object targets/compile command paths exposed by the pinned archive's webrtc.ninja and desktop_capture.ninja graphs. It preserves the verified graph files and args.gn, captures Ninja target/command evidence, and provides a compact SHA-256-indexed review artifact separate from the full native payload bundle.

The crosswalk joins by object-file leaf name and records unique, ambiguous, target-only and unmatched cases. A command-line source path is a candidate reference only; this task does not fetch or hash those source files, establish their exact upstream revision, prove that a member survives the final application link, or determine license obligations. Keep all resulting records as OPEN evidence leads until package identity, source revision, file scope and applicable license/notice text are independently verified.


## P0.40 source-fetch reliability repair and P0.44 continuation

The first post-merge dependency-inventory run after P0.43, [48099727706](https://github.com/armanpreet-singh/meowCord/actions/runs/48099727706), failed in the existing P0.40 objc2-app-kit source collector because an unauthenticated GitHub Contents API request exhausted its rate limit. The package archive checks before that stage succeeded; P0.43 steps were skipped by the workflow after the failure.

PR [#60](https://github.com/armanpreet-singh/meowCord/pull/60) replaced the Contents API lookup with an isolated shallow Git fetch of the immutable upstream commit, resolving expected blob IDs from the Git tree before comparing the commit-pinned raw source bytes. Its exact-head inventory [48106934093](https://github.com/armanpreet-singh/meowCord/actions/runs/48106934093) passed 104/104 steps; LiveKit Windows [48106934288](https://github.com/armanpreet-singh/meowCord/actions/runs/48106934288) passed 31/31. PR #60 merged to main as `1e0dc085aa66c73e11ddaacf64f1b2b5402767af`; post-merge inventory [48117895314](https://github.com/armanpreet-singh/meowCord/actions/runs/48117895314) passed 106/106 steps.

The post-merge artifact [16194232632](https://github.com/armanpreet-singh/meowCord/actions/runs/48117895314/artifacts/16194232632), size 8,845,173 bytes, digest `sha256:eede43fd8f90541f0ed3d2810806b465e057d64233292b168c3c01561529316a`, was independently verified. All 301 files referenced by 30 compact size/SHA-256 manifests matched. The two objc2 0.2.2 package archives included in that run matched their Cargo.lock checksums; all six pinned source files matched the Git tree blob IDs recorded by the collectors. The generated review queue still has 839 rows, all OPEN.

P0.44 now captures the exact published archive and immutable source/license evidence for `slint-tokio / objc2-cloud-kit 0.2.2`. The lockfile checksum is `74dd3b56391c7a0596a295029734d3c1c5e7e510a4cb30245f8221ccea96b009`; SPDX metadata is MIT; no P0.17 native-build signal is recorded. Pinned source identity is `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-cloud-kit`. Its package manifest directly declares MIT and the repository, while the root workspace does not provide inherited package license metadata. The exact 27,094-byte published archive was verified against the lockfile checksum; it contains zero package-level license/notice candidates. The three pinned upstream source files match their Git tree blob SHA-1 identities. Exact-head inventory run [48128189395](https://github.com/armanpreet-singh/meowCord/actions/runs/48128189395) passed all 113 steps, and artifact [16197513334](https://github.com/armanpreet-singh/meowCord/actions/runs/48128189395/artifacts/16197513334), digest `sha256:172c252f7aff5bd3f477771a45c953d457488815a95e333e3d4e4172ebb52353`, was independently verified across 313 entries in 32 compact manifests. The 839-row package-review queue remains all OPEN. The P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.


## P0.41 follow-on rate-limit finding and shared source-fetch remediation

The first PR #61 dependency-inventory attempt, run [48120056160](https://github.com/armanpreet-singh/meowCord/actions/runs/48120056160), confirmed that PR #60 had repaired only the P0.40 objc2-app-kit 0.2.2 collector, not every older exporter. The run passed through the P0.40 and P0.41 archive evidence checks, then failed at P0.41 step 84 while `Export-Objc2AppKit032WorkspaceSourceEvidence.ps1` called the unauthenticated GitHub Contents API. The error was `API rate limit exceeded`. P0.44 stages 99-104 were skipped. The separate LiveKit Windows run [48120056173](https://github.com/armanpreet-singh/meowCord/actions/runs/48120056173) passed, and MergeGuard [48120056177](https://github.com/armanpreet-singh/meowCord/actions/runs/48120056177) left PR #61 draft and unmerged.

The remediation introduces `scripts/windows/PinnedGitSourceEvidence.psm1` and `scripts/windows/Test-PinnedGitSourceEvidence.ps1`. The module performs shallow Git transport fetches by immutable commit, resolves `<commit>:<path>` from the Git object tree, retrieves commit-pinned raw files and verifies their canonical Git blob SHA-1 before producing file-size and SHA-256 evidence. It caches object stores per repository/commit and exposes cleanup.

Ten remaining Contents API-based exporters in the dependency workflow now use the shared module: Android NDK, Lyon, r-efi, block2, dispatch2, objc2 0.6.5, objc2 0.5.3, objc2-app-kit 0.3.2, objc2-foundation 0.3.2 and objc2-foundation 0.2.2. Other workflow source exporters were checked and already use a non-Contents-API retrieval path. The workflow now parses and runs the shared helper fixture before Cargo registry fetch.

The source-wide remediation was merged in PR [#61](https://github.com/armanpreet-singh/meowCord/pull/61) as `e035d887d20a299030ec1c6bcc47423f73950b8a` after owner-requested ready transition and MergeGuard verification. Exact-head dependency inventory [48130079472](https://github.com/armanpreet-singh/meowCord/actions/runs/48130079472) passed 113/113 and LiveKit Windows [48130079259](https://github.com/armanpreet-singh/meowCord/actions/runs/48130079259) passed 31/31. Post-merge main inventory [48133799397](https://github.com/armanpreet-singh/meowCord/actions/runs/48133799397) also passed 113/113. Its artifact [16200697435](https://github.com/armanpreet-singh/meowCord/actions/runs/48133799397/artifacts/16200697435), digest `sha256:c0683b7df82f27d133281638b0f3c9a399c6fd4038ee23a93de486d73de80882`, was independently verified across 313 file entries in 32 compact manifests. All 839 package review rows remain OPEN.


## P0.44 exact-head inventory and artifact result

PR [#61](https://github.com/armanpreet-singh/meowCord/pull/61) exact-head dependency inventory [48128189395](https://github.com/armanpreet-singh/meowCord/actions/runs/48128189395) passed all 113 steps. The six objc2-cloud-kit archive/source gates, SPDX validation, aggregate source evidence check, native-build footprint check, and queue generation/test all passed. The ZIP artifact [16197513334](https://github.com/armanpreet-singh/meowCord/actions/runs/48128189395/artifacts/16197513334) has size 8,887,371 bytes and digest `sha256:172c252f7aff5bd3f477771a45c953d457488815a95e333e3d4e4172ebb52353`. Independent inspection verified 313 file entries across 32 compact manifests with no missing files or size/hash mismatches.

The exact `objc2-cloud-kit 0.2.2` archive is 27,094 bytes and matches the sole `slint-tokio` Cargo.lock SHA-256. It contains zero package-level license/notice candidates. Its VCS provenance identifies `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8` and path `framework-crates/objc2-cloud-kit`. Three pinned source files were captured and their Git tree blob identities verified. All 839 package-review queue rows remain OPEN, including the target P2 row. This is source/archive evidence, not a legal clearance or redistribution decision.

LiveKit Windows run [48130079259](https://github.com/armanpreet-singh/meowCord/actions/runs/48130079259) passed all 31 steps. PR #61 was marked ready by the repository owner and merged by MergeGuard as `e035d887d20a299030ec1c6bcc47423f73950b8a`. Post-merge inventory [48133799397](https://github.com/armanpreet-singh/meowCord/actions/runs/48133799397) passed all 113 steps. Post-merge artifact [16200697435](https://github.com/armanpreet-singh/meowCord/actions/runs/48133799397/artifacts/16200697435), digest `sha256:c0683b7df82f27d133281638b0f3c9a399c6fd4038ee23a93de486d73de80882`, was independently inspected: all 313 entries in 32 manifests matched size/SHA-256. Queue state remains 839/839 OPEN.


## P0.45 objc2-contacts 0.2.2 archive and source verification

P0.45 selected the single `slint-tokio / objc2-contacts 0.2.2` row, with Cargo.lock SHA-256 `a5ff520e9c33812fd374d8deecef01d4a840e7b41862d849513de77e44aa4889`, SPDX `MIT`, and no recorded P0.17 native-build signal. The immutable source is `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-contacts`.

The exact published archive is 17,094 bytes and matches the sole Slint Cargo.lock checksum. Its 37 members contain zero package-level license/notice candidates. Embedded Cargo VCS data identifies the immutable commit and package path. The package manifest, root workspace manifest and root `LICENSE.txt` were captured; all three canonical Git tree blob SHA-1 values match the collected source bytes. The package manifest directly declares MIT and the repository, while the workspace has no inherited package license metadata.

Exact-head dependency inventory [48135864779](https://github.com/armanpreet-singh/meowCord/actions/runs/48135864779) passed 119/119, LiveKit Windows [48135864760](https://github.com/armanpreet-singh/meowCord/actions/runs/48135864760) passed 31/31, and PR [#62](https://github.com/armanpreet-singh/meowCord/pull/62) merged as `6766acac24aa7d31d76f800fafd80cc2b5513e84`. Post-merge inventory [48236057203](https://github.com/armanpreet-singh/meowCord/actions/runs/48236057203) passed 119/119. Artifact [16252505714](https://github.com/armanpreet-singh/meowCord/actions/runs/48236057203/artifacts/16252505714), size 8,918,032 bytes and digest `sha256:ac90e063c35c0e35d22c47d58f0fb7fcd678e3a0a01074e5ab63012758b36d3a`, was independently verified across 34 compact manifests and 325 file entries with zero missing files or hash/size mismatches. All 839 queue rows remain OPEN. The target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN; no redistribution approval or legal clearance is implied.

## P0.46 objc2-core-data 0.2.2 verified archive/source evidence

P0.46 captured the single `slint-tokio / objc2-core-data 0.2.2` row. Cargo.lock SHA-256 is `617fbf49e071c178c0b24c080767db52958f716d9eabdf0890523aeae54773ef`, SPDX MIT, with no P0.17 native-build signal. The distinct `livekit-windows / objc2-core-data 0.3.2` row was outside this task. The exact 30,575-byte archive matches Cargo.lock, contains 62 regular members, no symlinks or hardlinks, and zero package-level license/notice candidates. Embedded Cargo VCS provenance identifies `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-core-data`. Three pinned source files match Git blob IDs `03337329e977867c8603cbffde45ce2c546c4d61`, `101da673b2274b0824e2225bc2333c86a0c7da12`, and `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`.

PR [#63](https://github.com/armanpreet-singh/meowCord/pull/63) merged as `66403fec26dcfd531fa27460d8c103c1654bb2cc`. Exact-head dependency inventory [48237302805](https://github.com/armanpreet-singh/meowCord/actions/runs/48237302805) passed 125/125; LiveKit Windows [48237302729](https://github.com/armanpreet-singh/meowCord/actions/runs/48237302729) passed 31/31. Artifact [16252304727](https://github.com/armanpreet-singh/meowCord/actions/runs/48237302805/artifacts/16252304727), digest `sha256:6e5e94f98d3b946da41786369419a677730ea1e9fc00dbbebef0f058591a20ca`, was independently verified across 36 compact manifests and 337 file entries. Post-merge inventory [48239173964](https://github.com/armanpreet-singh/meowCord/actions/runs/48239173964) passed 125/125. Its artifact [16254081801](https://github.com/armanpreet-singh/meowCord/actions/runs/48239173964/artifacts/16254081801), size 8,964,211 bytes and digest `sha256:7cb9446d521a6c15b6a5cb231ab42cc412977db08fbcbb1c498bb62a2be52c63`, was independently verified across 36 manifests and 337 file entries with zero mismatches. The target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN; all 839 review rows remain OPEN.

## P0.47 objc2-core-image 0.2.2 evidence implementation

P0.47 selects `slint-tokio / objc2-core-image 0.2.2`, Cargo.lock SHA-256 `55260963a527c99f1819c4f8e3b47fe04f9650694ef348ffd2227e8196d34c80`, SPDX MIT, no P0.17 native-build signal. The separate `livekit-windows / objc2-core-image 0.3.2` row has a different version/checksum and is excluded. Pinned source identity is `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-core-image`. The package manifest directly declares MIT/repository metadata; root workspace includes `framework-crates/*` without license inheritance; pinned root `LICENSE.txt` contains MIT text. Expected Git blob IDs: `946d1cdf4551287bbe6d883c367bbd6008da9606` (package manifest), `101da673b2274b0824e2225bc2333c86a0c7da12` (root workspace), and `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad` (root LICENSE).

Four package-specific PowerShell exporter/fixture scripts and six dependency-inventory stages have been added on `audit/p0-47-objc2-core-image-0-2-2-evidence`. Exact registry archive checksum, archive-derived Cargo VCS provenance, package-contained license/notice candidates and CI/artifact results are pending. Keep the target P0.17 row P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. No source-level metadata establishes redistribution approval.


## P0.47 completion and P0.48 target selection

P0.47 merged as PR #64 at `aa0a9f0ee4a7ffadd6a2140604b38c5f99964373`; its exact-head inventory, LiveKit Windows, MergeGuard, follow-up and post-merge inventory runs succeeded. P0.48 scopes the exact `slint-tokio / objc2-core-location 0.2.2` record and excludes the different LiveKit 0.3.2 dependency. The target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. This evidence work is not redistribution approval.


## P0.53 objc2-ui-kit 0.2.2 evidence scope

P0.53 captures the single `slint-tokio / objc2-ui-kit 0.2.2` lockfile identity. Cargo.lock SHA-256 is `b8bb46798b20cd6b91cbd113524c490f1686f4c4e8f49502431415f3512e2b6f`; Cargo SPDX is MIT; no P0.17 native-build signal is recorded.

The separate `objc2-ui-kit 0.3.2` lock row has checksum `d87d638e33c06f577498cbcc50491496a3ed4246998a7fbba7ccb98b1e7eab22` and is excluded. The unrelated Quartz Core 0.2.2 identity is included only as a negative crosswalk fixture.

Pinned source: `madsmtm/objc2`, commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-ui-kit`. Expected Git blob IDs: `714cd03a421ea80c45289e9149e8556a1eb733b9` (package manifest), `101da673b2274b0824e2225bc2333c86a0c7da12` (workspace manifest), and `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad` (root LICENSE).

P0.53 Windows run [48271514279](https://github.com/armanpreet-singh/meowCord/actions/runs/48271514279) passed all 165 steps, including the six objc2-ui-kit archive/source gates, SPDX validation, aggregate evidence checks and package-review queue tests. Artifact [16267832762](https://github.com/armanpreet-singh/meowCord/actions/runs/48271514279/artifacts/16267832762) is 9,520,595 bytes with SHA-256 `085c4bdc5c457cfcc1c8940ea348164f4e5fff8c3ddbb2a6e805d7121d963ea9`; the downloaded ZIP digest matched and `unzip -t` reported no corrupt members. The 303,111-byte crate matches the Slint Cargo.lock checksum and archive-derived VCS commit/path. All 8 archive manifest entries and 4 source manifest entries matched recorded size/SHA-256; all three source Git blob IDs matched the immutable commit. The archive collector found zero package license/notice candidates. The P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN, with zero candidates and no native-build signal. All 839 package-review rows remain OPEN.

## 37. 2026-12-09 P0.54 objc2-uniform-type-identifiers 0.2.2 target scope

- Target: the single `slint-tokio / objc2-uniform-type-identifiers 0.2.2` row; Cargo.lock SHA-256 `44fa5f9748dbfe1ca6c0b79ad20725a11eca7c2218bceb4b005cb1be26273bfe`; Cargo SPDX MIT; no P0.17 native-build signal is recorded.
- Pinned source: `madsmtm/objc2`, immutable commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, package path `framework-crates/objc2-uniform-type-identifiers`.
- Package manifest Git blob: `fc88916c532fa31a4f187165a75512f53de341fa`; workspace root manifest blob: `101da673b2274b0824e2225bc2333c86a0c7da12`; root LICENSE blob: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`.
- The immutable package manifest directly declares version 0.2.2, repository `https://github.com/madsmtm/objc2`, and MIT. The root workspace includes `framework-crates/*` but does not provide inherited package license metadata.
- The target queue row is P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. P0.54 implementation commit `d1692bfd6391989922424d79fe725d390f01e375` added the four package-specific PowerShell scripts and six Windows workflow gates. Exact-head Windows run [48273407901](https://github.com/armanpreet-singh/meowCord/actions/runs/48273407901) passed all 172/172 steps, including archive capture/fixture/verification, pinned-source capture/fixture/verification, SPDX validation, native-build footprint validation and package-review queue tests. Artifact [16268209367](https://github.com/armanpreet-singh/meowCord/actions/runs/48273407901/artifacts/16268209367) is 9,540,401 bytes with digest `sha256:b677eeb8cee71b263fef7760cf0f8d5c79ecfe1ede6108d8a5836f12f98a233f`; the downloaded ZIP digest matched and ZIP integrity validation passed. The 6,017-byte crate matched the Cargo.lock SHA-256 and contained 13 regular archive members, zero non-regular members and zero package license/notice candidates. Its embedded Cargo VCS metadata matched commit `e282618be4c3a3b9542957e0c8540e9588472ce8` and path `framework-crates/objc2-uniform-type-identifiers`. All 8 archive and 4 source manifest entries matched size/SHA-256; all three pinned source Git blob IDs matched. The 839-row package-review queue remains 839/839 OPEN; the target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN, with zero candidates and no native-build signal. No license clearance or redistribution approval is implied.
- The package manifest declares MIT directly, the workspace provides no inherited package-license field, and the pinned root LICENSE.txt contains MIT grant/conditions. This remains source evidence only, not license clearance.

### Exact next action

Proceed to P0.55 `slint-tokio / objc2-user-notifications 0.2.2`. Its lockfile SHA-256 is `76cfcbf642358e8689af64cee815d139339f3ed8ad05103ed5eaf73db8d84cb3`; pinned source is `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-user-notifications`, package-manifest blob `78c48933ebb37464dbf605e32027925dfc66d5cb`. First verify the exact archive/VCS pin and source provenance, then add the package-specific capture scripts and Windows gates. Preserve the P0.17 review row as OPEN. Do not open or merge a PR without explicit owner authorization.

The P0.56 task described below is complete. The exact Cargo.lock, archive-derived VCS provenance, four pinned source Git blobs and all CI artifact manifests have been verified. The package-review target remains OPEN; source evidence is not license clearance.


## P0.55 selected package and evidence target

P0.55 selects the single `slint-tokio / objc2-user-notifications 0.2.2` P0.17 row. Its Cargo.lock SHA-256 is `76cfcbf642358e8689af64cee815d139339f3ed8ad05103ed5eaf73db8d84cb3`, SPDX expression is MIT, and no P0.17 native-build signal is recorded. The separate `livekit-windows / objc2-user-notifications 0.3.2` row has checksum `9df9128cbbfef73cda168416ccf7f837b62737d748333bfe9ab71c245d76613e` and expression `Zlib OR Apache-2.0 OR MIT`; it is a distinct project/version identity and is excluded. The pinned upstream source is `madsmtm/objc2` commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-user-notifications`; expected package, workspace and root license Git blobs are `78c48933ebb37464dbf605e32027925dfc66d5cb`, `101da673b2274b0824e2225bc2333c86a0c7da12`, and `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`. P0.55 is complete. Exact-head Windows run [48315710991](https://github.com/armanpreet-singh/meowCord/actions/runs/48315710991) passed 179/179; artifact [16292456401](https://github.com/armanpreet-singh/meowCord/actions/runs/48315710991/artifacts/16292456401), digest `sha256:ea9d74c5a0513c2d85f1ffddc0b1e4b08a2351c3fbd05b2dfe08edcfaedcb467`, passed independent ZIP and 445-entry/54-manifest verification. The archive matched Cargo.lock, embedded VCS metadata matched the immutable release commit/path, all three source Git blobs matched, and zero package license/notice candidates were found. The generated 839-row review queue remains 839/839 OPEN; the target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.


## P0.56 selected package and evidence target

P0.56 selects the single `slint-tokio / profiling 1.0.18` P0.17 row. Its Cargo.lock SHA-256 is `3d595e54a326bc53c1c197b32d295e14b169e3cfeaa8dc82b529f947fba6bcf5`, SPDX expression is `MIT OR Apache-2.0`, and no P0.17 native-build signal is recorded. No `profiling` entry exists in the LiveKit lockfile. The upstream repository is `aclysma/profiling`, pinned to release commit `8271551172eb6fa4cba47369aedd93790c623df9` (commit message `Release 1.0.18`), package path `profiling`. Expected Git blob IDs: package `profiling/Cargo.toml` `f1a1a97cfa6e3b1bcafc6f53c91671cecf319f43`, root workspace `Cargo.toml` `8e089ad85fc2ed9a59bad17a08fc10ab762a5251`, root `LICENSE-MIT` `6a84e059ad8b43e03c2b06bc2af4dc1d8442808d`, and root `LICENSE-APACHE` `139dce95d473c201a8561ef17536314d8b8cda65`. Capture the published archive, verify embedded VCS commit/path, inspect the license/notice candidates and retain the full SPDX expression. Keep the target P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.
### P0.56 completed evidence: profiling 1.0.18

P0.56 completed on `audit/p0-56-profiling-1-0-18-evidence`, implementation head `9feaaf0b571ea65cdf3ee079201eeb76c203cab9`. Windows workflow [48328289717](https://github.com/armanpreet-singh/meowCord/actions/runs/48328289717) passed all 185 steps. Artifact [16297457273](https://github.com/armanpreet-singh/meowCord/actions/runs/48328289717/artifacts/16297457273), 9,591,547 bytes, SHA-256 `9d914e078a16e5c433bfb9e34edcbb9142fdf0022620bc2f6742021b1405365e`, passed ZIP integrity and 458/458 size/SHA-256 file checks across 56 compact manifests.

The 11,931-byte published crate matched the exact Cargo.lock checksum `3d595e54a326bc53c1c197b32d295e14b169e3cfeaa8dc82b529f947fba6bcf5`. Its 13 archive members were all regular files; none were non-regular. Embedded Cargo VCS metadata matched `aclysma/profiling` commit `8271551172eb6fa4cba47369aedd93790c623df9`, package path `profiling`. The archive contained zero package license/notice candidate files. The separate upstream package manifest, workspace manifest, `LICENSE-MIT` and `LICENSE-APACHE` all matched their four pinned Git blob IDs and their exported file size/SHA-256 records.

The complete SPDX expression remains `MIT OR Apache-2.0`. Source license provenance does not substitute for license files in the published archive. All 839 package-review records remain OPEN; the P0.17 target remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN with zero candidates. No distribution license route, license clearance or redistribution approval is implied. This work is on the feature branch only and is not merged into `main`.


## P0.57 objc2-core-foundation 0.3.2 archive and workspace-license evidence

P0.57 scopes both standard-SPDX P0.17 records for `objc2-core-foundation 0.3.2`: one in `poc/livekit-windows/Cargo.lock` and one in `poc/slint-tokio-windows/Cargo.lock`. Both records share Cargo registry checksum `2a180dd8642fa45cdb7dd721cd4c11b1cadd4929ce112ebd8b9f5803cc79d536` and the SPDX expression `Zlib OR Apache-2.0 OR MIT`. No P0.17 native-build signal is recorded for these rows.

The published package and pinned source identity are checked against `madsmtm/objc2`, immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, path `framework-crates/objc2-core-foundation`. The package manifest inherits version, repository and license through workspace keys. The workspace SPDX default is `Zlib OR Apache-2.0 OR MIT`; its `license-file = "LICENSE.md"` default is not inherited because the package has no `license-file.workspace = true` declaration. The pinned root `LICENSE.md` places Core Foundation in the all-other-crates trio-license group and preserves the Apple SDK/Xcode derived-works caveat. This evidence must not be collapsed into the direct-MIT classification of the separate `objc2-foundation` crate.

P0.57 adds four package-specific PowerShell exporters/fixture tests and six Windows dependency-inventory gates for archive capture, archive fixture, archive verification, source capture, source fixture and source verification. The workflow also syntax-parses all four scripts. Exact-head run [48342892939](https://github.com/armanpreet-singh/meowCord/actions/runs/48342892939) passed 191/191 on tested head `3430c0938f15bd341e0f8491d71b6eedd7cc2a76`. Artifact [16304107116](https://github.com/armanpreet-singh/meowCord/actions/runs/48342892939/artifacts/16304107116), 9,791,306 bytes, SHA-256 `d52db2ffba45ba3d6adf5d77ce12484b8be5ed0210dff179c2df05a1b6a59053`, passed independent ZIP integrity and all 470/470 file size/SHA-256 checks across 58 manifests. The published archive is 180,804 bytes, matches both lockfiles, contains 76 regular entries, zero non-regular entries and zero license/notice candidates. All three pinned source Git blob IDs matched.

The two P0.17 rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. No Cargo manifest or lockfile metadata has been changed; no license clearance, project license selection or redistribution approval is implied.

Exact next action: continue P0.58 on `audit/p0-58-objc2-core-graphics-0-3-2-evidence`. Run and verify its final Windows dependency-inventory workflow, then record the artifact and source metrics in the P0.58 evidence document and handoff. P0.57 is complete and remains unmerged. Do not merge a PR without owner authorization.


## P0.58 objc2-core-graphics 0.3.2 archive and workspace-license evidence

P0.58 scopes both P0.17 standard-SPDX records for `objc2-core-graphics 0.3.2`: one in `poc/livekit-windows/Cargo.lock` and one in `poc/slint-tokio-windows/Cargo.lock`. Both records share Cargo registry checksum `e022c9d066895efa1345f8e33e584b9f958da2fd4cd116792e15e07e4720a807`, SPDX expression `Zlib OR Apache-2.0 OR MIT`, and no P0.17 native-build signal.

The upstream source identity is `madsmtm/objc2`, immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-core-graphics`. The package manifest inherits version, repository and license from the workspace using `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. It does not inherit the workspace `license-file = "LICENSE.md"` default. The pinned root `LICENSE.md` places Core Graphics in the all-other-crates trio-license group and retains the Apple SDK/Xcode derived-works caveat. This is source evidence, not legal clearance or redistribution approval.

P0.58 adds four package-specific PowerShell exporters/fixture tests and six Windows dependency-inventory gates for archive capture, archive fixture, archive verification, pinned-source capture, source fixture and source verification. The workflow syntax-parses all four scripts. The P0.58 review rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN until exact evidence and review justify a change.

Exact-head Windows run [48346967031](https://github.com/armanpreet-singh/meowCord/actions/runs/48346967031) passed 197/197 on tested head `9bd9c28ba07bfe1c28ad0527ff7920f62b9b7d93`. Artifact [16305984812](https://github.com/armanpreet-singh/meowCord/actions/runs/48346967031/artifacts/16305984812), 9,896,068 bytes, SHA-256 `2ac5cdc4602e791ba63ef5edd2fbc4858e9940403c7026e07015d84696e66b4e`, passed ZIP integrity and all 482/482 file size/SHA-256 checks across 60 manifests. The 84,981-byte published archive matched both lockfiles, contained 61 regular entries, zero non-regular entries and zero license/notice candidates. All three pinned upstream Git blob IDs matched. The P0.17 target rows and all 839 package-review rows remain OPEN.

Exact next action: select P0.59 by inspecting remaining OPEN standard-SPDX rows in both current Cargo.lock files and the P0.17 appendix. Verify exact package/version/checksum/upstream identity before creating a new feature branch from P0.58 tested head `9bd9c28ba07bfe1c28ad0527ff7920f62b9b7d93`. P0.58 does not close either review row; both remain OPEN. Do not merge without explicit owner authorization.


## P0.59 objc2-core-text 0.3.2 archive and workspace-license evidence

P0.59 scopes both P0.17 standard-SPDX records for `objc2-core-text 0.3.2`: one in `poc/livekit-windows/Cargo.lock` and one in `poc/slint-tokio-windows/Cargo.lock`. Both records share Cargo registry checksum `0cde0dfb48d25d2b4862161a4d5fcc0e3c24367869ad306b0c9ec0073bfed92d`, SPDX expression `Zlib OR Apache-2.0 OR MIT`, and no recorded P0.17 native-build signal.

The upstream source identity is `madsmtm/objc2`, immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-core-text`. The package manifest inherits version, repository and license from the workspace with `version.workspace = true`, `repository.workspace = true` and `license.workspace = true`. It does not inherit the workspace `license-file = "LICENSE.md"` default. The pinned root `LICENSE.md` places Core Text in the all-other-crates trio-license group and retains the Apple SDK/Xcode-derived-works caveat. This is source evidence, not legal clearance or redistribution approval.

P0.59 adds four package-specific PowerShell exporters/fixture tests and six Windows dependency-inventory gates for archive capture, archive fixture, archive verification, source capture, source fixture and source verification. The workflow syntax-parses all four scripts. Both P0.17 review rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN until evidence and separate review justify a change.

Exact-head Windows run [48349417710](https://github.com/armanpreet-singh/meowCord/actions/runs/48349417710) passed 203/203 on tested head `e53c2b8601bf389a3357e87d77387603a5686f6e`. Artifact [16308846282](https://github.com/armanpreet-singh/meowCord/actions/runs/48349417710/artifacts/16308846282), 10,010,758 bytes, SHA-256 `50c03e981c3977a9ac1fd4d52a2f58c171a7d687ef610938cfcc725f7f97123b`, passed ZIP integrity and all 494/494 file size/SHA-256 checks across 62 manifests. The 96,485-byte published archive matched both lockfiles, contained 30 regular entries, zero non-regular entries and zero license/notice candidates. All three pinned source Git blob IDs matched. The two target rows and all 839 package-review rows remain OPEN.

Exact next action: select P0.60 by reviewing remaining OPEN standard-SPDX package rows in both current Cargo.lock files and the P0.17 appendix. Verify exact package/version/checksum/upstream identity before creating a branch from P0.59 tested head `e53c2b8601bf389a3357e87d77387603a5686f6e`. P0.59 does not close either review row; both remain OPEN. Do not merge without explicit owner authorization.


## P0.60 objc2-encode 4.1.0 archive and direct-MIT source evidence

P0.60 scopes both P0.17 standard-SPDX records for `objc2-encode 4.1.0`: one in `poc/livekit-windows/Cargo.lock` and one in `poc/slint-tokio-windows/Cargo.lock`. Both rows share registry checksum `ef25abbcd74fb2609453eb695bd2f860d389e457f67dc17cafc8b8cbc89d0c33`, with package SPDX expression `MIT`.

The upstream identity is `madsmtm/objc2`, immutable release commit `8d214f5477365ffcbcbb7de058c86ed9a518efb7`, package path `crates/objc2-encode`. The package manifest directly declares version `4.1.0` and license `MIT`, inherits repository via `repository.workspace = true`, and has no package-level `license-file` inheritance. It carries the comment that future contributions are licensed under `Zlib OR Apache-2.0 OR MIT`. The root workspace defaults are version `0.3.0`, license `Zlib OR Apache-2.0 OR MIT`, and `license-file = "LICENSE.md"`. Root `LICENSE.md` lists `objc2-encode` in its direct-MIT exception group and retains the Apple SDK/Xcode-derived-works caveat. This is package/source evidence, not legal clearance or redistribution approval.

P0.60 adds four package-specific PowerShell archive/source exporters and fixture tests plus six Windows dependency-inventory gates for archive capture, archive fixture, archive verification, pinned-source capture, source fixture and source verification. The workflow also syntax-parses all four scripts. The package review rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN until separate evidence and review justify a status change.

Exact-head Windows run [48357951330](https://github.com/armanpreet-singh/meowCord/actions/runs/48357951330) passed 209/209 on final tested head `9176ae7e1ddc928a9c5f3b2bb99807fe86058314`. Artifact [16311641993](https://github.com/armanpreet-singh/meowCord/actions/runs/48357951330/artifacts/16311641993), 10,044,366 bytes, SHA-256 `a5efde98c05a81f4170d97a0c3609b4736ad8cc57cda554fd9cc536b91061529`, passed ZIP integrity and all 506/506 file size/SHA-256 checks across 64 manifests. The 21,004-byte published archive matched both lockfiles, contained 12 regular entries, zero non-regular entries and zero license/notice candidates. All three pinned source Git blob IDs matched. Both target rows and all 839 package-review rows remain OPEN.

Exact next action: select P0.61 by reviewing remaining OPEN standard-SPDX package rows in both current Cargo.lock files and the P0.17 appendix. Verify exact package/version/checksum/upstream identity before creating a new feature branch from P0.60 tested head `9176ae7e1ddc928a9c5f3b2bb99807fe86058314`. P0.60 does not close either review row; both remain OPEN. Do not merge without explicit owner authorization.


## P0.61 objc2-io-surface 0.3.2 archive and workspace-license evidence

P0.61 scopes both P0.17 standard-SPDX rows for `objc2-io-surface 0.3.2`: one in `poc/livekit-windows/Cargo.lock` and one in `poc/slint-tokio-windows/Cargo.lock`. Both rows share registry checksum `180788110936d59bab6bd83b6060ffdfffb3b922ba1396b312ae795e1de9d81d`, SPDX expression `Zlib OR Apache-2.0 OR MIT`, and no recorded P0.17 native-build signal.

The pinned upstream identity is `madsmtm/objc2`, immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-io-surface`. Its package manifest inherits version, repository and license through workspace keys. The root workspace defaults are version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and `license-file = "LICENSE.md"`. The package does not inherit `license-file`. Root `LICENSE.md` places IO Surface in the all-other-crates trio-license group and retains the Apple SDK/Xcode-derived-works caveat. This evidence is not legal clearance or redistribution approval.

P0.61 adds four package-specific PowerShell archive/source exporters and fixture tests, plus six Windows dependency-inventory gates for archive capture, archive fixture, archive verification, pinned-source capture, source fixture and source verification. The workflow syntax-parses all four scripts. Both P0.17 target rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN until separate evidence and review justify a change.

Exact-head Dependency inventory [48493848059](https://github.com/armanpreet-singh/meowCord/actions/runs/48493848059) passed 215/215 on `792462d92e473f8107b28aa4dfb1dbd050087f40`; LiveKit Windows [48493847979](https://github.com/armanpreet-singh/meowCord/actions/runs/48493847979) passed 31/31; MergeGuard [48493871550](https://github.com/armanpreet-singh/meowCord/actions/runs/48493871550) succeeded. PR #72 merged to main as `f4799c265ae5caf1e469b3c99ba5ce384c7cfa8a`. Post-merge inventory [48495611612](https://github.com/armanpreet-singh/meowCord/actions/runs/48495611612) also passed 215/215. PR artifact [16376506297](https://github.com/armanpreet-singh/meowCord/actions/runs/48493848059/artifacts/16376506297) was uploaded (10,073,295 bytes; digest `sha256:8705636d78320e5653d04dee040d17581b962c5f6f83bbea3fb515ce3f6751bb`), as was post-merge artifact [16376393394](https://github.com/armanpreet-singh/meowCord/actions/runs/48495611612/artifacts/16376393394) (10,073,295 bytes; digest `sha256:e591f4fbcb6ac64122ac70cf4b258b285a1027b06e74a2634b0e9c68e258816e`). The artifacts were uploaded but their ZIP contents were not independently re-audited in this record.

P0.61 is integrated through PR #72. Proceed to P0.62, the single `livekit-windows / objc2-cloud-kit 0.3.2` P0.17 row; P0.61 does not close either target P0.17 review row or establish redistribution approval.


## P0.62 objc2-cloud-kit 0.3.2 archive and workspace-license evidence

P0.62 captures the single `livekit-windows / objc2-cloud-kit 0.3.2` P0.17 standard-SPDX row with Cargo.lock SHA-256 `73ad74d880bb43877038da939b7427bba67e9dd42004a18b809ba7d87cee241c`. The separate `slint-tokio / objc2-cloud-kit 0.2.2` row was captured by P0.44 and is excluded. The P0.62 row declares `Zlib OR Apache-2.0 OR MIT` and has no recorded P0.17 native-build signal.

The pinned upstream identity is `madsmtm/objc2`, immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-cloud-kit`. The package manifest inherits version, repository and license from workspace metadata. The root workspace declares version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and `license-file = "LICENSE.md"`; the package does not inherit the license-file default. Root `LICENSE.md` places CloudKit in the all-other-crates trio-license group and preserves the Apple SDK/Xcode-derived-works caveat. This is provenance evidence, not legal clearance.

P0.62 adds four package-specific PowerShell archive/source exporters and fixture tests plus six Windows dependency-inventory gates. The archive exporter reconciles only the LiveKit 0.3.2 row and ignores the distinct Slint 0.2.2 row.

Exact-head Dependency license inventory [48497375834](https://github.com/armanpreet-singh/meowCord/actions/runs/48497375834) passed 221/221 on `2f57c9ffa696e5f3d97b6640c7f7446500e49297`. Artifact [16378481276](https://github.com/armanpreet-singh/meowCord/actions/runs/48497375834/artifacts/16378481276), 10,161,922 bytes, SHA-256 `b615a726c97f71a3f4e2947603561a1ba0200fa627de7eb10f70dcb005400edb`, was downloaded and independently checked. The ZIP digest matched GitHub and ZIP integrity passed; all 68 manifests and 530 file entries passed size/SHA-256 verification.

Exact PR-head Dependency inventory [48498848737](https://github.com/armanpreet-singh/meowCord/actions/runs/48498848737) passed 221/221 on `3be520a9fe49e383c84e0b130cc176d3bda5fcd0`; LiveKit Windows [48498848771](https://github.com/armanpreet-singh/meowCord/actions/runs/48498848771) passed 31/31; PR #73 merged as `851bc3de1b515d510a8cedcb73b9b059a5a08161`. Post-merge main inventory [48506198827](https://github.com/armanpreet-singh/meowCord/actions/runs/48506198827) passed 221/221; artifact [16384565928](https://github.com/armanpreet-singh/meowCord/actions/runs/48506198827/artifacts/16384565928) was uploaded (10,161,922 bytes; digest `sha256:9fb037404c5440b79a6edc7ad8800fe3b751ad59ad5ca01b35d48f63cb450a6d`) but was not independently re-audited.

The 68,818-byte crate archive matched the Cargo.lock checksum, contained 61 regular entries, zero non-regular entries and zero license/notice candidates. Embedded VCS provenance matched the pinned commit/path, and all three pinned source Git blob identities matched. The resulting 839-row queue retains the LiveKit `objc2-cloud-kit 0.3.2` record as P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN.

Evidence capture is not license clearance or redistribution approval. Keep the target P0.17 row and all 839 review rows OPEN unless a separate evidence review justifies a disposition change.

P0.62 is merged through PR #73 and P0.63 is complete through PR #75, with final evidence documentation through PR #76. Proceed to P0.64, the single `livekit-windows / objc2-core-image 0.3.2` P0.17 row; the `slint-tokio / objc2-core-image 0.2.2` row was separately handled by P0.47.


## P0.63 objc2-core-data 0.3.2 archive and workspace-license evidence

P0.63 captures the single `livekit-windows / objc2-core-data 0.3.2` P0.17 standard-SPDX row with Cargo.lock SHA-256 `0b402a653efbb5e82ce4df10683b6b28027616a2715e90009947d50b8dd298fa`. The separate `slint-tokio / objc2-core-data 0.2.2` row was captured in P0.46 and is excluded. The P0.63 row declares `Zlib OR Apache-2.0 OR MIT` and has no P0.17 native-build signal recorded.

The pinned upstream identity is `madsmtm/objc2`, annotated tag `frameworks-0.3.2` resolving to immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-core-data`. GitHub reports that tag as unsigned; the capture pins the resolved commit SHA and does not claim signature verification. The package manifest inherits version, repository and SPDX license from workspace metadata. The root workspace declares version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and `license-file = \"LICENSE.md\"`; the package does not inherit the license-file default. Root `LICENSE.md` places Core Data in the all-other-crates trio-license group and preserves the Apple SDK/Xcode-derived-works caveat. This is provenance evidence, not legal clearance.

P0.63 adds four package-specific PowerShell archive/source exporters and fixture tests plus six Windows dependency-inventory gates. The archive exporter reconciles only the LiveKit 0.3.2 row and ignores the different Slint 0.2.2 row.

The first 221/221 run [48546315535](https://github.com/armanpreet-singh/meowCord/actions/runs/48546315535) was independently audited and found to carry a stale CloudKit-specific source classification. The exporter, fixture and workflow assertion were corrected to require `VERSIONED_CORE_DATA_TRIO_SCOPE_AND_XCODE_CAVEAT`.

Corrected-head Dependency Inventory [48547558671](https://github.com/armanpreet-singh/meowCord/actions/runs/48547558671), final branch-head push inventory [48548990042](https://github.com/armanpreet-singh/meowCord/actions/runs/48548990042), and exact PR-head inventory [48549294748](https://github.com/armanpreet-singh/meowCord/actions/runs/48549294748) each passed 221/221. Exact PR-head LiveKit Windows [48549294718](https://github.com/armanpreet-singh/meowCord/actions/runs/48549294718) passed 31/31 including Release link. MergeGuard [48549294701](https://github.com/armanpreet-singh/meowCord/actions/runs/48549294701) succeeded. PR #75 merged as `fcd35ed0d87a3ed33eee19aff288ee8fd9c24c12`; final documentation PR #76 merged as `b5ddc261b02bc57dbb3d01731ff70dd14491c12`.

Exact PR-head artifact [16408163122](https://github.com/armanpreet-singh/meowCord/actions/runs/48549294748/artifacts/16408163122), 10,133,119 bytes, SHA-256 `0bf2400bab4cb754800f127b398843edeca992467b7205a445a71ecefab51df9`, was downloaded and independently audited. The ZIP digest matched GitHub and ZIP integrity passed; all 68 manifests and 530 file entries passed size/SHA-256 verification.

The 39,186-byte crate archive matched the single LiveKit lock checksum, contained 65 regular entries, zero non-regular entries, zero unsafe paths and zero license/notice candidates. Embedded VCS provenance and all three pinned source Git blobs matched. The source CSV has exactly three rows, and the license-scope source carries the corrected Core Data evidence kind.

The P0.17 `livekit-windows / objc2-core-data 0.3.2` row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. Evidence capture is not legal clearance or redistribution approval. PR #75 is merged; PR #76 carries the final documentation update. The package-review disposition remains OPEN.


## P0.64 objc2-core-image 0.3.2 archive and workspace-license evidence

P0.64 captures the single `livekit-windows / objc2-core-image 0.3.2` P0.17 standard-SPDX row with Cargo.lock SHA-256 `e5d563b38d2b97209f8e861173de434bd0214cf020e3423a52624cd1d989f006`. The distinct `slint-tokio / objc2-core-image 0.2.2` row was captured in P0.47 and is excluded. The P0.64 row declares `Zlib OR Apache-2.0 OR MIT` and has no recorded P0.17 native-build signal.

The pinned upstream identity is `madsmtm/objc2`, tag `frameworks-0.3.2` resolving to immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-core-image`. The package manifest inherits version, repository and SPDX license from workspace metadata. The root workspace declares version `0.3.2`, repository `https://github.com/madsmtm/objc2`, SPDX `Zlib OR Apache-2.0 OR MIT`, and `license-file = \"LICENSE.md\"`; the package does not inherit the workspace license-file default. Root `LICENSE.md` places Core Image in the all-other-crates trio-license group and retains the Apple SDK/Xcode-derived-works caveat. The annotated tag is unsigned; source capture pins its resolved commit but does not claim signature verification. This is source-provenance evidence, not legal clearance.

P0.64 adds four package-specific PowerShell archive/source exporters and fixture tests, six Windows dependency-inventory gates and syntax parsing for all four scripts. The archive exporter reconciles only the LiveKit 0.3.2 row and excludes the distinct Slint 0.2.2 record.

Exact-head Windows Dependency License Inventory [48555927055](https://github.com/armanpreet-singh/meowCord/actions/runs/48555927055) passed 221/221 on `7d21082f248ea320db7fa50ac28bc04feec4ae26`. All six Core Image-specific archive/source stages, SPDX, source-license, native-footprint and package-review queue tests passed.

Artifact [16409314477](https://github.com/armanpreet-singh/meowCord/actions/runs/48555927055/artifacts/16409314477), 10,188,554 bytes, SHA-256 `0e3d372a40af80c3462ad7bf05b723ff38ae1c02c1a1893abaea08cd7836ad42`, was downloaded and independently audited. ZIP digest matched GitHub and ZIP integrity passed. All 68 manifests / 530 file entries passed size and SHA-256 verification with zero missing, unsafe or mismatched paths.

The 95,862-byte `.crate` archive matched the lock checksum `e5d563b38d2b97209f8e861173de434bd0214cf020e3423a52624cd1d989f006`, contained 33 regular entries, zero non-regular entries, zero unsafe paths and zero license/notice candidates. Its embedded VCS commit/path matched the pinned source. The exact archive and crosswalk CSV each contain one `livekit-windows / objc2-core-image / 0.3.2` row. Three pinned source records were captured and all three canonical Git blob IDs matched. The package and root license source use the expected Core Image-specific evidence kinds.

The selected P0.17 record remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. The evidence does not establish license clearance or redistribution approval; the Apple SDK/Xcode-derived-works question remains unresolved.


## P0.65 objc2-core-location 0.3.2 archive and workspace-license evidence

Exact-head Dependency License Inventory [48580234341](https://github.com/armanpreet-singh/meowCord/actions/runs/48580234341) completed successfully with 225/225 inventory steps passing, including all six P0.65-specific gates, PowerShell syntax, SPDX, source-license, native-footprint and package-review queue checks.

Artifact [16422233110](https://github.com/armanpreet-singh/meowCord/actions/runs/48580234341/artifacts/16422233110) is 10,224,275 bytes, SHA-256 `4a1b4ec8656f3d3610148f94579c838db71b2b8868baa54a0b4c99bd54e2db1b`. The downloaded ZIP digest matched GitHub and ZIP integrity passed. All 70 manifests / 542 file entries passed independent file-size and SHA-256 checks.

The 17,032-byte `objc2-core-location 0.3.2` archive matched the sole `livekit-windows` Cargo.lock checksum `ca347214e24bc973fc025fd0d36ebb179ff30536ed1f80252706db19ee452009`. It contained 37 regular members, zero non-regular members, zero unsafe paths and zero license/notice candidates. Its VCS commit/path matched the pinned upstream. The crosswalk contains exactly one LiveKit row with SPDX `Zlib OR Apache-2.0 OR MIT`.

Three pinned source records were captured from `madsmtm/objc2` commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`: package manifest, root workspace manifest and root `LICENSE.md`. Their expected/actual Git blob IDs all matched (`62ab78962816aeeeee8d8729846516c3330858f7`, `2ebd2c878fc38565ec58ee7593352319344d3c37`, `540ae4c81adb5f64a9f61e222b688880da24300e`). The package inherits the workspace version, repository and trio SPDX license but not the workspace `license-file` default. The Apple SDK/Xcode-derived-works caveat remains unresolved.

The selected P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. No license clearance or redistribution approval is implied. No Cargo manifest, Cargo.lock or runtime source changed.


## P0.66 objc2-quartz-core 0.3.2 archive and workspace-license evidence

P0.66 captures both P0.17 standard-SPDX rows for `objc2-quartz-core 0.3.2`, one in `poc/livekit-windows/Cargo.lock` and one in `poc/slint-tokio-windows/Cargo.lock`. Both rows share Cargo.lock checksum `96c1358452b371bf9f104e21ec536d37a650eb10f7ee379fff67d2e08d537f1f` and SPDX `Zlib OR Apache-2.0 OR MIT`. No P0.17 native-build signal is recorded. The Slint `objc2-quartz-core 0.2.2` identity was separately captured by P0.51.

The pinned source is `madsmtm/objc2`, commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-quartz-core`. The package inherits version, repository and license via workspace metadata; it does not inherit the workspace `license-file = "LICENSE.md"` default. The root license groups this framework crate under Zlib / Apache-2.0 / MIT and retains the Apple SDK/Xcode-derived-works caveat. Package manifest, workspace manifest and root LICENSE Git blob IDs are respectively `b00cdfe2806d5ff8c2e4975544ee7da37747c869`, `2ebd2c878fc38565ec58ee7593352319344d3c37` and `540ae4c81adb5f64a9f61e222b688880da24300e`; all three matched.

Four package-specific PowerShell archive/source exporters and fixture scripts were added with six Windows dependency-inventory gates. No Cargo manifest, lockfile, runtime source, package version or dependency selection changed.

Exact-head Dependency License Inventory [48584413910](https://github.com/armanpreet-singh/meowCord/actions/runs/48584413910) passed all 231 inventory steps on `488edd8322db170f7d5f96bd65ba92fdbb2e9357`. All six P0.66 gates, the inherited P0.65 gates, SPDX, source-license integrity, native-footprint and package-review queue checks passed.

Artifact [16422713636](https://github.com/armanpreet-singh/meowCord/actions/runs/48584413910/artifacts/16422713636) is 10,273,458 bytes with SHA-256 `df64d5e407f5349f68ea494bbe13e7e4d6f3fed0fe3d77127e43655a8723b9e2`. Independent ZIP integrity passed; all 72 manifests and 554 entries passed size and SHA-256 checks. The 30,036-byte crate archive matched both lockfiles exactly, contained 38 regular entries, zero non-regular entries, zero unsafe paths and zero license/notice candidates. Both project crosswalk rows share one package checksum.

Both selected P0.17 rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. Evidence capture is not license clearance or redistribution approval.


## P0.67 objc2-ui-kit 0.3.2 archive and workspace-license evidence (in progress)

P0.67 is scoped to both P0.17 standard-SPDX rows for `objc2-ui-kit 0.3.2`, one in each Windows PoC Cargo.lock. Both rows share SHA-256 `d87d638e33c06f577498cbcc50491496a3ed4246998a7fbba7ccb98b1e7eab22`, SPDX `Zlib OR Apache-2.0 OR MIT`, and no recorded P0.17 native-build signal. The separate Slint `objc2-ui-kit 0.2.2` identity was captured in P0.53.

The pinned upstream is `madsmtm/objc2`, immutable commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-ui-kit`. The package inherits version, repository and license through workspace metadata and does not inherit the workspace `license-file = "LICENSE.md"` default. The package manifest Git blob is `a6551788374a9e98cb23df1b9b9f7862d49ff4a3`; workspace manifest and root LICENSE Git blobs remain `2ebd2c878fc38565ec58ee7593352319344d3c37` and `540ae4c81adb5f64a9f61e222b688880da24300e`.

Four package-specific PowerShell exporters/fixtures and six Windows inventory gates have been added. The exact-head inventory [48640521434](https://github.com/armanpreet-singh/meowCord/actions/runs/48640521434) is running. The selected P0.17 rows and all 839 package-review rows remain OPEN; no license clearance or redistribution approval is implied. No Cargo manifest, lockfile or runtime source changed.


## P0.67 objc2-ui-kit 0.3.2 archive and workspace-license evidence

P0.67 captures both P0.17 standard-SPDX rows for `objc2-ui-kit 0.3.2`, one in each Windows PoC lockfile. Both rows share Cargo checksum `d87d638e33c06f577498cbcc50491496a3ed4246998a7fbba7ccb98b1e7eab22`, SPDX `Zlib OR Apache-2.0 OR MIT`, and no P0.17 native-build signal. The separate Slint `objc2-ui-kit 0.2.2` identity was captured in P0.53.

The pinned upstream is `madsmtm/objc2`, commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-ui-kit`. The package inherits version, repository and license through workspace metadata; it does not inherit the workspace `license-file = "LICENSE.md"` default. Package manifest, workspace manifest and root LICENSE Git blob IDs are respectively `a6551788374a9e98cb23df1b9b9f7862d49ff4a3`, `2ebd2c878fc38565ec58ee7593352319344d3c37` and `540ae4c81adb5f64a9f61e222b688880da24300e`; all three expected/actual IDs matched.

Four package-specific PowerShell archive/source exporters and fixtures plus six workflow gates were added. No Cargo manifest, lockfile, runtime source, package version or dependency selection changed.

Exact PR-head Dependency License Inventory [48641061729](https://github.com/armanpreet-singh/meowCord/actions/runs/48641061729) passed 239/239. All six P0.67 gates, inherited P0.65/P0.66 gates, SPDX, source-license integrity, native-footprint and package-review queue validation passed.

Artifact [16452883414](https://github.com/armanpreet-singh/meowCord/actions/runs/48641061729/artifacts/16452883414) is 10,862,879 bytes with SHA-256 `d2060b5d9668425bef3312d4304c88ecf7d47f80cdbd272e95fc1e67ed1eb91a`. Independent inspection confirmed ZIP integrity across 2,026 entries; all 74 embedded manifests and 566 file entries passed size/SHA-256 verification. The 551,453-byte published crate matched both Cargo.lock checksums, contained 459 regular files, zero non-regular entries, zero unsafe paths and zero license/notice candidates. Both project crosswalk rows share the same checksum and SPDX declaration.

P0.67 PR [#80](https://github.com/armanpreet-singh/meowCord/pull/80) merged to `main` as `9bea627de38b8c0eab963398f39540f0c0183deb`. Its latest PR-head inventory [48642423780](https://github.com/armanpreet-singh/meowCord/actions/runs/48642423780) passed 239/239 and artifact [16453963857](https://github.com/armanpreet-singh/meowCord/actions/runs/48642423780/artifacts/16453963857) independently passed ZIP and 566/566 file checks. LiveKit Windows [48642423678](https://github.com/armanpreet-singh/meowCord/actions/runs/48642423678) passed 31/31 including release linking and WebRTC provenance. P0.66 PR #79 merged as `405d6fe7911367cc89b0592a7d9fa6d8ca233f8c`; LiveKit Windows [48640302153](https://github.com/armanpreet-singh/meowCord/actions/runs/48640302153) passed 31/31, and post-merge main inventory [48642805295](https://github.com/armanpreet-singh/meowCord/actions/runs/48642805295) passed 233/233.

Both target P0.17 rows remain P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. Evidence capture is not license clearance or redistribution approval.


## P0.68 objc2-user-notifications 0.3.2 archive and workspace-license evidence

P0.68 captures the single P0.17 standard-SPDX row for `livekit-windows / objc2-user-notifications 0.3.2`, Cargo.lock checksum `9df9128cbbfef73cda168416ccf7f837b62737d748333bfe9ab71c245d76613e`, SPDX `Zlib OR Apache-2.0 OR MIT`, with no P0.17 native-build signal. The separate Slint `objc2-user-notifications 0.2.2` identity was captured by P0.55.

The pinned upstream is `madsmtm/objc2`, commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-user-notifications`. The package inherits version, repository and license through workspace metadata, but not the workspace `license-file = "LICENSE.md"` default. Package manifest, workspace manifest and root LICENSE Git blob IDs are `2b511a77a5a411ed2bb57ffbad60f27c893aad7f`, `2ebd2c878fc38565ec58ee7593352319344d3c37`, and `540ae4c81adb5f64a9f61e222b688880da24300e`; all three expected/actual IDs matched.

Four package-specific PowerShell archive/source exporters and fixture scripts plus six Windows workflow gates were added. No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

Exact-head Dependency License Inventory [48643123729](https://github.com/armanpreet-singh/meowCord/actions/runs/48643123729) passed 245/245, including all six P0.68 gates and inherited P0.65/P0.66/P0.67 gates, SPDX validation, source-license integrity, native-footprint validation and package-review queue tests.

Artifact [16454336796](https://github.com/armanpreet-singh/meowCord/actions/runs/48643123729/artifacts/16454336796) is 10,893,565 bytes with SHA-256 `4c95d9aacfc0c339ec224152c152d4f9008a124e14263acaa5a47fb721dad831`. Independent ZIP integrity passed across 2,041 entries; all 76 manifests and 578 file entries passed size and SHA-256 verification. The 12,257-byte published crate matched the LiveKit Cargo.lock checksum, contained 24 regular entries, zero non-regular entries, zero unsafe paths and zero license/notice candidates.

P0.66 PR #79 merged as `405d6fe7911367cc89b0592a7d9fa6d8ca233f8c`; its PR-head inventory passed 233/233, LiveKit Windows passed 31/31, and post-merge main inventory [48642805295](https://github.com/armanpreet-singh/meowCord/actions/runs/48642805295) passed 233/233. P0.67 PR #80 is open against `main`; its latest PR-head inventory [48642423780](https://github.com/armanpreet-singh/meowCord/actions/runs/48642423780) passed 239/239 and artifact [16453963857](https://github.com/armanpreet-singh/meowCord/actions/runs/48642423780/artifacts/16453963857) passed independent ZIP/hash checks. Its LiveKit Windows validation [48642423678](https://github.com/armanpreet-singh/meowCord/actions/runs/48642423678) is at Release link after prior format/check/test/smoke/Clippy stages passed.

P0.68 PR [#81](https://github.com/armanpreet-singh/meowCord/pull/81) merged as `eccf0bf7139df15b7ed89320d52628543a5d10c9`. PR-head Dependency License Inventory [48645053141](https://github.com/armanpreet-singh/meowCord/actions/runs/48645053141) passed 245/245, LiveKit Windows [48645053221](https://github.com/armanpreet-singh/meowCord/actions/runs/48645053221) passed 31/31, MergeGuard succeeded, and post-merge main inventory [48647464241](https://github.com/armanpreet-singh/meowCord/actions/runs/48647464241) passed 245/245.

The selected P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. Evidence capture is not license clearance or redistribution approval.


## P0.69 objc2-metal 0.3.2 archive and workspace-license evidence

P0.69 captures the single P0.17 standard-SPDX row for `slint-tokio / objc2-metal 0.3.2`, Cargo.lock checksum `a0125f776a10d00af4152d74616409f0d4a2053a6f57fa5b7d6aa2854ac04794`, SPDX `Zlib OR Apache-2.0 OR MIT`, and no recorded P0.17 native-build signal. The distinct Slint `objc2-metal 0.2.2` identity was captured by P0.50 and is excluded.

The pinned upstream is `madsmtm/objc2`, commit `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`, package path `framework-crates/objc2-metal`. The package inherits version, repository and license through workspace metadata, but not the workspace `license-file = "LICENSE.md"` default. Package manifest, workspace manifest and root LICENSE Git blob IDs are `595142580c7bb7712a196bf45e55ec456a52454d`, `2ebd2c878fc38565ec58ee7593352319344d3c37`, and `540ae4c81adb5f64a9f61e222b688880da24300e`.

The published crates.io archive contains zero license/notice candidates and remains `OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE`. The synthetic positive test fixture includes a `LICENSE-APACHE` candidate to verify that real license files are retained, while Rust source files such as `copying.rs` are not misclassified. Archive/source exporters, four fixtures and six workflow gates are staged on the clean P0.69 mainline branch. No Cargo manifest, Cargo.lock, runtime source, package version or dependency selection changed.

Clean-mainline Dependency License Inventory [48655487815](https://github.com/armanpreet-singh/meowCord/actions/runs/48655487815) passed 251/251 on implementation head `f8a98fa426842603934cf9b0df223c838bad16da`, including all six Metal gates. Artifact [16460652041](https://github.com/armanpreet-singh/meowCord/actions/runs/48655487815/artifacts/16460652041), 11,141,382 bytes, SHA-256 `e46f74c553d14d8416852f8dad93982e89d4adb084f596fc331c17ec07681095`, passed independent ZIP integrity across 2,056 entries and all 590 file entries across 78 compact manifests. The 226,999-byte published crate matched the Slint Cargo.lock checksum exactly; its tar contained 116 regular files, zero non-regular entries, zero unsafe paths and zero license/notice candidates. Package, workspace and root LICENSE Git blobs matched the pinned source identities. Commits after the tested implementation head are documentation-only; PR-head validation remains pending. P0.69 PR [#82](https://github.com/armanpreet-singh/meowCord/pull/82) has merged as `a95fdaad9c8ebcf7f62a40ece630bc48a469912a`; PR-head Dependency License Inventory [48657406142](https://github.com/armanpreet-singh/meowCord/actions/runs/48657406142) passed 251/251 and LiveKit Windows [48657406154](https://github.com/armanpreet-singh/meowCord/actions/runs/48657406154) passed 31/31.

The selected P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. The archive candidate is preserved as evidence; it does not select a license option or authorize redistribution.


## P0.70 clipboard-win 5.5.0 archive and repository-license evidence (in progress)

P0.70 captures the single P0.17 standard-SPDX row for `slint-tokio / clipboard-win 5.5.0`, Cargo.lock SHA-256 `9b76efc7832e7f5d7c01ab24ca5cd8041a47dd58e2f6054bfb53a815a2b4bf6f`, declared BSL-1.0 and no P0.17 native-build signal.

The pinned upstream is `DoumanAsh/clipboard-win`, release commit `a71229f8eab05000491982a0e6b4b3e66b3e0c6c`. Pinned source Git blobs are Cargo.toml `1838018b0357334a15971f3754f7209bc4beab23`, repository LICENSE `36b7cd93cdfbac762f5be4c6ce276df2ea6305c2`, and README.md `5d455b43274b7acaeb825ce599a75deb10c320cb`.

The Cargo.toml directly declares `license = "BSL-1.0"` and an include allowlist of `**/*.rs`, `Cargo.toml`, `README.md`. The root repository LICENSE is therefore intentionally captured separately as source evidence and must not be assumed to exist in the published crate. The four package-specific archive/source exporters and fixtures and six Windows inventory gates are staged on the clean branch. Exact-head CI and archive inspection are pending; no package archive candidate count is yet asserted.

The selected P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN; all 839 package-review rows remain OPEN. Capturing repository license text is evidence only, not legal clearance or redistribution approval.


## P0.70 clipboard-win 5.5.0 archive and repository-license evidence

P0.70 captures the single P0.17 standard-SPDX row for `slint-tokio / clipboard-win 5.5.0`, Cargo.lock SHA-256 `9b76efc7832e7f5d7c01ab24ca5cd8041a47dd58e2f6054bfb53a815a2b4bf6f`, direct SPDX `BSL-1.0`, and no recorded P0.17 native-build signal.

The pinned upstream is `DoumanAsh/clipboard-win`, release commit `a71229f8eab05000491982a0e6b4b3e66b3e0c6c`. Package manifest, repository LICENSE and README Git blob IDs are respectively `1838018b0357334a15971f3754f7209bc4beab23`, `36b7cd93cdfbac762f5be4c6ce276df2ea6305c2`, and `5d455b43274b7acaeb825ce599a75deb10c320cb`. All three expected/actual IDs matched. The package manifest declares `license = "BSL-1.0"` and include allowlist `**/*.rs;Cargo.toml;README.md`, which excludes the repository root `LICENSE` from published crate contents. The separate pinned repository LICENSE begins with Boost Software License Version 1.0.

Four package-specific PowerShell exporters/fixtures and six Windows Dependency License Inventory gates were added. No Cargo manifest, lockfile, runtime source, package version or dependency selection changed.

Exact-head Dependency License Inventory [48743437170](https://github.com/armanpreet-singh/meowCord/actions/runs/48743437170) passed all 256 workflow steps. All six P0.70 archive/source checks, SPDX validation, source-license integrity, native-footprint validation and the 839-row package-review queue test passed.

Artifact [16500436984](https://github.com/armanpreet-singh/meowCord/actions/runs/48743437170/artifacts/16500436984) is 11,176,435 bytes with SHA-256 `99e8dc641f077cffb7f0a0d500d53449039c292529f1d5bbc2f501079a4145fa`. Independent ZIP integrity passed across 2,070 entries; all 80 compact manifests and 602 file entries passed size/SHA-256 verification. The published 23,906-byte crate matched Cargo.lock, contained 18 regular files, zero non-regular entries, zero unsafe paths and zero license/notice candidates. Archive VCS provenance matched the pinned upstream commit.

The selected P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. Evidence capture is not license clearance or redistribution approval.


## P0.71 dispatch 0.2.0 archive and upstream-license evidence (validated and merged)

P0.71 scopes the single P0.17 standard-SPDX row `slint-tokio / dispatch 0.2.0`, with Cargo.lock checksum `bd0c93bb4b0c6d9b77f4435b0ae98c24d17f1c45b2ff844c6151a07256ca923b`, direct Cargo SPDX `MIT` and no P0.17 native-build signal. This is a different crate from `dispatch2 0.3.1`, which was captured by P0.37.

The pinned upstream is `SSheldon/rust-dispatch`, tag `0.2.0`, resolving to commit `82d6c7a5b75dc0c71c3f46f87bb6c16a476f7748` and tree `709703d9e804416ef7b9156164b1b134d5228a73`. The commit/tag is unsigned. The package manifest blob is `8cc82a81526484217820b15c59af4bae8fb924fd`; README blob is `2a6d1a4bb64a4014061265b2337f164bbe7799a0`. Cargo.toml declares package name, version, repository and MIT directly, with no `license-file` field.

The full pinned release tree contains no root LICENSE/COPYING/NOTICE file among the enumerated source paths. The new source exporter probes `LICENSE`, `LICENSE-MIT`, `LICENSE.txt`, `COPYING`, `COPYRIGHT`, `NOTICE` and `UNLICENSE` against the immutable Git commit and records an explicit absence-evidence row rather than inventing license text. The published archive scan and exact PR-head inventory completed successfully; all seven source-tree license/notice probes are explicitly recorded absent.

Four package-specific PowerShell exporters/fixtures and six Windows Dependency License Inventory gates have been added. No Cargo manifest, lockfile or runtime source changed. Exact PR-head Dependency License Inventory [48762586295](https://github.com/armanpreet-singh/meowCord/actions/runs/48762586295) passed, and LiveKit Windows MSVC [48762586274](https://github.com/armanpreet-singh/meowCord/actions/runs/48762586274) passed 29/29 steps. PR #84 merged as `73cbdb5f440d5032377983f5b34f1d98443839dc`.

The selected P0.17 row remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. The MIT metadata declaration and missing source license text do not establish license-text completeness, legal clearance or redistribution approval.


## P0.72 drm-fourcc 2.2.0 archive and upstream source evidence (merged)

P0.72 captures one P0.17 row: `slint-tokio / drm-fourcc 2.2.0`, Cargo.lock SHA-256 `0aafbcdb8afc29c1a7ee5fbe53b5d62f4565b35a042a662ca9fecd0b54dae6f4`, SPDX MIT and native-build signal YES because the published crate contains `build.rs`. The package is absent from the LiveKit lockfile.

The pinned upstream release is `dzfranklin/drm-fourcc-rs` commit `7b9f80060ffd4b35cd236437e65a17fb517d163c`. Pinned Cargo.toml, README and build.rs Git blobs were verified. The package manifest declares MIT and has no `license-file`; the optional `readme` key is omitted and Cargo resolves it to `README.md`. The `build.rs` exists, but clang/bindgen generation is behind optional `build_bindings`; default feature remains `std`.

Exact PR-head Dependency License Inventory [48785044960](https://github.com/armanpreet-singh/meowCord/actions/runs/48785044960) and LiveKit Windows Audio PoC [48785044696](https://github.com/armanpreet-singh/meowCord/actions/runs/48785044696) succeeded on head `d6f5003ef01a590dc3ea70b35743278a52f546f5`. Post-merge main Dependency License Inventory [48798620333](https://github.com/armanpreet-singh/meowCord/actions/runs/48798620333) succeeded on merge commit `71fd1b230b955e25c5932ca331e6583c648b569f` with all 269 workflow steps. PR [#85](https://github.com/armanpreet-singh/meowCord/pull/85) is closed and merged as `71fd1b230b955e25c5932ca331e6583c648b569f`.

Artifact [16521544081](https://github.com/armanpreet-singh/meowCord/actions/runs/48782838550/artifacts/16521544081), 11,222,728 bytes, SHA-256 `f590336a2544a692f0fba8701729940764901f4fe7191c937e5b08187fb5b506`, passed independent ZIP and 626/626 referenced-file checks across 84 manifests. The 12,192-byte crate matched Cargo.lock, contained 14 regular files, and had zero bundled license/notice candidates. Seven pinned release-tree license/notice path probes are recorded absent.

The selected P0.17 row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN. All 839 package-review rows remain OPEN. MIT metadata and the absent pinned release license text are evidence findings, not legal clearance or redistribution approval.


## P0.73 gl_generator 0.14.0 archive and upstream source evidence (capture complete; review open)

P0.73 captures the single P0.17 row `slint-tokio / gl_generator 0.14.0`, Cargo.lock SHA-256 `1a95dfc23a2b4a9a2f5ab41d194f8bfda3cabec42af4e39f08c339eb2a0c124d`, direct Cargo SPDX `Apache-2.0`, and native-build signal NO. The package is absent from the LiveKit lockfile; its direct dependencies are `khronos_api`, `log`, and `xml-rs`.

The pinned upstream is canonical repository `rust-windowing/gl-rs`, tag `gl-v0.14.0`, commit `ea503e8d5fb6d73c6030e6191ce738cd3bf3433e`, package path `gl_generator`. Cargo.toml retains the historical declared repository URL `https://github.com/brendanzab/gl-rs/`. Verified Git blobs include package manifest `e49ff88c9812101d5a7c048e0146ba7bb50ec62d`, workspace manifest `b4d7ce1d2ba739177ba1974e7de299edaaba0fca`, README `36d3e707b6c9adc64560b1c8b5ecf513503ff6d3`, source `lib.rs` `ebeb07be2556dbc27040f1b64159b15c35d9bed3`, and repository-root Apache LICENSE `d645695673349e3947e8e5ae42332d0ac3164cd7`.

The exact published crate archive is 22,330 bytes; its SHA-256 matches the single Slint Cargo.lock package checksum. The archive declares Apache-2.0 and contains zero LICENSE/NOTICE candidate files. Its Cargo VCS JSON pins the expected commit but has no `path_in_vcs` property. The evidence records that fact as `NOT_RECORDED`; it does not infer the package directory from this optional field. The package path `gl_generator` is independently established from the immutable upstream workspace manifest and Git tree. The original VCS JSON is retained in the uploaded artifact at the non-hidden path `vcs-provenance/cargo-vcs-info.json`.

Exact-head Windows Dependency License Inventory [48810107599](https://github.com/armanpreet-singh/meowCord/actions/runs/48810107599) passed all 275 steps, including all six P0.73 gates. Artifact [16537546579](https://github.com/armanpreet-singh/meowCord/actions/runs/48810107599/artifacts/16537546579) (11,264,741 bytes, SHA-256 `8ed19c3ec8f7be30d2b48a7368e31534bff439f704acdd14f023a746d29f6473`) was independently inspected: all 14 archive/source hash-manifest entries and all five upstream Git blob IDs match. The ZIP retains the archive, package manifest, README, VCS provenance, workspace manifest, source header, repository LICENSE and evidence manifests.

Four package-specific PowerShell exporters/fixtures and six workflow gates are implemented. No Cargo manifest, Cargo.lock, runtime source or dependency selection changed. Draft PR [#86](https://github.com/armanpreet-singh/meowCord/pull/86) is open against `main`.

The P0.17 row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN; all 839 package-review rows remain OPEN. The package's Apache-2.0 declaration and upstream repository-root LICENSE are evidence findings, not legal clearance or proof of the crate's full redistribution scope.

## P0.86 cesu8 1.1.0 archive and pinned source evidence (merged; human review open)

P0.86 captures the LiveKit Windows `cesu8 1.1.0` P1 row. The exact 10,555-byte crates.io archive SHA-256 `6d43a04d8753f35258c91f8ec639f792891f748a1edbd759cf1dcea3382ad83c` matches the unique Cargo.lock checksum. The archive contains seven regular files and no `.cargo_vcs_info.json` or `Cargo.toml.orig`; the evidence records both absences rather than fabricating Cargo VCS metadata.

All seven published files match `emk/cesu8-rs@f18962a9de5189f21600b7ff2898845157df4447` by byte size, SHA-256 and Git blob SHA-1. The complete source crosswalk records 7/7 `True` rows. The archive's `COPYRIGHT-RUST.txt` matches the pre-existing queue candidate SHA-256 `5ca77347e58205d3b543c04a9c5bdd11d20a9f3108a7b246640edffa999b5f35`.

Exact-head Dependency License Inventory [50273220946](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220946), LiveKit Windows MSVC [50273220987](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220987), and MergeGuard [50273220966](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220966) passed. PR [#105](https://github.com/armanpreet-singh/meowCord/pull/105) merged as `a3ea480dbfb0504a6e322f1cc838f7a54fb387f6`. Inventory artifact [17216687651](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220946/artifacts/17216687651), 18,377,871 bytes, SHA-256 `3127992735b1acc061d56f0063c04de30da3be1967758acaec9df6d5932a2b23`, was downloaded; its digest matched GitHub's published value and ZIP integrity passed. The embedded archive and seven-row source crosswalk were independently inspected.

The original Cargo value `Apache-2.0/MIT` remains `UNRESOLVED_LEGACY_SLASH`. The Rust notice is scoped evidence for marked Rust-derived material and includes third-party material; it is not treated as a blanket license grant for every crate file. The P1 review row remains OPEN. Evidence capture is not legal clearance or redistribution approval.

## P0.87 fs2 0.4.3 archive and pinned source evidence (merged; human review open)

P0.87 captures the LiveKit Windows P1 row `fs2 0.4.3`, Cargo.lock SHA-256 `9564fc758e15025b46aa6643b1b77d047d1a56a1aea6e01002ac0c7026876213`. The published 13,138-byte archive has SHA-256 `9564fc758e15025b46aa6643b1b77d047d1a56a1aea6e01002ac0c7026876213`, matching Cargo.lock exactly. It contains 11 members: ten original source files including `Cargo.toml.orig` and two package-local license texts, plus generated normalized `Cargo.toml`. No `.cargo_vcs_info.json` is present; that absence is explicitly captured.

The pinned upstream is `danburkert/fs2-rs`, tag `0.4.3`, resolving to unsigned commit `e1d4843b7c19e3ce1ecbae92255223de31b36d3b`. All ten original published source files match the pinned tree by byte size, SHA-256 and Git blob SHA-1. The two package-local candidate texts, `LICENSE-APACHE` and `LICENSE-MIT`, match their existing queue-candidate hashes. The pinned README describes distribution under the terms of both MIT and Apache 2.0, not an either-at-option choice; this source wording does not resolve the old Cargo slash expression.

Exact-head Dependency License Inventory [50282338669](https://github.com/armanpreet-singh/meowCord/actions/runs/50282338669) passed 294/294, LiveKit Windows MSVC [50282338663](https://github.com/armanpreet-singh/meowCord/actions/runs/50282338663) passed 31/31, and MergeGuard [50282352040](https://github.com/armanpreet-singh/meowCord/actions/runs/50282352040) succeeded after rerun. PR [#106](https://github.com/armanpreet-singh/meowCord/pull/106) merged as `369ad12e0bb058254166593496514c0dbcff6a73`.

The PR-triggered Inventory artifact [17220784304](https://github.com/armanpreet-singh/meowCord/actions/runs/50282338669/artifacts/17220784304), 18,444,586 bytes, SHA-256 `ff4886eabfc254d5b75ffd9ab1a97b583df84caa6155d6ec4460d0e0defc7ce7`, was downloaded and independently digest/ZIP verified. It contains the exact FS2 archive, 11 archive-member rows and ten successful original-source crosswalk rows. Post-merge main Inventory [50284115173](https://github.com/armanpreet-singh/meowCord/actions/runs/50284115173) also passed all 294 listed steps on merge commit `369ad12e0bb058254166593496514c0dbcff6a73`. Its artifact [17222255833](https://github.com/armanpreet-singh/meowCord/actions/runs/50284115173/artifacts/17222255833), 18,444,586 bytes, SHA-256 `340cd1bc40d2bc6a7ecc537742a7262c7a7f7b1fc8f52d5c3af8114c52e44164`, was downloaded; local digest matched GitHub and ZIP integrity passed.

The raw Cargo value `MIT/Apache-2.0` remains `UNRESOLVED_LEGACY_SLASH`. The pinned README's "terms of both" wording does not grant an either-at-option interpretation. The P1 row remains OPEN; no SPDX rewrite, license selection or redistribution approval is made.

## P0.88 ident_case 1.0.1 archive and pinned source evidence (merged; human review open)

P0.88 captures the LiveKit Windows P1 row `ident_case 1.0.1`, Cargo.lock SHA-256 `b9e0384b61958566e926dc50660321d12159025e767c18e043daf26b70104c39`. The exact 3,492-byte crates.io archive matches Cargo.lock. Its nine package-member rows include seven original files plus normalized Cargo manifest metadata and Cargo VCS metadata. The VCS metadata pins `TedDriggs/ident_case`, commit `bf0d863e3006b40a0d923a81d7b2dd2db1136c2c`, package root. All seven original files crosswalk to that immutable version-bump commit by byte size, SHA-256 and Git blob SHA-1.

The published manifest preserves the raw value `MIT/Apache-2.0`; the pinned tree has one MIT `LICENSE` file and no Apache license file or README license clarification. The original queue candidate `LICENSE` has SHA-256 `508a77d2e7b51d98adeed32648ad124b7b30241a8e70b2e72c99f92d8e5874d1`. This is an evidence mismatch, not proof that the package may be narrowed to MIT. Keep the P1 row OPEN.

PR [#107](https://github.com/armanpreet-singh/meowCord/pull/107) merged as `1ff814cd6a6703460908b761d9364a2f04310cb5`. Exact-head Dependency License Inventory [50287515397](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515397) passed 294/294, LiveKit Windows MSVC [50287515391](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515391) passed 31/31, and the dedicated evidence workflow [50287515486](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515486) passed 9/9. MergeGuard [50287515393](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515393) merged the PR.

Dedicated evidence artifact [17222831584](https://github.com/armanpreet-singh/meowCord/actions/runs/50287515486/artifacts/17222831584), 23,809 bytes, SHA-256 `6810460a1b37503ac6225e30aee122577c7a9c116672982649d717896c53453f`, was downloaded and independently digest/ZIP verified. Post-merge main Inventory [50289189360](https://github.com/armanpreet-singh/meowCord/actions/runs/50289189360) passed all 294 steps on the merge commit. Artifact [17221844302](https://github.com/armanpreet-singh/meowCord/actions/runs/50289189360/artifacts/17221844302), 18,444,578 bytes, SHA-256 `1f68a1a2ff4f5da66a4a7480d10815782e0436a5bb52743636572f4e4d48f688`, was downloaded and independently digest/ZIP verified.

## P0.89 jni 0.21.1 archive and pinned source evidence (merged; human review open)

P0.89 targets the LiveKit Windows P1 row `jni 0.21.1`, Cargo.lock SHA-256 `1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97`. The raw Cargo value is `MIT/Apache-2.0`; the queue row remains `P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN`, with two package-local candidate files:

| Candidate | Existing queue SHA-256 |
|---|---|
| `LICENSE-APACHE` | `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` |
| `LICENSE-MIT` | `fea1d5bf3dd71605ce5d7d2ff695c1837e914c77195e523a86b5391716477960` |

The pinned upstream is `jni-rs/jni-rs`, tag `v0.21.1`, at verified commit `09a5911358ffa846b5c85451c050a0e64669e863` (release commit dated 2023-03-15; root tree `7c6f930d18fc412776527d013016cdd8973d3548`). The pinned root manifest declares the exact package `jni 0.21.1`, repository `https://github.com/jni-rs/jni-rs` and raw value `MIT/Apache-2.0`. The root tree contains both Apache and MIT license texts; the README explicitly says the package is licensed under either license at the recipient's option. The crate exporter requires Cargo VCS metadata to be present and match the tag commit with repository-root package path. Source identity is accepted only after every non-generated published archive file matches the pinned Git tree by byte size, SHA-256 and Git blob SHA-1.

PR [#109](https://github.com/armanpreet-singh/meowCord/pull/109) merged on 2026-12-18 as `fd8aec07d2e54c3902d55952ea10a89766098aa9`. Exact-head dedicated archive/source workflow [50291831912](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831912), Dependency License Inventory [50291831747](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831747) (294 steps), LiveKit Windows MSVC [50291831850](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831850) (31 steps), and MergeGuard [50291831871](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831871) passed. GitHub artifact metadata reports dedicated artifact [17224611017](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831912/artifacts/17224611017), 441,379 bytes, SHA-256 `69fe256e9f0163d8f4b8a2fd17d86fed112d769193725f59b1117b5669449f81`, and Inventory artifact [17224506978](https://github.com/armanpreet-singh/meowCord/actions/runs/50291831747/artifacts/17224506978), 18,444,581 bytes, SHA-256 `98456e757f48bcd0f1ea718081a828a6d5bf49ceef46ae534a41f5d38b75a6b4`. These P0.89 artifact ZIPs were not independently downloaded and rehashed in this reconciliation. Preserve raw `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`; the source README's either-at-option wording is evidence for human review, not a repository license decision. The P1 row remains OPEN. No Cargo manifest, Cargo.lock, dependency selection or runtime code was changed.


## P0.90 same-file 1.0.6 archive and pinned source evidence (merged; human review open)

P0.90 captures the shared `livekit-windows` and `slint-tokio` P1 rows for `same-file 1.0.6`. Both Cargo.lock records use SHA-256 `93fc1dc3aaa9bfed95e02e6eadabb4baf7e3078b0bd1b4d7b6b0b68378900502`. The exact 10,183-byte published crate matches this checksum. Its 16 archive members are regular files, and the three candidate files `COPYING`, `LICENSE-MIT` and `UNLICENSE` are present.

The published manifest identifies `https://github.com/BurntSushi/same-file`; Cargo VCS metadata pins the repository-root package to verified signed tag `1.0.6`, commit `5799cd323b8eefd17a089c950dac113f66c89c9e`. The 16-row source crosswalk contains 13 original source members and three generated Cargo metadata records. All 13 original members match pinned source by byte size, SHA-256 and Git blob SHA-1. The dedicated evidence manifest contains 22 entries, all present and matching their recorded size and SHA-256.

PR [#111](https://github.com/armanpreet-singh/meowCord/pull/111) merged on 2026-12-19 as `09c5f6b1bef0a31621131aa7bf73ace930b6ec90`. Exact-head Dependency License Inventory [50475703071](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703071) passed all 294 steps; LiveKit Windows MSVC [50475703082](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703082) passed all 31 steps; dedicated archive/source workflow [50475703117](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703117) passed; MergeGuard [50475703143](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703143) passed and merged.

Dedicated artifact [17304578986](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703117/artifacts/17304578986), 54,166 bytes, SHA-256 `f13f15ef7d012622488c7e69d11994e1175169fa61936a09f747e217ba535480`, was downloaded and independently verified. Inventory artifact [17304639503](https://github.com/armanpreet-singh/meowCord/actions/runs/50475703071/artifacts/17304639503), 18,444,586 bytes, SHA-256 `92c7dbee8d02c00c04ff55d698726810ff28e5d985c438710a5e2b4687e7aeea`, was downloaded, matched GitHub's digest and passed ZIP integrity testing.

Preserve raw Cargo value `Unlicense/MIT` as `UNRESOLVED_LEGACY_SLASH`. The upstream README and COPYING contain either-at-recipient-option wording, but evidence capture is not license selection, legal clearance or redistribution approval. Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT queue rows remain OPEN. The latest generated package-review queue contains 839 rows, all OPEN.

P0.91 is selected as the next evidence task: shared `walkdir 2.5.1` across both PoCs, Cargo.lock SHA-256 `b42e295b7452c4604982280d8586001fcad9b8b201cac67bca9771e7a7475403`, raw Cargo value `Unlicense/MIT`, and existing candidates `COPYING`, `LICENSE-MIT` and `UNLICENSE`. Its upstream identity and source commit remain to be independently established from the published archive.

## P0.91 walkdir 2.5.1 archive and pinned source evidence (merged; human review open)

P0.91 captures the shared `livekit-windows` and `slint-tokio` P1 / LEGACY_SEPARATOR_SOURCE_TEXT rows for `walkdir 2.5.1`. Both Cargo.lock entries use SHA-256 `b42e295b7452c4604982280d8586001fcad9b8b201cac67bca9771e7a7475403`. The exact published `walkdir-2.5.1.crate` is 25,486 bytes and matches both lockfiles. Its raw Cargo license expression remains `Unlicense/MIT`. The archive contains 21 members, all regular files or directories, and includes the three inventory candidates `COPYING`, `LICENSE-MIT` and `UNLICENSE`.

The published package identifies `https://github.com/BurntSushi/walkdir`. Cargo VCS metadata pins the repository-root package to the GitHub-verified signed tag `2.5.1`, commit `c00aa730c3e58ebe9677052c5f123f80d53fc9ff`, with an empty `path_in_vcs`. The 21-row archive/source crosswalk contains 18 original source members and three generated Cargo metadata rows. All 18 original members match the pinned source by byte size, SHA-256 and Git blob SHA-1. The `COPYING`, `LICENSE-MIT` and `UNLICENSE` files match the regenerated package-review inventory hashes. All 27 entries in the source evidence manifest exist and match their recorded size and SHA-256.

The dedicated Windows workflow passed all 10 steps on push [50487074183](https://github.com/armanpreet-singh/meowCord/actions/runs/50487074183) and exact PR head [50487079009](https://github.com/armanpreet-singh/meowCord/actions/runs/50487079009). The exact PR-head artifact [17308344863](https://github.com/armanpreet-singh/meowCord/actions/runs/50487079009/artifacts/17308344863), 106,842 bytes, SHA-256 `504987ceb1e478e49b1994db91042196ca91d2b2eac6444646ced26a43ceffdb`, was independently downloaded, digest-verified against GitHub metadata and ZIP-tested. The push artifact [17309436518](https://github.com/armanpreet-singh/meowCord/actions/runs/50486579867/artifacts/17309436518), 106,842 bytes, SHA-256 `c1e1a78c08da26c0bfc07459127eeb111ae0f22b1648c088764b98520cc7bb4a`, passed the same independent download, digest and ZIP checks.

PR [#113](https://github.com/armanpreet-singh/meowCord/pull/113) merged on 2026-12-19 at 12:47:06 UTC as `93266476202f6c712fab5e3a8f98c02b22c1a4b0`, from synchronized exact PR head `0b3c585021d474a648a330dddd2287a50963196c`. MergeGuard merged through the dedicated bot `FunctionFox-star`. Exact-head P0.91 evidence [50487864343](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864343) passed 10/10, Dependency License Inventory [50487864386](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864386) passed 294/294, and LiveKit Windows MSVC [50487864371](https://github.com/armanpreet-singh/meowCord/actions/runs/50487864371) passed 31/31.

The post-merge mainline Dependency License Inventory [50489179215](https://github.com/armanpreet-singh/meowCord/actions/runs/50489179215) passed 294/294. Its artifact [17309504887](https://github.com/armanpreet-singh/meowCord/actions/runs/50489179215/artifacts/17309504887), 18,444,595 bytes, SHA-256 `cb1c4c4716fbb5a465b085ccae134ce49945aab1d2e6a4fd923a0da39e60008e`, was downloaded, matched GitHub's digest and passed ZIP integrity testing. The regenerated queue contains 839 rows, all OPEN.

Preserve `Unlicense/MIT` verbatim as `UNRESOLVED_LEGACY_SLASH`. The upstream README and COPYING contain either-at-recipient-option wording, but this source evidence is not license selection, legal clearance, SPDX normalization or redistribution approval. Both P1 / LEGACY_SEPARATOR_SOURCE_TEXT package-review rows remain OPEN. The latest generated package-review queue contains 839 rows, all OPEN.


## P0.92 version_check 0.9.5 archive and pinned source evidence (merged; human review open)

P0.92 captured exact archive/source evidence for the shared dependency `version_check 0.9.5` in `livekit-windows` and `slint-tokio`. Both Cargo.lock entries use SHA-256 `0b928f33d975fc6ad9f86c8f283853ad26bdd5b10b7f1542aa2fa15e2289105a`. Each project has two package-local candidate files: `LICENSE-APACHE` (SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`) and `LICENSE-MIT` (SHA-256 `b7e650f3fce5c53249d1cdc608b54df156a97edd636cf9d23498d0cfe7aec63e`). The queue classifies both package records as P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN with raw Cargo expression `MIT/Apache-2.0`.

The published manifest identifies `https://github.com/SergioBenitez/version_check`. Upstream tag `v0.9.5` resolves directly to commit `d77ef9f27cc336719b2d839d09ee6635dd22f758`, dated 2024-07-25; GitHub reports the commit as unsigned. The pinned root manifest declares `version_check 0.9.5`, the repository URL above and raw `MIT/Apache-2.0`. The root tree contains both license files, and the README explicitly states either license is available at the recipient's option. The published 15,554-byte crate SHA-256 matches both Cargo.lock entries. Its `.cargo_vcs_info.json` pins the root package to the unsigned commit above; `path_in_vcs` is empty. The archive has 13 regular-file members: 11 original published files match the pinned tree by byte size, SHA-256 and Git blob SHA-1, and two generated Cargo metadata files are classified separately. Both license candidates match the refreshed inventory hashes; all 19 source-manifest entries match their recorded sizes and SHA-256 values. The root manifest excludes `static` from package publication; source crosswalk compares the published members only.

The dedicated Windows push workflow [50491258719](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719) passed 10/10. Push artifact [17310568518](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719/artifacts/17310568518), 77,068 bytes, SHA-256 `fd92be73180f459328fc74f4fa6eea58dff927c761c2f593a8fcd4510c9e08a7`, was independently downloaded, digest-verified and ZIP-tested.

PR [#115](https://github.com/armanpreet-singh/meowCord/pull/115) merged on 2026-12-19 as `8168950bdcba07973e0b949084a3aa6c928b4a5f` from exact feature head `4399a46f46062e74ad8e27abce851530a58836e6`. Exact PR-head checks all succeeded: dedicated P0.92 evidence [50492901867](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901867) (10/10), Dependency License Inventory [50492901842](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901842) (294/294), LiveKit Windows Audio PoC [50492901821](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901821) (31/31), and MergeGuard [50492901814](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901814). Post-merge mainline Dependency License Inventory [50494018118](https://github.com/armanpreet-singh/meowCord/actions/runs/50494018118), LiveKit Windows Audio PoC [50494018102](https://github.com/armanpreet-singh/meowCord/actions/runs/50494018102), and MergeGuard [50495246584](https://github.com/armanpreet-singh/meowCord/actions/runs/50495246584) also succeeded on merge commit `8168950...`.

Preserve raw Cargo expression `MIT/Apache-2.0` unchanged and keep both P1 rows OPEN. The upstream either-at-recipient-option README wording and presence of both license texts are evidence only, not SPDX normalization, license selection, legal clearance or redistribution approval. No Cargo manifest, Cargo.lock, dependency selection or runtime source changed in P0.92.

The generated 839-row dependency package-review queue remains reported as all OPEN. Next priority remains P0.83, the blocked owner decision for the two repository-owned PoC workspace packages. See `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md` and `docs/DEVELOPMENT_HANDOFF.md` for the exact gating conditions.


## P0.93 serde_urlencoded 0.7.1 archive/source evidence (merged; human review open)

P0.93 captured exact archive/source evidence for the LiveKit Windows dependency `serde_urlencoded 0.7.1`. The package remains P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN in the generated inventory. Its Cargo.lock checksum and exact 12,822-byte crates.io archive SHA-256 are both `d3491c14715ca2294c4d6a88f15e84739788c1d030eed8c110436aafdaa2f3fd`. The raw Cargo license expression remains exactly `MIT/Apache-2.0`; it is not normalized to SPDX `OR` or `AND`. The upstream repository is `nox/serde_urlencoded`, and archive `.cargo_vcs_info.json` pins the repository-root package to commit `d8bc15d16adf6b3ba6ae46d199d7109cf5079efa`. All 16 non-generated published package files crosswalk to that immutable Git tree by byte size, SHA-256 and Git blob SHA-1; two generated Cargo metadata records are classified separately. Both package-local candidates, `LICENSE-APACHE` and `LICENSE-MIT`, match the regenerated inventory hashes. All 24 source evidence manifest entries verify.

The dedicated P0.93 Windows workflow passed 9/9 on exact PR head [50620061496](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061496). Exact-head Dependency License Inventory [50620061484](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061484) passed 294/294 and LiveKit Windows Audio PoC [50620061494](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061494) passed 31/31. PR [#116](https://github.com/armanpreet-singh/meowCord/pull/116) merged as `fabfc83ab81b79e800c5744bccdb9dfb2155df49`. PR evidence artifact [17363742213](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061496/artifacts/17363742213), 71,580 bytes, SHA-256 `95b41e92c431bf2aa5ff77833e3c684fd547d1bd7e6e200abc70108f24d0c797`, was independently downloaded, digest-verified and ZIP-tested. The exact PR-head Inventory artifact [17362939723](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061484/artifacts/17362939723), 18,444,605 bytes, SHA-256 `da17ad68fa43afe60faa55374f24987530b2940caa54c827f30a0aeb4a5a9580`, was independently downloaded and checked. Its regenerated 839-row queue keeps the serde_urlencoded record P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN with raw `MIT/Apache-2.0`, both package-local candidate hashes matching the archive, and no native-build signal.

Post-merge mainline Dependency License Inventory [50621069309](https://github.com/armanpreet-singh/meowCord/actions/runs/50621069309) and LiveKit Windows [50621069265](https://github.com/armanpreet-singh/meowCord/actions/runs/50621069265) were triggered on merge commit `fabfc83ab81b79e800c5744bccdb9dfb2155df49`; their completion status is tracked in the development handoff. Preserve the original Cargo expression and keep the package-review row OPEN. This evidence is not SPDX normalization, license selection, legal clearance or redistribution approval. No Cargo manifest, Cargo.lock, dependency selection or runtime source changed in P0.93.


## P0.94 unicode-vo 0.1.0 archive and pinned-source evidence (merged; human review open)

P0.94 merged through PR [#119](https://github.com/armanpreet-singh/meowCord/pull/119), merge commit c5589ec6675bf16e117c4bd01b6c3fb550c154d2. Exact-head dedicated evidence [50629412778](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412778) passed; Dependency License Inventory [50629412761](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412761) passed 294/294; LiveKit Windows [50629412759](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412759) passed 31/31; MergeGuard [50629412738](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412738) succeeded. Post-merge Inventory [50630832841](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832841) passed 294/294 and LiveKit Windows [50630832875](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832875) passed 31/31.

The 8,084-byte unicode-vo crate matches Cargo.lock SHA-256 b1d386ff53b415b7fe27b50bb44679e2cc4660272694b7b6f3326d8480823a94. Cargo VCS pins RazrFalcon/unicode-vo commit f163f6cc40436cf793742607048273fbb8834fbd. Seven non-generated package files crosswalk to the immutable source tree; two generated Cargo metadata files are separate. Dedicated artifact [17367615261](https://github.com/armanpreet-singh/meowCord/actions/runs/50628799206/artifacts/17367615261), 47,493 bytes, SHA-256 8325cabdaf594bfb3e3b2284c89f6808b18c67b264af62c18d3bf18eaab5b272.

Preserve raw MIT/Apache-2.0 unchanged and keep P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. Archive/source evidence is not legal clearance or a license selection.


## P0.95 winapi 0.3.9 package-family archive, source and build evidence (merged; CI complete)

P0.95 was selected from post-merge mainline Inventory artifact [17368093368](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832841/artifacts/17368093368), 18,444,599 bytes, SHA-256 acb758dcbf35b3380c7eb8888c83418cf982b8d13673a814b8033d586033b7ff. PR [#120](https://github.com/armanpreet-singh/meowCord/pull/120) merged as `12c90997faea6cccdd99ba42ba8719e0b7302304`. The dedicated Windows workflow, Dependency License Inventory, LiveKit Windows and MergeGuard passed on the exact PR head; Inventory, LiveKit Windows and MergeGuard also passed post-merge on main. The three package-review rows below remain P1 / OPEN; evidence is not legal approval.

| Package | Version | Cargo.lock SHA-256 | Queue classification |
|---|---:|---|---|
| winapi | 0.3.9 | 5c839a674fcd7a98952e593242ea400abe93992746761e38641405d28b00f419 | P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN |
| winapi-i686-pc-windows-gnu | 0.4.0 | ac3b87c63620426dd9b991e5ce0329eff545bccbbb34f3be09ff6fb6ab51b7b6 | P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN |
| winapi-x86_64-pc-windows-gnu | 0.4.0 | 712e227841d057c1ee1cd2fb22fa7e5a5461ae8e48fa2ca79ec42cfc1931183f | P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN |

All three rows preserve raw Cargo MIT/Apache-2.0 and carry a custom-build signal. Root winapi candidates are LICENSE-APACHE SHA-256 b40930bbcf80744c86c46a12bc9da056641d722716c378f5659b9e555ef833e1 and LICENSE-MIT SHA-256 ce7bc3499fee93d5022ef430d5e4201e79a6d9154f3974e42f41349f0569e09b. Both GNU helper package rows have zero package-local candidates in the inventory; helper subdirectory license files are captured only as upstream source context.

Tag 0.3.9 resolves to retep998/winapi-rs commit 796a8e6c2971dc2ff1bcff166e6671284f9b5b6b, reported signature-verified by GitHub. Cargo VCS package paths are root, i686 and x86_64. The source exporter checks every non-generated published package member against the immutable Git tree by byte size and Git blob SHA-1; generated Cargo metadata is classified separately.

The MSVC native footprint records root winapi features fileapi, handleapi, processthreadsapi, std, winbase and winerror. The five module-feature nodes (std is a Cargo feature) resolve through the root build-script DATA graph to advapi32, cfgmgr32, kernel32 and user32. Root build.rs emits cargo:rustc-link-lib metadata; default kind is dylib and WINAPI_STATIC_NOBUNDLE selects static-nobundle. The winapi_ prefix is limited to GNU targets when WINAPI_NO_BUNDLED_LIBRARIES is absent.

The GNU helpers contain architecture-specific lib/*.a import archives. Their build scripts add package-local native search paths only for their matching GNU targets and only when WINAPI_NO_BUNDLED_LIBRARIES is absent; neither emits cargo:rustc-link-lib. The current LiveKit target is x86_64-pc-windows-msvc, so those GNU import archives are not asserted as active MSVC application link inputs.

P0.95 dedicated workflow push [50828764545](https://github.com/armanpreet-singh/meowCord/actions/runs/50828764545) and PR [50828777949](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777949) passed. Exact-head Inventory [50828777999](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777999), LiveKit Windows [50828777917](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777917), MergeGuard [50828777901](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777901), and post-merge Inventory [50831695852](https://github.com/armanpreet-singh/meowCord/actions/runs/50831695852), LiveKit Windows [50831695827](https://github.com/armanpreet-singh/meowCord/actions/runs/50831695827), and MergeGuard [50833771304](https://github.com/armanpreet-singh/meowCord/actions/runs/50833771304) passed.

P0.95 is provenance/build evidence only. Keep all three P1 rows OPEN. Do not normalize MIT/Apache-2.0, infer compatibility, or claim legal clearance or redistribution approval. No Cargo manifest, lockfile, dependency version or runtime source is changed.

## Project-owned P0.83 license decision update (2026-12-23)

The project owner has now selected MIT for original MeowCord-authored source and both repository-owned Windows PoC packages, with copyright notice Copyright © 2027 Armanpreet Singh. Both PoC manifests declare MIT, and the repository and package directories carry the corresponding MIT license text. Slint 1.19.1 is separately selected under the Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0 when integrated into the desktop application; the required AboutSlint-widget or public download-page badge must be displayed before binary distribution.

This project-level decision does not change third-party dependency declarations, resolve legacy license-expression rows, close the 839-row queue, or grant blanket compatibility/redistribution approval. Keep all dependency review rows and native/WebRTC notice reviews in their existing states. P0.83 remains open until exact-head inventory evidence verifies both repository-owned package rows and the required Windows checks pass. See [P0.83 decision and implementation](P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md) and [Product and Distribution Decisions](PRODUCT_AND_DISTRIBUTION_DECISIONS.md).

## P0.97 bitflags 1.3.2 archive and pinned source evidence (merged; human review open)

P0.97 captured the exact published crates.io archive for the `slint-tokio` `bitflags 1.3.2` queue row. The P1 / LEGACY_SEPARATOR_SOURCE_TEXT row remains OPEN with the original Cargo value `MIT/Apache-2.0`.

- The 23,021-byte archive SHA-256 `bef38d45163c2f1dde094a7dfd33ccf595c92905c8f8f4fdc18d06fb1037718a` matches the single Slint/Tokio Cargo.lock checksum exactly.
- The published `.cargo_vcs_info.json` pins `bitflags/bitflags@ed185cfb1c447c1b4bd6ac021c9ec3bb02c9e2f2` at repository root.
- All 36 original published archive files match the immutable upstream Git tree by byte size, SHA-256, and Git blob SHA-1. The two generated Cargo package metadata files are classified separately, accounting for all 38 archive members.
- `LICENSE-APACHE` SHA-256 is `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`; `LICENSE-MIT` SHA-256 is `6485b8ed310d3f0340bf1ad1f47645069ce4069dcc6bb46c7d5c6faf41de1fdb`. Both match the pinned Git tree.
- Exact PR-head Windows evidence workflow [51547541298](https://github.com/armanpreet-singh/meowCord/actions/runs/51547541298) passed and uploaded artifact [17752241847](https://github.com/armanpreet-singh/meowCord/actions/runs/51547541298/artifacts/17752241847). PR [#134](https://github.com/armanpreet-singh/meowCord/pull/134) merged as `18e041f34dd6509ba82bacc59164f82c5a311180`.

Preserve the raw Cargo expression `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`. No SPDX `OR`/`AND` inference, legal conclusion, license selection or redistribution permission is made by this engineering evidence. See `docs/P0-97_BITFLAGS_1_3_2_LICENSE_SOURCE_EVIDENCE.md`.

## P0.98 filetime 0.2.30 archive/source evidence merged (human license review open)

The selected `slint-tokio / filetime 0.2.30` P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN record has complete archive and pinned-source evidence. PR [#136](https://github.com/armanpreet-singh/meowCord/pull/136) merged to `main` on 2026-12-24 15:51:25 UTC as `011b1fd6f6fc3631fac3ea4d1eccecb9a1ed4dc1`. Its exact PR-head P0.98 workflow [51552117626](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117626), LiveKit Windows MSVC workflow [51552117878](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117878), and MergeGuard [51552117647](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117647) all passed on final head `218c2b6f741bc6e2a01f64aff813e20b6a793c0a`. Exact-head artifact [17754301124](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117626/artifacts/17754301124), 78,828 bytes, SHA-256 `3c2c1cba79d36fa1f4a8e426116cd1c5890f5f8718b4af8653acfee74d1b8e4b`, was independently downloaded, matched GitHub's digest and passed ZIP integrity. The evidence records provenance only and does not change the package-review disposition or constitute license approval.

- Inventory source: post-merge run [51544788270](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270), artifact [17751267237](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270/artifacts/17751267237). The ZIP contains 839 package-review records, all OPEN. Priority counts: 45 P1, 88 P2, 706 P3.
- Queue classification: P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN; original Cargo expression `MIT/Apache-2.0`; two captured package-local candidate files. Inventory SHA-256 values: `LICENSE-APACHE` `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`; `LICENSE-MIT` `378f5840b258e2779c39418f3f2d7b2ba96f1c7917dd6be0713f88305dbda397`.
- The mainline Slint/Tokio Cargo.lock blob `516bcf2eace9e3a4c008f18154aa97d11b03534b` is identical to the inventory checkpoint. The `filetime 0.2.30` lock checksum is `e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7`.
- The package appears in the `x86_64-pc-windows-msvc` native-build footprint with a custom-build signal. Its upstream tag `0.2.30` resolves to commit `13bf4e976d2488444a9c0245fe05bf177126cb28` in `alexcrichton/filetime`; GitHub reports the commit unsigned. The pinned manifest preserves `MIT/Apache-2.0`; the tagged README says the project is licensed under either Apache 2.0 or MIT at the user's option. The upstream `build.rs` reads the rustc version and conditionally emits `rust_199`; the signal does not establish a native link or binary payload.
- Captured crates.io archive: 17,688 bytes; archive SHA-256 `e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7`, exactly equal to the Slint/Tokio Cargo.lock checksum. The published archive contains 20 members.
- Source crosswalk: 17/17 original published files match the immutable upstream Git tree by byte size, SHA-256 and Git blob SHA-1; three Cargo-generated metadata files are classified separately. Cargo VCS metadata pins the root package to the release tag commit.
- Both published license candidates match pinned source exactly. LICENSE-APACHE SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`; LICENSE-MIT SHA-256 `378f5840b258e2779c39418f3f2d7b2ba96f1c7917dd6be0713f88305dbda397`.
- Published/pinned build.rs SHA-256 `05d8ed648915ea7705859e95bd692d0083b80163e3c89cd24e5f69b1a30955ff`. It probes the rustc version and emits a cfg for rustc 1.99+. No cargo:rustc-link-lib, cargo:rustc-link-search, cc::Build or cmake::Config directive was observed in this file. This static finding does not replace native-linker or executable analysis.
- Branch-push workflow [51550793832](https://github.com/armanpreet-singh/meowCord/actions/runs/51550793832) passed and uploaded artifact [17752444550](https://github.com/armanpreet-singh/meowCord/actions/runs/51550793832/artifacts/17752444550), 78,816 bytes, SHA-256 `33d7613fac29c886fa8ade79ef60739e5b9389ea8c276df4407658a9e3b2febd`. The downloaded artifact matched the GitHub digest and passed ZIP integrity verification.
- Exact PR-head P0.98 run [51552117626](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117626), LiveKit Windows MSVC run [51552117878](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117878), and MergeGuard run [51552117647](https://github.com/armanpreet-singh/meowCord/actions/runs/51552117647) all passed on final head `218c2b6f741bc6e2a01f64aff813e20b6a793c0a`; PR #136 is merged as `011b1fd6f6fc3631fac3ea4d1eccecb9a1ed4dc1`.
- Post-merge inventory check: run [51618743044](https://github.com/armanpreet-singh/meowCord/actions/runs/51618743044) on main merge commit `011b1fd6f6fc3631fac3ea4d1eccecb9a1ed4dc1` completed with conclusion `failure`, but the Actions API reports zero jobs and there is no artifact. It is not a valid refreshed inventory snapshot. Last usable queue baseline remains artifact [17751267237](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270/artifacts/17751267237): 839 package-review rows, all OPEN (45 P1, 88 P2, 706 P3).

**Checkpoint note at the time of the P0.98 merge (superseded by P0.99):** Main push run [51618743044](https://github.com/armanpreet-singh/meowCord/actions/runs/51618743044) produced zero jobs and no artifact. The root cause was that `.github/workflows/dependency-license-inventory.yml` exceeded GitHub Actions' 500 KB workflow-file limit. PR [#138](https://github.com/armanpreet-singh/meowCord/pull/138) moved the 480-line PowerShell syntax-check block to a standalone script and reduced the workflow below the platform limit. That PR also replaced a second raw-content HTTP fetch with byte extraction from the already-fetched immutable Git object store, retaining Git blob SHA-1 and file SHA-256 checks after repeated upstream 503 responses. The subsequent inventory run [51722439166](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166), artifact [17824196328](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166/artifacts/17824196328), passed the full 293-step workflow and produced the refreshed 839-row OPEN queue.

## P0.99 minimal-lexical 0.2.1 archive/source evidence merged (human license review open)

P0.99 captures the exact published crates.io archive and immutable upstream source for `slint-tokio / minimal-lexical 0.2.1`. PR [#139](https://github.com/armanpreet-singh/meowCord/pull/139) merged on 2026-12-25 04:30:12 UTC as `5e399006821bfe62b30db1c678ab6bbeb9bbc1ed`.

- The target remains P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. Preserve the original Cargo expression `MIT/Apache-2.0` and interpretation `UNRESOLVED_LEGACY_SLASH`.
- The single Slint/Tokio Cargo.lock checksum is `68354c5c6bd36d73ff3feceb05efa59b6acb7626617f4962be322a825e61f79a`. The exact published `minimal-lexical-0.2.1.crate` is 94,841 bytes and has the same SHA-256.
- The archive contains 57 members. Embedded `.cargo_vcs_info.json` pins the repository-root package to `Alexhuszagh/minimal-lexical@e997c46656ebe83e696b866bd954da1fa3f64eef`, matching upstream tag `v0.2.1`.
- All 55 original published files match the immutable Git tree by byte size, SHA-256 and Git blob SHA-1. Two generated Cargo metadata files are classified separately; no source mismatches were found.
- The three package-local candidates are preserved and match pinned source: `LICENSE-APACHE` SHA-256 `8173d5c29b4f956d532781d2b86e4e30f83e6b7878dce18c919451d6ba707c90`; `LICENSE-MIT` SHA-256 `23f18e03dc49df91622fe2a76176497404e46ced8a715d9d2b67a7446571cca3`; `LICENSE.md` SHA-256 `dbe1fff0fb1314b6af94f161511406275cf01c5a32441fbf24528a57a051d599`.
- `LICENSE.md` contains a scoped BSD 3-Clause notice for Go-derived `src/bellerophon.rs` code, based on `golang/go@b10849fbb97a2244c086991b4623ae9f32c212d0/src/strconv/extfloat.go`, and identifies that code as used when the `compact` feature is enabled. Preserve the complete notice and treat it as scoped third-party notice evidence, not a package-wide license conclusion.
- No `build.rs` is present in the published archive. The fresh queue also records no native-build signal; neither finding is a complete transitive native-link/runtime audit.
- Exact-head Windows workflow [51724528628](https://github.com/armanpreet-singh/meowCord/actions/runs/51724528628) passed. Exact-head artifact [17824652115](https://github.com/armanpreet-singh/meowCord/actions/runs/51724528628/artifacts/17824652115), 365,244 bytes, SHA-256 `1154ac906e747b5bff248f8af78ec5cfe810545d096e46dbc25f9db978d699b4`, was independently downloaded, matched GitHub's digest and passed ZIP integrity.
- The inventory source is run [51722439166](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166), artifact [17824196328](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166/artifacts/17824196328), 18,701,966 bytes, SHA-256 `106e6446118ccc528e85251796a3e838d38bcec8624b959756620f0f0f83ceb7`. Its queue contains 839 OPEN rows (45 P1, 88 P2, 706 P3).

Keep the `minimal-lexical` P1 row OPEN pending separate human review. No SPDX rewrite, package-wide license interpretation, compatibility approval or redistribution clearance is made. No Cargo manifest, Cargo.lock, dependency version or runtime source was changed.

**Next selected evidence target:** `slint-tokio / cexpr 0.6.0`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN, raw Cargo expression `Apache-2.0/MIT`, two package-local license candidates and no native-build signal. Its Cargo.lock checksum is `6fac387a98bb7c37292057cffc56d62ecb629900026402633ae9160df93a8766`. Preserve this raw string; the slash remains unresolved.


## Mainline Dependency License Inventory Skia API failure resolved

The latest failure on main before PR #141 was run [51727096870](https://github.com/armanpreet-singh/meowCord/actions/runs/51727096870), on commit `85310f68eb0b6786f82ec0585486d51f882f9cf0`. The 293-step inventory failed at Skia 0.157.0 step 283 because `Export-Skia157UpstreamSourceEvidence.ps1` queried the public GitHub Releases REST endpoint for the separate `rust-skia/skia-binaries` repository without authentication. GitHub returned an API rate-limit response. This was not a Rust build failure. The partial artifact from that failed run is not a valid fresh inventory.

PR [#141](https://github.com/armanpreet-singh/meowCord/pull/141), merged as `21a3663ca30a28973b902609c3f2db88413c3d1e`, removed the REST request from CI and added a versioned snapshot at `scripts/windows/data/skia-binaries-release-0.157.0.json`. The snapshot captures release `0.157.0` from `rust-skia/skia-binaries`: 152 total assets and the complete 15-entry Windows x64 MSVC asset subset. The tests validate every entry's filename, size, SHA-256 digest and release URL, along with the selected candidate's exact 10,163,094-byte size and SHA-256. They also verify that no static-key asset occurs in the complete Windows subset and that no cross-repository REST call remains in the exporter.

The first snapshot-backed PR run exposed a malformed PowerShell regex assertion in `Test-Skia157EvidenceScripts.ps1`. That file was rebuilt cleanly with parser validation and snapshot completeness checks, and the final exact-head run passed:
- PR-head Dependency License Inventory [51751170681](https://github.com/armanpreet-singh/meowCord/actions/runs/51751170681), 294/294 reported steps, success.
- PR-head workflow syntax check [51751170768](https://github.com/armanpreet-singh/meowCord/actions/runs/51751170768), success.
- PR #141 merged to main as `21a3663ca30a28973b902609c3f2db88413c3d1e`.

The decisive post-merge main push run [51751939933](https://github.com/armanpreet-singh/meowCord/actions/runs/51751939933) also passed **294/294 steps** on the merge commit. In particular, Skia step 283 passed on main, followed by `from_variants`, SPDX expression validation, captured source-license verification, native-build footprint verification, package queue generation, queue tests and artifact upload.

Mainline inventory artifact [17835721142](https://github.com/armanpreet-singh/meowCord/actions/runs/51751939933/artifacts/17835721142) is 18,687,688 bytes with SHA-256 `ec52ddb0816520e7b8e9bea6d47290ab3a7a0f225db3db4f874e8e42c8d99f3f`. It was independently downloaded; the local digest matched GitHub's artifact digest and ZIP integrity validation passed. The package review queue has 839 OPEN rows: 45 P1, 88 P2 and 706 P3. All human license-review rows remain OPEN; this CI fix changes no package license disposition.

The release snapshot is metadata only. It records all 15 Windows x64 MSVC assets from the 152-asset release, the selected candidate's exact digest/size, and no static-key entry in that complete Windows subset. No Skia release binary bytes were downloaded. The existing source/native-build evidence remains separate from any renderer activation or distribution decision.

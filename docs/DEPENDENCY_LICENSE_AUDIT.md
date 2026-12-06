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

The `Dependency license inventory` workflow runs on pull requests and pushes that change either PoC manifest or lockfile, the inventory script, its audit documentation, or the workflow itself. It uploads the report, CSV files, candidate source files, exact lockfile snapshots and diagnostics as a short-lived Actions artifact.

CI also verifies that each evidence CSV row points to a copied file inside the artifact directory and that the copied file's SHA-256 matches the recorded source hash. A second CI check validates the native build/link metadata inventory.

## What the inventory records

The package CSV records package name, version, source, declared Cargo `license` expression, optional `license_file` path, whether that declared file exists, the inventory classification, and candidate evidence-file references.

The source-evidence collector captures:
- Existing in-package paths explicitly declared through Cargo's `license_file` field.
- Common package-root license and notice filenames: `LICENSE`, `LICENCE`, `COPYING`, `COPYRIGHT`, `NOTICE`, and `UNLICENSE`, including suffixed variants such as `LICENSE-MIT`, `LICENSE-APACHE` and `NOTICE.txt`.

The collector stores copies under `license-files/<project>/<package-version-id>/`. The `dependency-license-evidence-files.csv` file records the package ID, evidence origin, source-relative path, artifact path, byte count and SHA-256. Repeated references to the same file for one package are recorded once. Paths outside the resolved package directory are not copied.

These are candidate files only. A package can contain license material under other names or in subdirectories, and a package's metadata or source archive can omit relevant notices. A captured file is not proof of completeness, legal authority, or license compatibility. Review the exact package source, bundled native/WebRTC components, generated binaries, attribution and notice obligations separately.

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

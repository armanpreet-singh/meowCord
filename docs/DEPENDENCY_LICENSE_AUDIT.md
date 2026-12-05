# Dependency license inventory procedure

The repository contains two isolated binary proof-of-concepts, each with its own Cargo manifest. This procedure inventories the resolved dependency graph for both projects without choosing a license on the project owner's behalf.

## Run locally

From the repository root in PowerShell:

```powershell
pwsh -NoProfile -File scripts/windows/Export-DependencyLicenseInventory.ps1
```

Windows PowerShell 5.1 is also supported:

```powershell
powershell.exe -NoProfile -File scripts/windows/Export-DependencyLicenseInventory.ps1
```

The script resolves all features for each PoC using `cargo metadata --all-features --locked`. Both PoCs now have committed `Cargo.lock` files at `poc/slint-tokio-windows/Cargo.lock` and `poc/livekit-windows/Cargo.lock`. The inventory copies and hashes those exact files without modifying them. For a new PoC that does not yet have a lockfile, the script can still generate a temporary lockfile, snapshot it into the output directory, and remove it from the working tree.

By default, the Markdown report, CSV package list, lockfile snapshots and Cargo diagnostics are saved to a timestamped folder under the operating system's temporary directory. Supply `-OutputDirectory` to choose another folder.

## Continuous integration

The `Dependency license inventory` workflow runs on pull requests and pushes that change either PoC manifest, the inventory script, or the audit documentation. It uploads the generated report, CSV, lockfile snapshots and diagnostics as a short-lived Actions artifact.

## What the report means

The report records package name, version, source, declared Cargo `license` expression, optional `license_file` path, whether that file exists in the resolved source tree, and the exact lockfile SHA-256 used for resolution.

Statuses are evidence labels, not approval:

- `SPDX_DECLARED_UNVALIDATED`: Cargo declares a license expression. The script does not validate its SPDX syntax or compatibility.
- `LICENSE_FILE_PRESENT_REVIEW_REQUIRED`: no expression is declared, but the declared file exists and must be inspected manually.
- `LICENSE_FILE_MISSING`: Cargo declares a license file path that could not be found.
- `LICENSE_UNDECLARED`: neither a license expression nor a license file is declared.

The report is not a legal opinion and does not determine whether the project's dependencies are compatible with a selected distribution license. Review the actual license texts, bundled native/WebRTC components, copyright notices and attribution obligations.

## Decisions still required

The project owner must select the intended Slint licensing route before distributing binaries. The initial choices and links are recorded in `docs/architecture/TECHNOLOGY_EVALUATION.md`. Do not assume that a green inventory workflow resolves that decision.

The committed lockfiles are the dependency-resolution source of truth for CI and local PoC builds. All Windows validation workflows and documented local build commands use `--locked` so Cargo fails instead of silently changing the resolved graph. Review lockfile updates as explicit dependency changes.

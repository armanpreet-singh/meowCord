[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-bitflags-1.3.2-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOutput = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOutput = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-Bitflags132ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOutput
if ($LASTEXITCODE -ne 0) { throw "bitflags 1.3.2 archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-Bitflags132SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOutput -OutputDirectory $sourceOutput
if ($LASTEXITCODE -ne 0) { throw "bitflags 1.3.2 source exporter failed." }
$archive = @(Import-Csv (Join-Path $archiveOutput "bitflags-crate-archive.csv"))
$lockRows = @(Import-Csv (Join-Path $archiveOutput "bitflags-lock-verification.csv"))
$crosswalk = @(Import-Csv (Join-Path $sourceOutput "bitflags-source-crosswalk.csv"))
$matchedRows = @($crosswalk | Where-Object Result -ceq "True")
$generatedRows = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$licenseRows = @($matchedRows | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") })
if ($archive.Count -ne 1 -or $archive[0].Package -cne "bitflags" -or $archive[0].Version -cne "1.3.2" -or
    $archive[0].CargoLockSha256 -cne "bef38d45163c2f1dde094a7dfd33ccf595c92905c8f8f4fdc18d06fb1037718a" -or
    $archive[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive[0].VcsCommit -cne "ed185cfb1c447c1b4bd6ac021c9ec3bb02c9e2f2" -or
    $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio" -or
    $matchedRows.Count -eq 0 -or $matchedRows.Count -ne ($crosswalk.Count - $generatedRows.Count) -or
    $licenseRows.Count -ne 2) {
    throw "Final bitflags 1.3.2 archive/source assertions failed."
}
$summary = @(
    "# P0.97 bitflags 1.3.2 Evidence Summary",
    "",
    "- Exact crates.io archive SHA-256 matches the single Slint/Tokio Cargo.lock package record.",
    "- Published Cargo.toml and Cargo.toml.orig preserve package name, version, repository and raw license value.",
    "- Cargo VCS metadata pins the immutable upstream 1.3.2 release commit at repository root.",
    "- Every original published archive member matches the pinned Git tree by byte size, SHA-256 and Git blob SHA-1; generated Cargo metadata is classified separately.",
    "- LICENSE-APACHE and LICENSE-MIT are captured from the published archive and match the pinned source.",
    "- Preserve MIT/Apache-2.0 as UNRESOLVED_LEGACY_SLASH; no SPDX operator, license choice or compatibility result is inferred.",
    "- The P1 package-review queue row remains OPEN pending human review."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "bitflags-1.3.2-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.97 bitflags 1.3.2 archive and pinned-source evidence is internally consistent."

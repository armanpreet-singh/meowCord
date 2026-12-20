[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-unicode_vo-0.1.0-"+(Get-Date -Format "yyyyMMdd-HHmmss")) }
$OutputRoot=[System.IO.Path]::GetFullPath($OutputRoot)
$archiveOutput=Join-Path $OutputRoot "crate-archive-evidence"
$sourceOutput=Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-UnicodeVo010ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOutput
if ($LASTEXITCODE -ne 0) { throw "unicode-vo 0.1.0 archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-UnicodeVo010SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOutput -OutputDirectory $sourceOutput
if ($LASTEXITCODE -ne 0) { throw "unicode-vo 0.1.0 source exporter failed." }
$archive=Import-Csv (Join-Path $archiveOutput "unicode_vo-crate-archive.csv")
$lockRows=@(Import-Csv (Join-Path $archiveOutput "unicode_vo-lock-verification.csv"))
$crosswalk=@(Import-Csv (Join-Path $sourceOutput "unicode_vo-source-crosswalk.csv"))
$matchedRows=@($crosswalk | Where-Object Result -ceq "True")
$generatedRows=@($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$licenseRows=@($matchedRows | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") })
if ($archive.Package -cne "unicode-vo" -or $archive.Version -cne "0.1.0" -or
    $archive.CargoLockSha256 -cne "b1d386ff53b415b7fe27b50bb44679e2cc4660272694b7b6f3326d8480823a94" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or $archive.SourceRepository -cne "RazrFalcon/unicode-vo" -or
    $archive.CargoVcsMetadataPresent -cne "True" -or $archive.LicenseNoticeCandidateCount -ne "2" -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio" -or
    $matchedRows.Count -eq 0 -or $matchedRows.Count -ne ($crosswalk.Count-$generatedRows.Count) -or $licenseRows.Count -ne 2) {
    throw "Final unicode-vo 0.1.0 archive/source and lockfile assertions failed."
}
$summary=@(
    "# P0.94 unicode-vo 0.1.0 Evidence Summary","",
    "- One exact crates.io archive SHA-256 matches the Slint/Tokio Windows Cargo.lock record.",
    "- Cargo VCS metadata pins the package to an immutable upstream commit in RazrFalcon/unicode-vo.",
    "- Every non-generated published package member matches the pinned Git tree by byte size, SHA-256 and Git blob SHA-1.",
    "- LICENSE-APACHE and LICENSE-MIT are preserved and crosswalked to pinned source.",
    "- The pinned upstream README states Apache-2.0 or MIT is available at the recipient's option.",
    "- Raw Cargo metadata MIT/Apache-2.0 remains UNRESOLVED_LEGACY_SLASH; no SPDX normalization is performed.",
    "- The P1 package-review row remains OPEN pending human review; no license or redistribution approval is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "unicode_vo-0.1.0-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.94 unicode-vo 0.1.0 archive/source evidence verified for the Slint/Tokio Windows PoC."

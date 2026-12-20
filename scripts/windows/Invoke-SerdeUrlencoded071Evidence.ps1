[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-serde_urlencoded-0.7.1-"+(Get-Date -Format "yyyyMMdd-HHmmss")) }
$OutputRoot=[System.IO.Path]::GetFullPath($OutputRoot)
$archiveOutput=Join-Path $OutputRoot "crate-archive-evidence"
$sourceOutput=Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-SerdeUrlencoded071ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOutput
if ($LASTEXITCODE -ne 0) { throw "serde_urlencoded 0.7.1 archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-SerdeUrlencoded071SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOutput -OutputDirectory $sourceOutput
if ($LASTEXITCODE -ne 0) { throw "serde_urlencoded 0.7.1 source exporter failed." }
$archive=Import-Csv (Join-Path $archiveOutput "serde_urlencoded-crate-archive.csv")
$lockRows=@(Import-Csv (Join-Path $archiveOutput "serde_urlencoded-lock-verification.csv"))
$crosswalk=@(Import-Csv (Join-Path $sourceOutput "serde_urlencoded-source-crosswalk.csv"))
$matchedRows=@($crosswalk | Where-Object Result -ceq "True")
$generatedRows=@($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$licenseRows=@($matchedRows | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") })
if ($archive.Package -cne "serde_urlencoded" -or $archive.Version -cne "0.7.1" -or
    $archive.CargoLockSha256 -cne "d3491c14715ca2294c4d6a88f15e84739788c1d030eed8c110436aafdaa2f3fd" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or $archive.SourceRepository -cne "nox/serde_urlencoded" -or
    $archive.CargoVcsMetadataPresent -cne "True" -or $archive.LicenseNoticeCandidateCount -ne "2" -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "livekit-windows" -or
    $matchedRows.Count -eq 0 -or $matchedRows.Count -ne ($crosswalk.Count-$generatedRows.Count) -or $licenseRows.Count -ne 2) {
    throw "Final serde_urlencoded 0.7.1 archive/source and lockfile assertions failed."
}
$summary=@(
    "# P0.93 serde_urlencoded 0.7.1 Evidence Summary","",
    "- One exact crates.io archive SHA-256 matches the LiveKit Windows Cargo.lock record.",
    "- Cargo VCS metadata pins the package to an immutable upstream commit in nox/serde_urlencoded.",
    "- Every non-generated published package member matches the pinned Git tree by byte size, SHA-256 and Git blob SHA-1.",
    "- LICENSE-APACHE and LICENSE-MIT are preserved and crosswalked to pinned source.",
    "- The pinned upstream README states Apache-2.0 or MIT is available at the recipient's option.",
    "- Raw Cargo metadata MIT/Apache-2.0 remains UNRESOLVED_LEGACY_SLASH; no SPDX normalization is performed.",
    "- The P1 package-review row remains OPEN pending human review; no license or redistribution approval is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "serde_urlencoded-0.7.1-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.93 serde_urlencoded 0.7.1 archive/source evidence verified for the LiveKit Windows PoC."

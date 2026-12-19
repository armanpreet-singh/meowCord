[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$AdditionalCargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-walkdir-2.5.1-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOutput = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOutput = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null

& (Join-Path $PSScriptRoot "Export-WalkDir251ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -AdditionalCargoLockPath $AdditionalCargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOutput
if ($LASTEXITCODE -ne 0) { throw "walkdir 2.5.1 archive exporter failed." }

& (Join-Path $PSScriptRoot "Export-WalkDir251SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOutput -OutputDirectory $sourceOutput
if ($LASTEXITCODE -ne 0) { throw "walkdir 2.5.1 source exporter failed." }

$archive = Import-Csv (Join-Path $archiveOutput "walkdir-crate-archive.csv")
$lockRows = @(Import-Csv (Join-Path $archiveOutput "walkdir-lock-verification.csv"))
$crosswalk = @(Import-Csv (Join-Path $sourceOutput "walkdir-source-crosswalk.csv"))
$matchedRows = @($crosswalk | Where-Object Result -ceq "True")
$generatedRows = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$licenseRows = @($matchedRows | Where-Object { $_.ArchivePath -in @("COPYING","LICENSE-MIT","UNLICENSE") })
$projects = @($lockRows | Select-Object -ExpandProperty Project | Sort-Object)

if ($archive.Package -cne "walkdir" -or
    $archive.Version -cne "2.5.1" -or
    $archive.CargoLockSha256 -cne "b42e295b7452c4604982280d8586001fcad9b8b201cac67bca9771e7a7475403" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseNoticeCandidateCount -ne "3" -or
    $archive.LicenseNoticeCandidatePaths -cne "COPYING;LICENSE-MIT;UNLICENSE" -or
    $archive.LicenseExpressionOriginal -cne "Unlicense/MIT" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive.Repository -cne "https://github.com/BurntSushi/walkdir" -or
    $archive.SourceRepository -cne "BurntSushi/walkdir" -or
    $archive.VerifiedCargoLockProjects -cne "livekit-windows;slint-tokio" -or
    $archive.CargoVcsMetadataPresent -cne "True" -or
    $archive.VcsCommit -cne "c00aa730c3e58ebe9677052c5f123f80d53fc9ff" -or
    -not [string]::IsNullOrWhiteSpace([string]$archive.VcsPathInRepository) -or
    $lockRows.Count -ne 2 -or
    ($projects -join ";") -cne "livekit-windows;slint-tokio" -or
    @($lockRows | Where-Object { $_.CargoLockSha256 -cne $archive.CargoLockSha256 -or $_.ArchiveChecksumMatchesCargoLock -cne "True" }).Count -ne 0 -or
    $matchedRows.Count -eq 0 -or
    $matchedRows.Count -ne ($crosswalk.Count - $generatedRows.Count) -or
    $licenseRows.Count -ne 3) {
    throw "Final walkdir 2.5.1 archive/source and dual-lock assertions failed."
}

$summary = @(
    "# P0.91 walkdir 2.5.1 Evidence Summary",
    "",
    "- One exact crates.io archive SHA-256 matches both the LiveKit and Slint Windows Cargo.lock files.",
    "- Both project lockfiles are recorded independently in the lock verification manifest.",
    "- Cargo VCS metadata is present and pins the signed upstream 2.5.1 tag commit; the package path is repository root.",
    "- Every original published package member matches the pinned Git tree by byte size, SHA-256 and Git blob SHA-1; generated Cargo metadata is classified separately.",
    "- COPYING, LICENSE-MIT and UNLICENSE are preserved and match pinned source.",
    "- The pinned README and COPYING state that MIT or Unlicense is available at the recipient's option.",
    "- Original Cargo metadata Unlicense/MIT remains UNRESOLVED_LEGACY_SLASH; no automatic SPDX normalization is performed.",
    "- Both P1 package-review rows remain OPEN pending human review; no license or redistribution approval is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "walkdir-2.5.1-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.91 walkdir 2.5.1 archive/source evidence verified for both Windows PoCs."

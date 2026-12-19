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
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-version_check-0.9.5-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOutput = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOutput = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null

& (Join-Path $PSScriptRoot "Export-VersionCheck095ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -AdditionalCargoLockPath $AdditionalCargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOutput
if ($LASTEXITCODE -ne 0) { throw "version_check 0.9.5 archive exporter failed." }

& (Join-Path $PSScriptRoot "Export-VersionCheck095SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOutput -OutputDirectory $sourceOutput
if ($LASTEXITCODE -ne 0) { throw "version_check 0.9.5 source exporter failed." }

$archive = Import-Csv (Join-Path $archiveOutput "version_check-crate-archive.csv")
$lockRows = @(Import-Csv (Join-Path $archiveOutput "version_check-lock-verification.csv"))
$crosswalk = @(Import-Csv (Join-Path $sourceOutput "version_check-source-crosswalk.csv"))
$matchedRows = @($crosswalk | Where-Object Result -ceq "True")
$generatedRows = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$licenseRows = @($matchedRows | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") })
$projects = @($lockRows | Select-Object -ExpandProperty Project | Sort-Object)

if ($archive.Package -cne "version_check" -or
    $archive.Version -cne "0.9.5" -or
    $archive.CargoLockSha256 -cne "0b928f33d975fc6ad9f86c8f283853ad26bdd5b10b7f1542aa2fa15e2289105a" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseNoticeCandidateCount -ne "2" -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive.Repository -cne "https://github.com/SergioBenitez/version_check" -or
    $archive.SourceRepository -cne "SergioBenitez/version_check" -or
    $archive.VerifiedCargoLockProjects -cne "livekit-windows;slint-tokio" -or
    $archive.CargoVcsMetadataPresent -cne "True" -or
    $archive.VcsCommit -cne "d77ef9f27cc336719b2d839d09ee6635dd22f758" -or
    $archive.SourceTag -cne "v0.9.5" -or
    $archive.SourceTagObjectType -cne "commit" -or
    $archive.SourceTagCommitSignatureStatus -cne "UNSIGNED" -or
    $archive.ArchiveMemberCount -ne "13" -or
    -not [string]::IsNullOrWhiteSpace([string]$archive.VcsPathInRepository) -or
    $lockRows.Count -ne 2 -or
    ($projects -join ";") -cne "livekit-windows;slint-tokio" -or
    @($lockRows | Where-Object { $_.CargoLockSha256 -cne $archive.CargoLockSha256 -or $_.ArchiveChecksumMatchesCargoLock -cne "True" }).Count -ne 0 -or
    $matchedRows.Count -eq 0 -or
    $matchedRows.Count -ne ($crosswalk.Count - $generatedRows.Count) -or
    $licenseRows.Count -ne 2) {
    throw "Final version_check 0.9.5 archive/source and dual-lock assertions failed."
}

$summary = @(
    "# P0.92 version_check 0.9.5 Evidence Summary",
    "",
    "- One exact crates.io archive SHA-256 matches both the LiveKit and Slint Windows Cargo.lock files.",
    "- Both project lockfiles are recorded independently in the lock verification manifest.",
    "- Cargo VCS metadata pins the v0.9.5 lightweight tag ref to the unsigned upstream commit; the package path is repository root.",
    "- Every original published package member matches the pinned Git tree by byte size, SHA-256 and Git blob SHA-1; generated Cargo metadata is classified separately.",
    "- LICENSE-APACHE and LICENSE-MIT are preserved and match pinned source.",
    "- The upstream v0.9.5 tag resolves to an unsigned commit. The pinned README states that Apache-2.0 or MIT is available at the recipient's option.",
    "- Original Cargo metadata MIT/Apache-2.0 remains UNRESOLVED_LEGACY_SLASH; no automatic SPDX normalization is performed.",
    "- Both P1 package-review rows remain OPEN pending human review; no license or redistribution approval is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "version_check-0.9.5-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.92 version_check 0.9.5 archive/source evidence verified for both Windows PoCs."

[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-ident_case-1.0.1-"+(Get-Date -Format "yyyyMMdd-HHmmss")) }
$OutputRoot=[System.IO.Path]::GetFullPath($OutputRoot)
$archiveOutput=Join-Path $OutputRoot "crate-archive-evidence"
$sourceOutput=Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-IdentCase101ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOutput
if ($LASTEXITCODE -ne 0) { throw "ident_case 1.0.1 archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-IdentCase101SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOutput -OutputDirectory $sourceOutput
if ($LASTEXITCODE -ne 0) { throw "ident_case 1.0.1 source exporter failed." }
$archive=Import-Csv (Join-Path $archiveOutput "ident_case-crate-archive.csv")
$lockRows=@(Import-Csv (Join-Path $archiveOutput "ident_case-lock-verification.csv"))
$crosswalk=@(Import-Csv (Join-Path $sourceOutput "ident_case-source-crosswalk.csv"))
$matchedRows=@($crosswalk | Where-Object Result -ceq "True")
$generatedRows=@($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$licenseRows=@($matchedRows | Where-Object { $_.ArchivePath -ceq "LICENSE" })
if ($archive.Package -cne "ident_case" -or $archive.Version -cne "1.0.1" -or
    $archive.CargoLockSha256 -cne "b9e0384b61958566e926dc50660321d12159025e767c18e043daf26b70104c39" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or $archive.SourceRepository -cne "TedDriggs/ident_case" -or
    $archive.CargoVcsMetadataPresent -cne "True" -or $archive.LicenseNoticeCandidateCount -ne "1" -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE" -or
    $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "livekit-windows" -or
    $matchedRows.Count -eq 0 -or $matchedRows.Count -ne ($crosswalk.Count-$generatedRows.Count) -or $licenseRows.Count -ne 1) {
    throw "Final ident_case 1.0.1 archive/source and lockfile assertions failed."
}
$summary=@(
    "# P0.94 ident_case 1.0.1 Evidence Summary","",
    "- One exact crates.io archive SHA-256 matches the LiveKit Windows Cargo.lock record.",
    "- Cargo VCS metadata pins the package to an immutable upstream commit in TedDriggs/ident_case.",
    "- Every non-generated published package member matches the pinned Git tree by byte size, SHA-256 and Git blob SHA-1.",

    "- The single package-local LICENSE file is crosswalked to the immutable upstream Git tree.",
    "- Its text is preserved as source evidence without inferring the meaning of the legacy Cargo license separator.",
    "- Raw Cargo metadata MIT/Apache-2.0 remains UNRESOLVED_LEGACY_SLASH; no SPDX normalization is performed.",
    "- The P1 package-review row remains OPEN pending human review; no license or redistribution approval is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "ident_case-1.0.1-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.94 ident_case 1.0.1 archive/source evidence verified for the LiveKit Windows PoC."

[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-cgl-0.3.2-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null

& (Join-Path $PSScriptRoot "Export-Cgl032ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) { throw "cgl archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-Cgl032SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) { throw "cgl pinned source exporter failed." }

$archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveOut "cgl-crate-archive.csv"))
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOut "cgl-source-crosswalk.csv"))
$identity = @(Import-Csv -LiteralPath (Join-Path $sourceOut "cgl-source-identity.csv"))
$matched = @($crosswalk | Where-Object Result -ceq "True")
$generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$expectedCandidates = @("COPYING","LICENSE-APACHE","LICENSE-MIT")
if ($archiveRows.Count -ne 1 -or
    $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archiveRows[0].LicenseExpressionOriginal -cne "MIT / Apache-2.0" -or
    $archiveRows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archiveRows[0].LicenseNoticeCandidateCount -ne "3" -or
    $archiveRows[0].LicenseNoticeCandidatePaths -cne "COPYING;LICENSE-APACHE;LICENSE-MIT" -or
    $archiveRows[0].NormalDependencies -cne "libc" -or
    $identity.Count -ne 1 -or
    [string]::IsNullOrWhiteSpace([string]$identity[0].Commit) -or
    $matched.Count -eq 0 -or
    $matched.Count -ne ($crosswalk.Count - $generated.Count)) {
    throw "Final cgl archive/source evidence assertions failed."
}
foreach ($candidate in $expectedCandidates) {
    if (@($crosswalk | Where-Object { $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" }).Count -ne 1) {
        throw "Expected exactly one verified source match for package candidate $candidate."
    }
}
$summary = @(
    "# P0.101 cgl 0.3.2 Evidence Summary",
    "",
    "- Exact crates.io archive SHA-256 matches the unique Slint/Tokio Cargo.lock row.",
    "- Every original published package file is crosswalked to the immutable upstream Git commit by size, SHA-256 and Git blob SHA-1.",
    "- Package-local COPYING, LICENSE-APACHE and LICENSE-MIT candidates are separately captured and hash-verified.",
    "- Original Cargo license expression remains MIT / Apache-2.0; interpretation remains unresolved legacy slash.",
    "- Source identity is derived from the published Cargo VCS commit when available; otherwise a version-tag candidate is accepted only after complete source crosswalk.",
    "- The package's normal libc dependency is recorded separately from package-level license metadata.",
    "- No build.rs is present in the captured package archive when BuildScriptPresent is False; the queue records no native-build signal.",
    "- The package review row remains OPEN pending human review; no license approval or redistribution conclusion is made."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "cgl-0.3.2-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.101 cgl 0.3.2 archive, source crosswalk and three license/notice candidate evidence are internally consistent."

[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-minimal-lexical-0.2.1-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-MinimalLexical021ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) { throw "minimal-lexical archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-MinimalLexical021SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) { throw "minimal-lexical pinned source exporter failed." }
$archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveOut "minimal-lexical-crate-archive.csv"))
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOut "minimal-lexical-source-crosswalk.csv"))
$notice = @(Import-Csv -LiteralPath (Join-Path $sourceOut "minimal-lexical-license-notice-scope.csv"))
$matched = @($crosswalk | Where-Object Result -ceq "True")
$generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
if ($archiveRows.Count -ne 1 -or
    $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archiveRows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archiveRows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archiveRows[0].LicenseNoticeCandidateCount -ne "3" -or
    $archiveRows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT;LICENSE.md" -or
    $matched.Count -eq 0 -or $matched.Count -ne ($crosswalk.Count - $generated.Count) -or
    $notice.Count -ne 1 -or $notice[0].Result -cne "RECORDED_FOR_HUMAN_REVIEW") {
    throw "Final minimal-lexical archive/source assertions failed."
}
$summary = @(
    "# P0.99 minimal-lexical 0.2.1 Evidence Summary",
    "",
    "- Exact crates.io archive SHA-256 matches the single Slint/Tokio Cargo.lock row.",
    "- Every original published package file is crosswalked to the immutable upstream v0.2.1 Git tree by size, SHA-256 and Git blob SHA-1.",
    "- Package-local candidates LICENSE-APACHE, LICENSE-MIT and LICENSE.md are separately captured and hash-verified.",
    "- Original Cargo license expression remains MIT/Apache-2.0; interpretation remains unresolved legacy slash.",
    "- LICENSE.md records BSD 3-Clause text for Go-derived src/bellerophon.rs code used if the compact feature is enabled.",
    "- The Go-derived notice is a scoped third-party source notice, not a package-wide license conclusion.",
    "- All package-review rows remain OPEN pending human review; no license approval or redistribution conclusion is made."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "minimal-lexical-0.2.1-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.99 minimal-lexical 0.2.1 archive, upstream source crosswalk and scoped notice evidence are internally consistent."

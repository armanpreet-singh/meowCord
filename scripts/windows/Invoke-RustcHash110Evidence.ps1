[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-rustc-hash-1.1.0-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-RustcHash110ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) { throw "rustc-hash archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-RustcHash110SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) { throw "rustc-hash pinned source exporter failed." }
$archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveOut "rustc-hash-crate-archive.csv"))
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOut "rustc-hash-source-crosswalk.csv"))
$identity = @(Import-Csv -LiteralPath (Join-Path $sourceOut "rustc-hash-source-identity.csv"))
$matched = @($crosswalk | Where-Object Result -ceq "True")
$generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
if ($archiveRows.Count -ne 1 -or
    $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archiveRows[0].LicenseExpressionOriginal -cne "Apache-2.0/MIT" -or
    $archiveRows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archiveRows[0].CargoVcsMetadataPresent -cne "True" -or
    $archiveRows[0].VcsCommit -cne "6fc9a706a9312ee801c7e77ca06c0782fa9eadef" -or
    $archiveRows[0].LicenseNoticeCandidateCount -ne "2" -or
    $archiveRows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $identity.Count -ne 1 -or $identity[0].SourceIdentityCommit -cne $archiveRows[0].VcsCommit -or
    $matched.Count -eq 0 -or $matched.Count -ne ($crosswalk.Count - $generated.Count)) {
    throw "Final rustc-hash archive/source evidence assertions failed."
}
$summary = @(
    "# P0.107 rustc-hash 1.1.0 Evidence Summary",
    "",
    "- Exact crates.io archive SHA-256 matches the unique Slint/Tokio Cargo.lock row.",
    "- Every original published package file is crosswalked to the Gitiles snapshot whose own .cargo_vcs_info.json repeats the embedded immutable upstream commit, by byte size, SHA-256 and Git blob SHA-1.",
    "- Package-local candidates LICENSE-APACHE and LICENSE-MIT are separately captured and hash-verified.",
    "- Original Cargo license expression remains Apache-2.0/MIT; interpretation remains unresolved legacy slash.",
    "- The published manifest declares the historical rust-lang-nursery repository URL. The Android Gitiles snapshot independently repeats the crate-embedded VCS commit, and each original package file is matched byte-for-byte and by Git blob SHA-1.",
    "- No license approval, SPDX operator or redistribution conclusion is made; the P1 human review row remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "rustc-hash-1.1.0-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.107 rustc-hash 1.1.0 archive, immutable source crosswalk and license candidate evidence are internally consistent."

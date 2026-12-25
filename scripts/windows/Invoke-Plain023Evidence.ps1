[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-plain-0.2.3-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-Plain023ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) { throw "plain archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-Plain023SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) { throw "plain pinned source exporter failed." }
$archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveOut "plain-crate-archive.csv"))
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOut "plain-source-crosswalk.csv"))
$identity = @(Import-Csv -LiteralPath (Join-Path $sourceOut "plain-source-identity.csv"))
$matched = @($crosswalk | Where-Object Result -ceq "True")
$generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
if ($archiveRows.Count -ne 1 -or
    $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archiveRows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archiveRows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archiveRows[0].LicenseNoticeCandidateCount -ne "2" -or
    $archiveRows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archiveRows[0].ReleaseTag -cne "v0.2.3" -or
    $archiveRows[0].ReleaseTagCommit -cne "af19e083bf302343f3801afff35da660593ba504" -or
    $archiveRows[0].CargoVcsMetadataPresent -cne "False" -or
    -not [string]::IsNullOrWhiteSpace([string]$archiveRows[0].VcsCommit) -or
    $identity.Count -ne 1 -or $identity[0].Commit -cne $archiveRows[0].ReleaseTagCommit -or
    $matched.Count -eq 0 -or $matched.Count -ne ($crosswalk.Count - $generated.Count)) {
    throw "Final plain archive/source evidence assertions failed."
}
$summary = @(
    "# P0.105 plain 0.2.3 Evidence Summary",
    "",
    "- Exact crates.io archive SHA-256 matches the unique Slint/Tokio Cargo.lock row.",
    "- Every original published package file is crosswalked to the immutable upstream v0.2.3 release-tag commit by byte size, SHA-256 and Git blob SHA-1.",
    "- Package-local candidates LICENSE-APACHE and LICENSE-MIT are separately captured and hash-verified.",
    "- Original Cargo license expression remains MIT/Apache-2.0; interpretation remains unresolved legacy slash.",
    "- The published archive contains no .cargo_vcs_info.json. Upstream identity is based on the v0.2.3 Git release tag and complete file-level crosswalk, not a mutable branch.",
    "- No build.rs is present in the inventory row; archive build-script presence is recorded independently.",
    "- All package-review rows remain OPEN pending human review; no license approval or redistribution conclusion is made."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "plain-0.2.3-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.105 plain 0.2.3 archive, immutable source crosswalk and license candidate evidence are internally consistent."

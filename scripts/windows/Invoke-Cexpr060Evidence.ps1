[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-cexpr-0.6.0-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-Cexpr060ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) { throw "cexpr archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-Cexpr060SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) { throw "cexpr pinned source exporter failed." }
$archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveOut "cexpr-crate-archive.csv"))
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOut "cexpr-source-crosswalk.csv"))
$identity = @(Import-Csv -LiteralPath (Join-Path $sourceOut "cexpr-source-identity.csv"))
$matched = @($crosswalk | Where-Object Result -ceq "True")
$generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
if ($archiveRows.Count -ne 1 -or
    $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archiveRows[0].LicenseExpressionOriginal -cne "Apache-2.0/MIT" -or
    $archiveRows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archiveRows[0].LicenseNoticeCandidateCount -ne "2" -or
    $archiveRows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archiveRows[0].CargoVcsMetadataPresent -cne "True" -or
    $archiveRows[0].SourceCommit -cne "c7ccdfbc37b508cfda1171ab4f89afaeb72e82f3" -or
    $archiveRows[0].BuildScriptPresent -cne "False" -or
    $identity.Count -ne 1 -or $identity[0].Commit -cne $archiveRows[0].SourceCommit -or
    $matched.Count -eq 0 -or $matched.Count -ne ($crosswalk.Count - $generated.Count)) {
    throw "Final cexpr archive/source evidence assertions failed."
}
$summary = @(
    "# P0.100 cexpr 0.6.0 Evidence Summary",
    "",
    "- Exact crates.io archive SHA-256 matches the unique Slint/Tokio Cargo.lock row.",
    "- Every original published package file is crosswalked to the immutable upstream Git commit by size, SHA-256 and Git blob SHA-1.",
    "- Package-local candidates LICENSE-APACHE and LICENSE-MIT are separately captured and hash-verified.",
    "- Original Cargo license expression remains Apache-2.0/MIT; interpretation remains unresolved legacy slash.",
    "- The published Cargo VCS commit must match the candidate commit c7ccdfbc37b508cfda1171ab4f89afaeb72e82f3; there is no matching 0.6.0 Git tag.",
    "- Published manifest records nom as a normal dependency and clang-sys as a dev-dependency.",
    "- No build.rs is present in the published archive; this is not a complete transitive native-link audit.",
    "- All package-review rows remain OPEN pending human review; no license approval or redistribution conclusion is made."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "cexpr-0.6.0-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.100 cexpr 0.6.0 archive, source crosswalk, VCS identity and license candidate evidence are internally consistent."

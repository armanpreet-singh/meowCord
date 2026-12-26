[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-scoped-tls-1.0.1-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-ScopedTls101ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) { throw "scoped-tls archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-ScopedTls101SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) { throw "scoped-tls pinned source exporter failed." }
$archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveOut "scoped-tls-crate-archive.csv"))
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOut "scoped-tls-source-crosswalk.csv"))
$identity = @(Import-Csv -LiteralPath (Join-Path $sourceOut "scoped-tls-source-identity.csv"))
$matched = @($crosswalk | Where-Object Result -ceq "True")
$generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$archiveReadmePath = Join-Path $archiveOut "package-tree\scoped-tls-1.0.1\README.md"
$sourceReadmePath = Join-Path $sourceOut "upstream-files\README.md"
foreach ($readmePath in @($archiveReadmePath,$sourceReadmePath)) {
    if (-not (Test-Path -LiteralPath $readmePath -PathType Leaf)) { throw "Published or pinned scoped-tls README.md is missing." }
    $readmeText = Get-Content -LiteralPath $readmePath -Raw
    if ($readmeText -notmatch "(?is)licensed\s+under\s+either[\s\S]*?at\s+your\s+option") {
        throw "scoped-tls README.md does not preserve the expected either-at-option license wording."
    }
}
if ($archiveRows.Count -ne 1 -or
    $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archiveRows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archiveRows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archiveRows[0].CargoVcsMetadataPresent -cne "True" -or
    $archiveRows[0].VcsCommit -cne "c0ff7bf6d33e568353ed863d90f893e7e80a0ed1" -or
    $archiveRows[0].ReleaseTagCommit -cne $archiveRows[0].VcsCommit -or
    $archiveRows[0].LicenseNoticeCandidateCount -ne "2" -or
    $archiveRows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $identity.Count -ne 1 -or $identity[0].Commit -cne $archiveRows[0].VcsCommit -or
    $identity[0].ReleaseTag -cne "1.0.1" -or
    $identity[0].IdentityBasis -cne "PUBLISHED_CARGO_VCS_METADATA_CORROBORATED_BY_V1_0_1_RELEASE_TAG_AND_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK" -or
    $matched.Count -eq 0 -or $matched.Count -ne ($crosswalk.Count - $generated.Count)) {
    throw "Final scoped-tls archive/source evidence assertions failed."
}
$summary = @(
    "# P0.108 scoped-tls 1.0.1 Evidence Summary",
    "",
    "- Exact crates.io archive SHA-256 matches the unique Slint/Tokio Cargo.lock row.",
    "- Every original published package file is crosswalked to the embedded immutable upstream commit by byte size, SHA-256 and Git blob SHA-1.",
    "- Package-local candidates LICENSE-APACHE and LICENSE-MIT are separately captured and hash-verified.",
    "- Original Cargo license expression remains MIT/Apache-2.0; interpretation remains unresolved legacy slash.",
    "- The embedded Cargo VCS commit is corroborated by upstream release tag 1.0.1.",
    "- The published and pinned README.md files explicitly preserve the Apache-2.0 or MIT at-your-option wording.",
    "- No license approval, SPDX operator or redistribution conclusion is made; the P1 human review row remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "scoped-tls-1.0.1-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.108 scoped-tls 1.0.1 archive, immutable source crosswalk and license candidate evidence are internally consistent."

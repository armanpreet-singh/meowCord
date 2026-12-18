[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-cesu8-1.1.0-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-Cesu8ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) { throw "cesu8 archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-Cesu8SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) { throw "cesu8 pinned source exporter failed." }
$archive = Import-Csv -LiteralPath (Join-Path $archiveOut "cesu8-crate-archive.csv")
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOut "cesu8-source-crosswalk.csv"))
$notice = @($crosswalk | Where-Object { $_.ArchivePath -ceq "COPYRIGHT-RUST.txt" -and $_.Result -ceq "True" })
if ($archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive.LicenseNoticeCandidateCount -ne "1" -or
    $archive.LicenseNoticeCandidatePaths -cne "COPYRIGHT-RUST.txt" -or
    $archive.CargoVcsMetadataPresent -cne "False" -or
    $notice.Count -ne 1 -or
    @($crosswalk | Where-Object Result -ceq "True").Count -ne 7 -or
    @($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -gt 0) {
    throw "Final cesu8 archive/source assertions failed."
}
$summary = @(
    "# P0.86 cesu8 1.1.0 Evidence Summary","",
    "- Exact crates.io archive SHA-256 matches the LiveKit Cargo.lock.",
    "- The published archive contains no .cargo_vcs_info.json or Cargo.toml.orig; this absence is recorded.",
    "- Source identity candidate is emk/cesu8-rs@f18962a9de5189f21600b7ff2898845157df4447, the upstream v1.1.0 version-change commit.",
    "- All seven published package files match that immutable Git tree by size, SHA-256 and Git blob SHA-1.",
    "- This commit identity is established by the full published-file crosswalk, not claimed as archive VCS metadata.",
    "- COPYRIGHT-RUST.txt is retained from the published archive and pinned source.",
    "- The notice is scoped evidence for Rust-derived material and third-party content; it does not itself settle the package-wide grant.",
    "- Original Apache-2.0/MIT metadata remains unresolved; the P1 queue row remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "cesu8-1.1.0-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.86 cesu8 1.1.0 exact archive/source evidence verified."

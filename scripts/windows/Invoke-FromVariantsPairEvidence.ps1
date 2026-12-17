[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) { $CargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-from-variants-1.0.2-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOutput = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOutput = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null

& (Join-Path $PSScriptRoot "Export-FromVariantsPairArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOutput
if ($LASTEXITCODE -ne 0) { throw "P0.84 archive evidence exporter failed." }
& (Join-Path $PSScriptRoot "Export-FromVariantsPairSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOutput -OutputDirectory $sourceOutput
if ($LASTEXITCODE -ne 0) { throw "P0.84 pinned source evidence exporter failed." }

$archiveRows = @()
foreach ($name in @("from_variants", "from_variants_impl")) {
    $archiveRows += @(Import-Csv -LiteralPath (Join-Path (Join-Path $archiveOutput $name) "crate-archive.csv"))
}
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOutput "from-variants-source-crosswalk.csv"))
$failedRows = @($crosswalk | Where-Object {
    $_.ArchiveMatchesPinnedSource -notin @("True", "GENERATED_PACKAGE_METADATA")
})
if ($archiveRows.Count -ne 2 -or @($archiveRows | Where-Object ArchiveChecksumMatchesCargoLock -cne "True").Count -gt 0 -or
    @($archiveRows | Where-Object LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH").Count -gt 0 -or
    $crosswalk.Count -eq 0 -or $failedRows.Count -gt 0) {
    throw "Final P0.84 archive/source/legacy-expression assertions failed."
}
$summary = @(
    "# P0.84 from_variants 1.0.2 Evidence Summary", "",
    "- Exact crates.io archives captured: from_variants 1.0.2 and from_variants_impl 1.0.2.",
    "- Both archive SHA-256 values match the LiveKit Cargo.lock.",
    "- Original Cargo license metadata was preserved as MIT/Apache-2.0; the legacy slash interpretation remains unresolved.",
    "- Both Cargo VCS commits and package paths were read from the published archives.",
    "- Published source-member crosswalk rows: $($crosswalk.Count).",
    "- Every published source member matched pinned Git source by size, SHA-256 and Git blob SHA-1.",
    "- License filename candidates and source-root context are reported separately from crate archive members.",
    "- The two P1 review rows remain OPEN pending human license-choice and notice-scope review."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "from-variants-1.0.2-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.84 exact archive, pinned source and package metadata evidence verified."

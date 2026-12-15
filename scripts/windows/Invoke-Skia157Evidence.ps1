[CmdletBinding()]
param(
    [string]$SlintCargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) { $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-skia-0.157.0-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveRoot = Join-Path $OutputRoot "skia-0.157.0-crate-archive-evidence"
$sourceRoot = Join-Path $OutputRoot "skia-0.157.0-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null

& (Join-Path $PSScriptRoot "Test-Skia157EvidenceScripts.ps1")
& (Join-Path $PSScriptRoot "Export-Skia157CrateArchiveEvidence.ps1") -SlintCargoLockPath $SlintCargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveRoot
& (Join-Path $PSScriptRoot "Export-Skia157UpstreamSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $sourceRoot
& (Join-Path $PSScriptRoot "Test-Skia157UpstreamSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveRoot -SourceEvidenceDirectory $sourceRoot

function Assert-Manifest([string]$Root, [string]$ManifestPath, [string]$Label) {
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) { throw "$Label evidence SHA-256 manifest is missing." }
    $records = @(Import-Csv -LiteralPath $ManifestPath)
    if ($records.Count -eq 0) { throw "$Label evidence SHA-256 manifest is empty." }
    $prefix = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)) + [IO.Path]::DirectorySeparatorChar
    foreach ($record in $records) {
        $file = [System.IO.Path]::GetFullPath((Join-Path $Root $record.RelativePath.Replace("/", [IO.Path]::DirectorySeparatorChar)))
        if (-not $file.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
            throw "$Label manifest path is missing or escapes evidence root: $file"
        }
        if ((Get-Item -LiteralPath $file).Length -ne [int64]$record.SizeBytes -or
            (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -cne $record.Sha256.ToLowerInvariant()) {
            throw "$Label manifest size/SHA-256 mismatch: $file"
        }
    }
    return $records.Count
}
$archiveFileCount = 0
foreach ($name in @("skia-bindings", "skia-safe")) {
    $manifest = Join-Path (Join-Path $archiveRoot $name) "archive-evidence-sha256.csv"
    $archiveFileCount += Assert-Manifest -Root (Join-Path $archiveRoot $name) -ManifestPath $manifest -Label "$name archive"
}
$sourceFileCount = Assert-Manifest -Root $sourceRoot -ManifestPath (Join-Path $sourceRoot "skia-0.157.0-source-evidence-sha256.csv") -Label "Skia source"
$archiveRows = @()
foreach ($name in @("skia-bindings", "skia-safe")) {
    $archiveRows += @(Import-Csv -LiteralPath (Join-Path (Join-Path $archiveRoot $name) "crate-archive.csv"))
}
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceRoot "skia-0.157.0-source-crosswalk.csv"))
if ($archiveRows.Count -ne 2 -or @($archiveRows | Where-Object ArchiveChecksumMatchesCargoLock -ne "True").Count -gt 0 -or
    $crosswalk.Count -eq 0 -or @($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -gt 0) {
    throw "Final P0.82 archive/source crosswalk assertions failed."
}
$summary = @(
    "# P0.82 Skia 0.157.0 Evidence Summary", "",
    "- Exact crates.io archives verified against the Slint Cargo.lock: skia-bindings 0.157.0 and skia-safe 0.157.0.",
    "- Archive SHA-256 manifests verified: $archiveFileCount files across both packages.",
    "- Published package members crosswalked to pinned rust-skia Git: $($crosswalk.Count).",
    "- Pinned Skia submodule, license/DEPS context and binary release metadata verified.",
    "- Source/release evidence SHA-256 manifest verified: $sourceFileCount files.",
    "- Package-review queue remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN. No legal or redistribution conclusion is inferred.",
    "- Current PoC remains on renderer-software; Skia remains a conditional native path."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "skia-0.157.0-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.82 exact archive, pinned source, submodule, native payload and binary release assertions passed."
Write-Host "[PASS] Verified $archiveFileCount archive evidence files, $($crosswalk.Count) source crosswalk rows and $sourceFileCount source/release evidence files."

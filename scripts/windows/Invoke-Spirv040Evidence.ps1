[CmdletBinding()]
param(
    [string]$SlintCargoLockPath,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) { $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-spirv-0.4.0-evidence" }
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveRoot = Join-Path $OutputRoot "spirv-0.4.0-crate-archive-evidence"
$sourceRoot = Join-Path $OutputRoot "spirv-0.4.0-source-evidence"

& (Join-Path $PSScriptRoot "Export-Spirv040ArchiveEvidence.ps1") -SlintCargoLockPath $SlintCargoLockPath -OutputDirectory $archiveRoot
& (Join-Path $PSScriptRoot "Test-Spirv040ArchiveEvidence.ps1")
& (Join-Path $PSScriptRoot "Export-Spirv040UpstreamSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $sourceRoot
& (Join-Path $PSScriptRoot "Test-Spirv040UpstreamSourceEvidence.ps1")

function Assert-FileManifest([string]$Root, [string]$ManifestPath, [string]$Label) {
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) { throw "$Label SHA-256 manifest is missing." }
    $records = @(Import-Csv -LiteralPath $ManifestPath)
    if ($records.Count -eq 0) { throw "$Label SHA-256 manifest is empty." }
    $prefix = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)) + [IO.Path]::DirectorySeparatorChar
    foreach ($record in $records) {
        $file = [System.IO.Path]::GetFullPath((Join-Path $Root $record.RelativePath.Replace("/", [IO.Path]::DirectorySeparatorChar)))
        if (-not $file.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
            throw "$Label manifest path is missing or escapes its evidence root: $file"
        }
        if ((Get-Item -LiteralPath $file).Length -ne [int64]$record.SizeBytes -or
            (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -cne ([string]$record.Sha256).ToLowerInvariant()) {
            throw "$Label manifest size/SHA-256 mismatch: $file"
        }
    }
    return $records.Count
}
$archiveManifest = Join-Path $archiveRoot "spirv-0.4.0-crate-evidence-sha256.csv"
$sourceManifest = Join-Path $sourceRoot "spirv-0.4.0-source-evidence-sha256.csv"
$archiveCount = Assert-FileManifest -Root $archiveRoot -ManifestPath $archiveManifest -Label "spirv archive"
$sourceCount = Assert-FileManifest -Root $sourceRoot -ManifestPath $sourceManifest -Label "spirv source"
$archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveRoot "spirv-0.4.0-crate-archives.csv"))
$packageRows = @(Import-Csv -LiteralPath (Join-Path $archiveRoot "spirv-0.4.0-package-files.csv"))
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceRoot "spirv-0.4.0-source-crosswalk.csv"))
$upstream = @(Import-Csv -LiteralPath (Join-Path $sourceRoot "spirv-0.4.0-upstream-evidence.csv"))
if ($archiveRows.Count -ne 1 -or $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archiveRows[0].VcsCommit -cne "8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4" -or
    $archiveRows[0].VcsPathInRepository -cne "spirv" -or
    $archiveRows[0].LicenseExpression -cne "Apache-2.0" -or
    $archiveRows[0].NativeBuildSignalPresent -cne "False") {
    throw "Exact spirv archive, lockfile, VCS or native-build assertions failed."
}
$crosswalkable = @($packageRows | Where-Object Role -notin @("CARGO_MANIFEST_NORMALIZED", "CARGO_VCS_METADATA", "PACKAGE_GENERATED_LOCKFILE_CONTEXT"))
if ($crosswalk.Count -ne $crosswalkable.Count -or @($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "Not every published spirv source member was crosswalked to exact pinned Git."
}
if (@($upstream | Where-Object EvidenceType -eq "KHRONOS_SUBMODULE_LICENSE_CONTEXT").Count -ne 1 -or
    @($upstream | Where-Object EvidenceType -eq "KHRONOS_GENERATOR_INPUT_CONTEXT").Count -lt 2 -or
    @($upstream | Where-Object EvidenceType -eq "SPIRV_GENERATOR_SOURCE").Count -lt 1) {
    throw "SPIRV-Headers license, grammar inputs or generator source provenance is incomplete."
}
$summary = @(
    "# P0.81 spirv 0.4.0 Evidence Summary",
    "",
    "- Cargo.lock SHA-256 and published archive SHA-256 match.",
    "- Exact Cargo VCS release commit and package path match the published metadata.",
    "- Published source members crosswalked to immutable upstream Git: $($crosswalk.Count).",
    "- Separate RSPIRV generator and Khronos SPIRV-Headers inputs retained: $($upstream.Count) records.",
    "- Archive manifest files verified: $archiveCount; source/context manifest files verified: $sourceCount.",
    "- Package-review queue row remains P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN. No legal or redistribution decision is inferred."
)
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
Set-Content -LiteralPath (Join-Path $OutputRoot "spirv-0.4.0-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.81 exact archive, lockfile, VCS and pinned-source assertions passed."
Write-Host "[PASS] Archive and source evidence manifests match all recorded file sizes and SHA-256 values."
Write-Host "[PASS] Khronos submodule license and grammar inputs remain separately scoped context."

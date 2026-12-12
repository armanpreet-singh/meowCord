[CmdletBinding()]
param(
    [string]$LiveKitCargoLockPath,
    [string]$SlintCargoLockPath,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($LiveKitCargoLockPath)) { $LiveKitCargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) { $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-rspolib-012-evidence" }
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveRoot = Join-Path $OutputRoot "rspolib-crate-archive-evidence"
$sourceRoot = Join-Path $OutputRoot "rspolib-upstream-source-evidence"

function Assert-FileManifest([string]$Root, [string]$ManifestPath, [string]$Label) {
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) { throw "$Label SHA-256 manifest is missing." }
    $records = @(Import-Csv -LiteralPath $ManifestPath)
    if ($records.Count -eq 0) { throw "$Label SHA-256 manifest is empty." }
    $prefix = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)) + [IO.Path]::DirectorySeparatorChar
    foreach ($record in $records) {
        $file = [System.IO.Path]::GetFullPath((Join-Path $Root $record.RelativePath.Replace("/", [IO.Path]::DirectorySeparatorChar)))
        if (-not $file.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
            throw "$Label manifest entry is missing or escapes its evidence root: $file"
        }
        $size = [int64](Get-Item -LiteralPath $file).Length
        $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($size -ne [int64]$record.SizeBytes -or $hash -cne ([string]$record.Sha256).ToLowerInvariant()) {
            throw "$Label manifest SHA-256/size mismatch: $file"
        }
    }
    return $records.Count
}

& (Join-Path $PSScriptRoot "Export-Rspolib012CrateArchiveEvidence.ps1") -LiveKitCargoLockPath $LiveKitCargoLockPath -SlintCargoLockPath $SlintCargoLockPath -OutputDirectory $archiveRoot
if ($LASTEXITCODE -ne 0) { throw "rspolib archive exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-Rspolib012CrateArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "rspolib archive regression fixture failed with exit code $LASTEXITCODE." }

$archiveCsv = Join-Path $archiveRoot "rspolib-crate-archive.csv"
$crosswalkCsv = Join-Path $archiveRoot "rspolib-project-lock-crosswalk.csv"
$evidenceCsv = Join-Path $archiveRoot "rspolib-crate-evidence-files.csv"
$packageCsv = Join-Path $archiveRoot "rspolib-package-files.csv"
$archiveManifest = Join-Path $archiveRoot "rspolib-crate-evidence-sha256.csv"
foreach ($path in @($archiveCsv, $crosswalkCsv, $evidenceCsv, $packageCsv, $archiveManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required rspolib archive evidence output is missing: $path" }
}
$archives = @(Import-Csv -LiteralPath $archiveCsv)
$archiveCrosswalk = @(Import-Csv -LiteralPath $crosswalkCsv)
if ($archives.Count -ne 1 -or $archiveCrosswalk.Count -ne 1) { throw "Expected one rspolib archive identity and one project-lock crosswalk row." }
$archive = $archives[0]
if ($archive.Package -cne "rspolib" -or $archive.Version -cne "0.1.2" -or
    $archive.CargoLockChecksumSha256 -cne "4fda9a7796aff63a7b1b39ccc93fffaaf65e20042984b4843041a49ca4677535" -or
    $archive.ArchiveSha256 -cne $archive.CargoLockChecksumSha256 -or $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.NormalizedManifestLicense -cne "MIT" -or $archive.SourceRepository -cne "mondeja/rspolib" -or
    [string]::IsNullOrWhiteSpace($archive.VcsCommit) -or [string]::IsNullOrWhiteSpace($archive.VcsPathInRepository)) {
    throw "Exact rspolib archive checksum, manifest identity or embedded Cargo VCS provenance validation failed."
}
if ($archive.BuildScriptClassification -cne "PURE_RUST_CODE_GENERATION" -or $archive.NativeLinkSignalPresent -cne "False") {
    throw "rspolib build.rs classification does not match the expected pure-Rust generated-source boundary."
}
$archiveFileCount = Assert-FileManifest $archiveRoot $archiveManifest "Published rspolib archive and package evidence"

& (Join-Path $PSScriptRoot "Export-Rspolib012UpstreamSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $sourceRoot
if ($LASTEXITCODE -ne 0) { throw "rspolib source exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-Rspolib012UpstreamSourceEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "rspolib source regression fixture failed with exit code $LASTEXITCODE." }

$sourceCrosswalkPath = Join-Path $sourceRoot "rspolib-source-crosswalk.csv"
$sourceEvidencePath = Join-Path $sourceRoot "rspolib-source-evidence.csv"
$sourceProbesPath = Join-Path $sourceRoot "rspolib-source-license-path-probes.csv"
$packageContextPath = Join-Path $sourceRoot "rspolib-package-context.csv"
$sourceManifest = Join-Path $sourceRoot "rspolib-source-evidence-sha256.csv"
foreach ($path in @($sourceCrosswalkPath, $sourceEvidencePath, $sourceProbesPath, $packageContextPath, $sourceManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required rspolib source evidence output is missing: $path" }
}
$crosswalk = @(Import-Csv -LiteralPath $sourceCrosswalkPath)
$sourceRows = @(Import-Csv -LiteralPath $sourceEvidencePath)
$probes = @(Import-Csv -LiteralPath $sourceProbesPath)
$packageContext = @(Import-Csv -LiteralPath $packageContextPath)
$repositoryLicenseContext = @($sourceRows | Where-Object EvidenceType -eq "UPSTREAM_REPOSITORY_LICENSE_CONTEXT")
if ($repositoryLicenseContext.Count -ne 1 -or
    $repositoryLicenseContext[0].SourcePath -cne "LICENSE" -or
    $repositoryLicenseContext[0].ArchiveSourceMatch -cne "NOT_IN_PUBLISHED_CRATE" -or
    $repositoryLicenseContext[0].GitBlobSha1 -cne "4d8bcb91a6e404cfb3b421744c6edf5e934bfe3c") {
    throw "The exact repository-root LICENSE must be captured as source context, separate from the published rust package."
}
if ($crosswalk.Count -eq 0 -or @($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "Every rspolib published source file must match the pinned Git source."
}
if ($probes.Count -ne 18) { throw "Expected 18 repository-root and package-path license/notice probes; found $($probes.Count)." }
$sourceFileCount = Assert-FileManifest $sourceRoot $sourceManifest "Pinned rspolib upstream source"
$archiveProbeCount = $archive.CandidateLicenseNoticeFileCount
$vcsCommit = $archive.VcsCommit
$vcsPath = $archive.VcsPathInRepository

$summary = @(
    "# P0.76 rspolib 0.1.2 Archive and Source Evidence", "",
    "- Project lockfile: slint-tokio; LiveKit lockfile rows: zero.",
    "- Cargo.lock/archive SHA-256: $($archive.CargoLockChecksumSha256).",
    "- Published Cargo VCS commit: $vcsCommit.",
    "- Published Cargo VCS package path: $vcsPath.",
    "- Published crate license expression: $($archive.NormalizedManifestLicense).",
    "- Package-local license/notice candidates: $archiveProbeCount.",
    "- Published source files byte-crosswalked to the archive-derived Git pin: $($crosswalk.Count).",
    "- Root and package-path license/notice probes: $($probes.Count).",
    "- Upstream repository-root MIT LICENSE captured as separate context, not a published crate file.",
    "- Build script classification: $($archive.BuildScriptClassification); native link signal: $($archive.NativeLinkSignalPresent).",
    "",
    "The custom-build signal is pure Rust code generation, not evidence of native linking. The P0.17 row remains OPEN; no legal clearance is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "rspolib-p0-76-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] Exact rspolib archive checksum and Cargo VCS commit/path are verified."
Write-Host "[PASS] Every published source file matches immutable Git by SHA-256 and Git blob SHA-1."
Write-Host "[PASS] License/notice candidates and 18 source path probes are recorded."
Write-Host "[PASS] Root repository LICENSE bytes are captured as context outside the published rust package."
Write-Host "[PASS] Pure-Rust build-script code generation is distinguished from native linking."
Write-Host "[PASS] P0.17 rspolib review row remains OPEN; no legal conclusion is inferred."
Write-Host "[PASS] Archive manifest entries=$archiveFileCount; source manifest entries=$sourceFileCount; source crosswalk rows=$($crosswalk.Count)."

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
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-taffy-0.15.1-evidence" }
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveRoot = Join-Path $OutputRoot "taffy-0.15.1-crate-archive-evidence"
$sourceRoot = Join-Path $OutputRoot "taffy-0.15.1-source-evidence"

function Assert-FileManifest([string]$Root, [string]$ManifestPath, [string]$Label) {
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) { throw "$Label SHA-256 manifest is missing." }
    $records = @(Import-Csv -LiteralPath $ManifestPath)
    if ($records.Count -eq 0) { throw "$Label SHA-256 manifest is empty." }
    $prefix = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)) + [IO.Path]::DirectorySeparatorChar
    foreach ($record in $records) {
        $file = [System.IO.Path]::GetFullPath((Join-Path $Root $record.RelativePath.Replace("/", [IO.Path]::DirectorySeparatorChar)))
        if (-not $file.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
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

& (Join-Path $PSScriptRoot "Export-Taffy015CrateArchiveEvidence.ps1") -LiveKitCargoLockPath $LiveKitCargoLockPath -SlintCargoLockPath $SlintCargoLockPath -OutputDirectory $archiveRoot
if ($LASTEXITCODE -ne 0) { throw "taffy archive exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-Taffy015CrateArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "taffy archive exporter regression guard failed with exit code $LASTEXITCODE." }

$archiveCsv = Join-Path $archiveRoot "taffy-0.15.1-crate-archive.csv"
$crosswalkCsv = Join-Path $archiveRoot "taffy-0.15.1-project-lock-crosswalk.csv"
$evidenceCsv = Join-Path $archiveRoot "taffy-0.15.1-crate-evidence-files.csv"
$packageCsv = Join-Path $archiveRoot "taffy-0.15.1-package-files.csv"
$archiveManifest = Join-Path $archiveRoot "taffy-0.15.1-crate-evidence-sha256.csv"
foreach ($path in @($archiveCsv, $crosswalkCsv, $evidenceCsv, $packageCsv, $archiveManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required taffy archive evidence output is missing: $path" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
if ($archiveRows.Count -ne 1) { throw "Expected one taffy 0.15.1 archive identity row." }
$archive = $archiveRows[0]
$expectedChecksum = "31f7bd2d97198df05186f93a3a3c306845f40e8b3c22bf9279cdd7e5cf5fea7d"
if ($archive.Project -ne "slint-tokio" -or $archive.Package -ne "taffy" -or $archive.Version -ne "0.15.1" -or
    $archive.CargoLockChecksumSha256 -ne $expectedChecksum -or $archive.ArchiveSha256 -ne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -ne "True" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.NormalizedManifestLicense -ne "MIT" -or $archive.ExpectedLicenseExpression -ne "MIT" -or
    $archive.RepositoryUrl -ne "https://github.com/DioxusLabs/taffy" -or
    $archive.SourceRepository -ne "DioxusLabs/taffy" -or
    $archive.VcsCommit -ne "0064bd54cbe38bf1d8bcd6ec6ab0704d45fb048a" -or
    $archive.VcsPathInRepository -ne "" -or $archive.VcsPathMetadataStatus -notin @("EMPTY", "NOT_RECORDED") -or
    $archive.IncludeSpecification -ne "src/**/*;examples/**/*;Cargo.toml;README.md" -or
    $archive.IncludeExcludesLicenseFile -ne "True" -or
    $archive.BuildScriptPresent -ne "False" -or $archive.BuildScriptClassification -ne "NO_BUILD_SCRIPT" -or
    $archive.NativeLinkSignalPresent -ne "False" -or $archive.CustomBuildSignal -ne "NO") {
    throw "taffy archive identity, checksum, VCS commit/path, manifest include list or build classification mismatch."
}
$crosswalkRows = @(Import-Csv -LiteralPath $crosswalkCsv)
if ($crosswalkRows.Count -ne 1 -or $crosswalkRows[0].Project -ne "slint-tokio" -or
    $crosswalkRows[0].Package -ne "taffy" -or $crosswalkRows[0].Version -ne "0.15.1" -or
    $crosswalkRows[0].CargoLockChecksumSha256 -ne $expectedChecksum -or
    $crosswalkRows[0].VcsCommit -ne "0064bd54cbe38bf1d8bcd6ec6ab0704d45fb048a") {
    throw "taffy project/lockfile crosswalk mismatch."
}
$evidence = @(Import-Csv -LiteralPath $evidenceCsv)
if (@($evidence | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 1 -or
    @($evidence | Where-Object EvidenceType -eq "PUBLISHED_CARGO_VCS_PROVENANCE").Count -ne 1 -or
    @($evidence | Where-Object EvidenceType -eq "PUBLISHED_ORIGINAL_CARGO_MANIFEST").Count -ne 1 -or
    @($evidence | Where-Object EvidenceType -eq "LICENSE_OR_NOTICE_FILE").Count -ne [int]$archive.CandidateLicenseNoticeFileCount) {
    throw "taffy archive evidence-file records do not reconcile with package candidate count."
}
$archiveRootPrefix = [System.IO.Path]::GetFullPath($archiveRoot) + [System.IO.Path]::DirectorySeparatorChar
foreach ($record in $evidence) {
    $file = [System.IO.Path]::GetFullPath($record.ArtifactPath)
    if (-not $file.StartsWith($archiveRootPrefix, [System.StringComparison]::OrdinalIgnoreCase) -or
        -not (Test-Path -LiteralPath $file -PathType Leaf) -or
        (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -ne $record.Sha256.ToLowerInvariant() -or
        (Get-Item -LiteralPath $file).Length -ne [int64]$record.SizeBytes) {
        throw "taffy archive evidence path, size or SHA-256 mismatch: $file"
    }
}
[void](Assert-FileManifest -Root $archiveRoot -ManifestPath $archiveManifest -Label "taffy archive")

& (Join-Path $PSScriptRoot "Export-Taffy015UpstreamSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $sourceRoot
if ($LASTEXITCODE -ne 0) { throw "taffy upstream source exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-Taffy015UpstreamSourceEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "taffy source exporter regression guard failed with exit code $LASTEXITCODE." }

$sourceRowsPath = Join-Path $sourceRoot "taffy-source-evidence.csv"
$crosswalkPath = Join-Path $sourceRoot "taffy-source-crosswalk.csv"
$probePath = Join-Path $sourceRoot "taffy-source-license-path-probes.csv"
$sourceManifest = Join-Path $sourceRoot "taffy-source-evidence-sha256.csv"
foreach ($path in @($sourceRowsPath, $crosswalkPath, $probePath, $sourceManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required taffy source evidence is missing: $path" }
}
$sourceRows = @(Import-Csv -LiteralPath $sourceRowsPath)
$crosswalk = @(Import-Csv -LiteralPath $crosswalkPath)
$probes = @(Import-Csv -LiteralPath $probePath)
if ($crosswalk.Count -eq 0 -or @($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "Every published taffy source file must match pinned source bytes and Git blob identities."
}
$rootLicense = @($sourceRows | Where-Object EvidenceType -eq "UPSTREAM_REPOSITORY_LICENSE_CONTEXT")
if ($rootLicense.Count -ne 1 -or $rootLicense[0].SourcePath -ne "LICENSE" -or
    $rootLicense[0].GitBlobSha1 -ne "f6b3d8f95569d0dfca076b6b24901b2a4a89aca8" -or
    $rootLicense[0].ArchiveSourceMatch -notin @("NOT_IN_PUBLISHED_CRATE", "PUBLISHED_CRATE_MEMBER")) {
    throw "Pinned root MIT license blob or its archive-membership status is missing or mismatched."
}
$manifestRow = @($crosswalk | Where-Object SourcePath -eq "Cargo.toml")
$readmeRow = @($crosswalk | Where-Object SourcePath -eq "README.md")
$libraryRow = @($crosswalk | Where-Object SourcePath -eq "src/lib.rs")
if ($manifestRow.Count -ne 1 -or $manifestRow[0].GitBlobSha1 -ne "b39182794fd3d4203254faf67277269a4f500618" -or
    $readmeRow.Count -ne 1 -or $readmeRow[0].GitBlobSha1 -ne "11e2f4788502f6f33a66795c01227c99fecca41f" -or
    $libraryRow.Count -ne 1 -or $libraryRow[0].GitBlobSha1 -ne "c18fa64440b24a1ebb56c5b7d681c5761c7308db") {
    throw "Pinned taffy manifest, README or src/lib.rs Git blob identity mismatch."
}
$licenseProbe = @($probes | Where-Object { $_.EvidenceType -eq "SOURCE_LICENSE_NOTICE_PATH_PROBE" -and $_.SourcePath -eq "LICENSE" })
$buildProbe = @($probes | Where-Object { $_.EvidenceType -eq "BUILD_SCRIPT_SOURCE_PATH_PROBE" -and $_.SourcePath -eq "build.rs" })
if ($licenseProbe.Count -ne 1 -or $licenseProbe[0].Status -ne "PRESENT" -or
    $buildProbe.Count -ne 1 -or $buildProbe[0].Status -ne "ABSENT") {
    throw "Pinned source LICENSE/build.rs path probes do not match the tagged source tree."
}
$licenseFile = Join-Path (Join-Path $sourceRoot "upstream-context") "LICENSE"
if (-not (Test-Path -LiteralPath $licenseFile -PathType Leaf) -or
    (Get-Content -LiteralPath $licenseFile -Raw) -notmatch '(?is)^\s*MIT License') {
    throw "Pinned upstream MIT LICENSE context file is missing or invalid."
}
[void](Assert-FileManifest -Root $sourceRoot -ManifestPath $sourceManifest -Label "taffy source")
Write-Host "[PASS] Exact taffy 0.15.1 registry archive checksum and lockfile identity verified."
Write-Host "[PASS] Cargo VCS metadata matches DioxusLabs/taffy v0.15.1 immutable commit."
Write-Host "[PASS] Every published source member is crosswalked to the exact Git tree."
Write-Host "[PASS] Upstream MIT LICENSE blob is captured and archive membership is explicit."
Write-Host "[PASS] Package archive and pinned source SHA-256 manifests are verified."
Write-Host "[PASS] P0.17 taffy row remains OPEN; no license clearance is inferred."
$global:LASTEXITCODE = 0

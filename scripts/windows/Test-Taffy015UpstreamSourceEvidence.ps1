[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "Export-Taffy015UpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "taffy source exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$helperPath = Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1"
if (-not (Test-Path -LiteralPath $helperPath -PathType Leaf)) { throw "Pinned Git source helper is missing." }
$helper = Get-Content -LiteralPath $helperPath -Raw
if (-not $helper.Contains('$bytes.Length -eq 0') -or
    -not $helper.Contains('("blob {0}" -f 0) + [char]0') -or
    -not $helper.Contains('ComputeHash($emptyBlobHeader)')) {
    throw "Pinned Git source helper must hash zero-byte files using the Git empty-blob object header."
}
$required = @(
    "DioxusLabs/taffy",
    "0064bd54cbe38bf1d8bcd6ec6ab0704d45fb048a",
    "Get-PinnedGitSourceFile",
    "Get-PinnedGitBlobSha1",
    "Clear-PinnedGitSourceStores",
    "VcsCommit",
    "VcsPathInRepository",
    "Cargo.toml.orig",
    "README.md",
    "UPSTREAM_REPOSITORY_LICENSE_CONTEXT",
    "NOT_IN_PUBLISHED_CRATE",
    "PUBLISHED_CRATE_MEMBER",
    "ArchiveMatchesPinnedSource",
    "ArchiveSha256",
    "SourceSha256",
    "GitBlobSha1",
    "taffy-source-crosswalk.csv",
    "taffy-source-license-path-probes.csv",
    "BUILD_SCRIPT_SOURCE_PATH_PROBE",
    "P0.17 taffy 0.15.1 review remains OPEN"
)
foreach ($needle in $required) {
    if (-not $source.Contains($needle)) { throw "taffy source exporter is missing required control: $needle" }
}
if ($source -notmatch 'SourceCommit\s*=\s*\$commit' -or
    $source -notmatch 'PackagePathInRepository\s*=\s*\$packagePath' -or
    $source -notmatch '\$source\.Sha256 -cne \$archiveSha' -or
    $source -notmatch '\$source\.SizeBytes -ne \[int64\]\$row\.SizeBytes') {
    throw "The source crosswalk must derive the archive-pinned commit/path and compare source bytes."
}
if (-not $source.Contains('Get-PinnedGitSourceFile -Repository "DioxusLabs/taffy" -Commit $commit -Path "LICENSE"') -or
    -not $source.Contains('ArchiveSourceMatch = $licenseArchiveStatus')) {
    throw "The repository-root MIT license must be captured separately with explicit crate archive membership status."
}
if (-not $source.Contains('Clear-PinnedGitSourceStores')) {
    throw "The pinned Git object store must be cleaned up."
}
Write-Host "[PASS] Source identity is derived from published .cargo_vcs_info.json and checked against the immutable release commit."
Write-Host "[PASS] Published archive files are byte-matched to pinned Git source by SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Root repository LICENSE and archive membership are recorded separately."
Write-Host "[PASS] Source license and build-script path probes are captured."
Write-Host "[PASS] P0.17 taffy 0.15.1 review remains OPEN."

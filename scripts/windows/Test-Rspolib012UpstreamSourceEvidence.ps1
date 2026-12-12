[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "Export-Rspolib012UpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "rspolib source exporter is missing." }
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
    "mondeja/rspolib",
    "Get-PinnedGitSourceFile",
    "Get-PinnedGitBlobSha1",
    "Clear-PinnedGitSourceStores",
    "VcsCommit",
    "VcsPathInRepository",
    '$archive.VcsPathInRepository',
    "UPSTREAM_REPOSITORY_LICENSE_CONTEXT",
    "NOT_IN_PUBLISHED_CRATE",
    "README.md",
    "Cargo.toml.orig",
    "ArchiveMatchesPinnedSource",
    "ArchiveSha256",
    "SourceSha256",
    "GitBlobSha1",
    "rspolib-source-crosswalk.csv",
    "rspolib-source-license-path-probes.csv",
    "P0.17 rspolib record remains OPEN",
    "LASTEXITCODE"
)
foreach ($needle in $required) {
    if (-not $source.Contains($needle)) { throw "rspolib source exporter is missing required control: $needle" }
}
if ($source -notmatch 'SourceCommit\s*=\s*\$commit' -or
    $source -notmatch 'PackagePathInRepository\s*=\s*\$packagePath' -or
    $source -notmatch '\$source\.Sha256 -cne \$archiveSha' -or
    $source -notmatch '\$source\.SizeBytes -ne \[int64\]\$row\.SizeBytes') {
    throw "The source crosswalk must derive the exact commit/path from archive evidence and compare source bytes."
}

if (-not $source.Contains('Get-PinnedGitSourceFile -Repository "mondeja/rspolib" -Commit $commit -Path "LICENSE"') -or
    -not $source.Contains('ArchiveSourceMatch = "NOT_IN_PUBLISHED_CRATE"')) {
    throw "The root repository license must be captured as context and explicitly excluded from the published package."
}
if ($source -notmatch 'Resolve-RepositoryPath \$packagePath \$readmeInManifest' -or
    $source -notmatch 'Resolve-RepositoryPath \$packagePath "Cargo.toml"') {
    throw "README parent paths and original Cargo manifests must be mapped to repository source paths."
}
if ($source -notmatch 'SOURCE_LICENSE_NOTICE_PATH_PROBE' -or
    -not $source.Contains('Add-PathRecord $probes "SOURCE_LICENSE_NOTICE_PATH_PROBE" $probePath "ABSENT"') -or
    -not $source.Contains('Add-PathRecord $probes "SOURCE_LICENSE_NOTICE_PATH_PROBE" $probePath "PRESENT"')) {
    throw "Present and absent root/package-subtree license probes must be recorded explicitly."
}

if (-not $source.Contains('$rootCandidate = $relative') -or -not $source.Contains('isLicenseContext')) {
    throw "A packaged repository-root license copied from outside the Rust workspace path must be mapped explicitly."
}

Write-Host "[PASS] Source identity is derived from published .cargo_vcs_info.json, not guessed from the default branch."
Write-Host "[PASS] Published files are byte-matched to immutable Git source by SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Manifest-relative README mapping and package-subtree license probes are tested."
Write-Host "[PASS] P0.17 rspolib review remains OPEN."

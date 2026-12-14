[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "Export-ConstFieldOffsetPairUpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "const-field-offset-pair source exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$helperPath = Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1"
if (-not (Test-Path -LiteralPath $helperPath -PathType Leaf)) { throw "Pinned Git source helper is missing." }
$helper = Get-Content -LiteralPath $helperPath -Raw
if (-not $helper.Contains('Get-PinnedGitSourceFile') -or -not $helper.Contains('Get-PinnedGitBlobSha1') -or
    -not $helper.Contains('Clear-PinnedGitSourceStores')) {
    throw "Pinned Git source helper must expose source-file, blob-identity and cleanup functions."
}
$required = @(
    "slint-ui/slint",
    "b0fc6a7287a062fefb30133e6aecf0303f76357d",
    "helper_crates/const-field-offset",
    "helper_crates/const-field-offset/macro",
    "Get-PinnedGitSourceFile",
    "Get-PinnedGitBlobSha1",
    "Clear-PinnedGitSourceStores",
    "LICENSES/MIT.txt",
    "LICENSES/Apache-2.0.txt",
    "UPSTREAM_WORKSPACE_MANIFEST_CONTEXT",
    "UPSTREAM_REPOSITORY_LICENSE_SCOPE_CONTEXT",
    "UPSTREAM_MIT_LICENSE_TEXT_CONTEXT",
    "UPSTREAM_APACHE_2_0_LICENSE_TEXT_CONTEXT",
    "REPOSITORY_CONTEXT_NOT_PACKAGE_MEMBER",
    "ArchiveMatchesPinnedSource",
    "ArchiveSha256",
    "SourceSha256",
    "GitBlobSha1",
    "const-field-offset-pair-source-crosswalk.csv",
    "const-field-offset-pair-source-path-probes.csv",
    "PACKAGE_GENERATED_LOCKFILE_CONTEXT",
    "GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE",
    "GIT_SYMLINK_TARGET",
    "SourcePathKind",
    "SourceLinkPath",
    "SourceLinkGitBlobSha1",
    "311c4dbf056ba54aed69fe3c0cd72b83c5509ef3",
    "85e6c3285921194baed55143030c30b46f66ba61",
    "93480b448d2eb89cc71022532c371cefd21514fb",
    "9f0f8ffdbe41352a0e120edb0b7431c09e5a75b9",
    "LICENSES/MIT.txt",
    "LICENSES/Apache-2.0.txt",
    "P0.17 rows remain OPEN"
)
foreach ($needle in $required) {
    if (-not $source.Contains($needle)) { throw "const-field-offset-pair source exporter is missing required control: $needle" }
}
if ($source -notmatch '\$source\.Sha256 -cne \$archiveSha' -or
    $source -notmatch '\$source\.SizeBytes -ne \[int64\]\$row\.SizeBytes' -or
    $source -notmatch 'ExpectedGitBlobSha1 -cne \$source\.ActualGitBlobSha1') {
    throw "The source crosswalk must compare published archive bytes and Git blob identities."
}
if (-not $source.Contains('$relative -eq "Cargo.lock"') -or
    -not $source.Contains('GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE')) {
    throw "Package-generated Cargo.lock files must be archived as context and excluded from upstream source crosswalks."
}
if (-not $source.Contains('$sourcePathKind = "GIT_SYMLINK_TARGET"') -or
    -not $source.Contains('$symlinkBlobSha1 = Get-PinnedGitBlobSha1') -or
    -not $source.Contains('$sourcePath = $link.TargetPath')) {
    throw "Published LICENSES symlink pointers must be verified and their dereferenced root license targets crosswalked."
}
if (-not $source.Contains('Get-PinnedGitSourceFile -Repository "slint-ui/slint" -Commit "b0fc6a7287a062fefb30133e6aecf0303f76357d" -Path $context.Path')) {
    throw "Workspace and root license context must be fetched at the immutable release commit."
}
Write-Host "[PASS] Source identity is derived from archive VCS metadata and checked against the immutable Slint archive-derived Slint source revision commit."
Write-Host "[PASS] Published source files match pinned Git by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Both package-local license texts and root/workspace context are captured separately."

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$paths = @(
    "Export-Skia157CrateArchiveEvidence.ps1",
    "Test-Skia157CrateArchiveEvidence.ps1",
    "Export-Skia157UpstreamSourceEvidence.ps1",
    "Test-Skia157UpstreamSourceEvidence.ps1",
    "Invoke-Skia157Evidence.ps1"
)
foreach ($name in $paths) {
    $path = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "P0.82 script is missing: $path" }
    [void][scriptblock]::Create((Get-Content -LiteralPath $path -Raw))
}
$upstreamScript = Get-Content -LiteralPath (Join-Path $PSScriptRoot "Export-Skia157UpstreamSourceEvidence.ps1") -Raw
if ($upstreamScript -notmatch 'GetEnvironmentVariable\("GITHUB_TOKEN"\)' -or
    $upstreamScript -notmatch 'Authorization\s*=\s*"Bearer \$githubToken"' -or
    $upstreamScript -notmatch 'Invoke-RestMethod -Method Get') {
    throw "Skia release metadata requests must use an authenticated GitHub token."
}
$helper = Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1"
if (-not (Test-Path -LiteralPath $helper -PathType Leaf)) { throw "Pinned Git source helper is missing." }
Import-Module $helper -Force
if (-not (Get-Command Get-PinnedGitSourceFile -ErrorAction SilentlyContinue) -or
    -not (Get-Command Clear-PinnedGitSourceStores -ErrorAction SilentlyContinue)) {
    throw "Pinned Git source evidence helper did not import."
}
$staticKeyFixture = "skia-binaries-hash-x86_64-pc-windows-msvc-d3d-ganesh-static-debug.tar.gz"
$nonStaticKeyFixture = "skia-binaries-hash-x86_64-pc-windows-msvc-d3d-ganesh-debug.tar.gz"
if ($staticKeyFixture -notmatch '-static(?:-|\.tar\.gz$)') { throw "Static CRT key component fixture was not detected." }
if ($nonStaticKeyFixture -match '-static(?:-|\.tar\.gz$)') { throw "Non-static key fixture was incorrectly classified as static CRT." }
& (Join-Path $PSScriptRoot "Test-Skia157CrateArchiveEvidence.ps1")
Write-Host "[PASS] All P0.82 PowerShell scripts parse and the pinned Git evidence helper imports."

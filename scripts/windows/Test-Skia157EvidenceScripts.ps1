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
$snapshotPath = Join-Path $PSScriptRoot "data\skia-binaries-release-0.157.0.json"
if (-not (Test-Path -LiteralPath $snapshotPath -PathType Leaf)) {
    throw "Pinned Skia 0.157.0 release metadata snapshot is missing."
}
$snapshot = Get-Content -LiteralPath $snapshotPath -Raw | ConvertFrom-Json
$expectedAssetName = "skia-binaries-30669978c3f39a73e8a7-x86_64-pc-windows-msvc-d3d-ganesh-gl-jpegd-jpege-pdf.tar.gz"
$expectedAssetDigest = "sha256:5428b8b4b9eadf5fa583d1d583d07e137e239500248531d5366857ee065576d5"
$snapshotAssets = @($snapshot.windows_x64_msvc_assets)
$candidate = @($snapshotAssets | Where-Object name -ceq $expectedAssetName)
$uniqueAssetNames = @($snapshotAssets | ForEach-Object { [string]$_.name } | Sort-Object -Unique)
$invalidSnapshotAssets = @($snapshotAssets | Where-Object {
    $_.name -notlike "skia-binaries-30669978c3f39a73e8a7-x86_64-pc-windows-msvc-*.tar.gz" -or
    [int64]$_.size -le 0 -or
    [string]$_.digest -notmatch '^sha256:[0-9a-f]{64}
$upstreamScript = Get-Content -LiteralPath (Join-Path $PSScriptRoot "Export-Skia157UpstreamSourceEvidence.ps1") -Raw
if ($upstreamScript -match 'api\.github\.com/repos/rust-skia/skia-binaries/releases/tags|Invoke-RestMethod') {
    throw "Skia evidence exporter must not call the cross-repository GitHub REST API during CI."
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
 -or
    [string]$_.browser_download_url -notlike "https://github.com/rust-skia/skia-binaries/releases/download/0.157.0/*"
})
if ($snapshot.schema_version -ne 1 -or $snapshot.repository -cne "rust-skia/skia-binaries" -or
    $snapshot.release_tag -cne "0.157.0" -or $snapshot.release_published_at -cne "2026-11-03T11:17:57Z" -or
    $snapshot.total_release_assets -ne 152 -or $snapshot.windows_x64_msvc_asset_count -ne 15 -or
    $snapshotAssets.Count -ne 15 -or $uniqueAssetNames.Count -ne 15 -or $invalidSnapshotAssets.Count -ne 0 -or
    $candidate.Count -ne 1 -or $candidate[0].size -ne 10163094 -or
    $candidate[0].digest -cne $expectedAssetDigest -or
    @($snapshotAssets | Where-Object { $_.name -match '-static(?:-|\.tar\.gz$)' }).Count -ne 0) {
    throw "Pinned Skia release metadata snapshot failed tag, completeness, URL/digest, candidate or static-key assertions."
}
$upstreamScript = Get-Content -LiteralPath (Join-Path $PSScriptRoot "Export-Skia157UpstreamSourceEvidence.ps1") -Raw
if ($upstreamScript -match 'api\.github\.com/repos/rust-skia/skia-binaries/releases/tags|Invoke-RestMethod') {
    throw "Skia evidence exporter must not call the cross-repository GitHub REST API during CI."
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

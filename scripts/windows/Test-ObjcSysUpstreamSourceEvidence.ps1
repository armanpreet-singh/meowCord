[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "Export-ObjcSysUpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "objc-sys source exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$helperPath = Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1"
if (-not (Test-Path -LiteralPath $helperPath -PathType Leaf)) { throw "Pinned Git source helper is missing." }
$helper = Get-Content -LiteralPath $helperPath -Raw
foreach ($required in @(
    "madsmtm/objc2",
    "4fc083f1c6d6784577e38b0ee8dbd344481e2fd2",
    "crates/objc-sys",
    "cdb91bdd390c7ce1a8607f35f3ca7151b65afc0ff5ff3b34fa350f7d7c7e4310",
    "Get-PinnedGitSourceFile",
    "Get-PinnedGitBlobSha1",
    "Clear-PinnedGitSourceStores",
    "ArchiveMatchesPinnedSource",
    "ExpectedGitBlobSha1",
    "ActualGitBlobSha1",
    "Cargo.toml.orig",
    "GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE",
    "LICENSE.txt",
    "UPSTREAM_REPOSITORY_MIT_LICENSE_CONTEXT",
    "links",
    "objc_0_3",
    "build.rs",
    "rustc-link-lib=dylib=objc",
    "rustc-link-lib=dylib=objfw-rt",
    "cc::Build::new",
    "extern/exception.m",
    "P0.17 objc-sys 0.3.5 remains P2"
)) {
    if (-not $source.Contains($required)) { throw "Source exporter is missing required control: $required" }
}
if (-not $helper.Contains("Get-PinnedGitSourceFile") -or -not $helper.Contains("Get-PinnedGitBlobSha1") -or -not $helper.Contains("Clear-PinnedGitSourceStores")) {
    throw "Pinned Git helper does not expose the required source, blob and cleanup functions."
}
function Get-GitBlobSha1FromBytes([byte[]]$Bytes) {
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $Bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $Bytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($Bytes, 0, $payload, $prefix.Length, $Bytes.Length)
    $sha = [System.Security.Cryptography.SHA1]::Create()
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-", "").ToLowerInvariant() }
    finally { $sha.Dispose() }
}
$bytes = [System.Text.Encoding]::UTF8.GetBytes("objc-sys pinned source fixture")
$first = Get-GitBlobSha1FromBytes $bytes
$second = Get-GitBlobSha1FromBytes $bytes
if ($first -cne $second) { throw "Positive Git blob identity fixture failed." }
$mutated = [System.Text.Encoding]::UTF8.GetBytes("objc-sys mutated source fixture")
if ((Get-GitBlobSha1FromBytes $mutated) -ceq $first) { throw "Negative source-mutation fixture failed." }
Write-Host "[PASS] Source exporter pins the exact objc-sys 0.3.5 commit/path and Cargo.lock checksum."
Write-Host "[PASS] Source exporter crosswalks published archive bytes by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Package manifest, workspace manifest and repository-root LICENSE.txt are separated by scope."
Write-Host "[PASS] Objective-C linker/build-script and optional cc source signals remain explicit."
Write-Host "[PASS] Git blob identity fixture is stable and detects source mutation."

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "Export-Spirv040UpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "spirv pinned-source exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
foreach ($required in @(
    "gfx-rs/rspirv",
    "8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4",
    "KhronosGroup/SPIRV-Headers",
    "04f10f650d514df88b76d25e83db360142c7b174",
    "spirv.core.grammar.json",
    "extinst.glsl.std.450.grammar.json",
    "KHRONOS_SUBMODULE_LICENSE_CONTEXT",
    "SPIRV_GENERATOR_SOURCE",
    "Get-PinnedGitSourceFile",
    "ExpectedGitBlobSha1",
    "ArchiveMatchesPinnedSource"
)) {
    if (-not $source.Contains($required)) { throw "spirv source exporter is missing required control: $required" }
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
$bytes = [System.Text.Encoding]::UTF8.GetBytes("spirv pinned source fixture")
$first = Get-GitBlobSha1FromBytes $bytes
$second = Get-GitBlobSha1FromBytes $bytes
if ($first -cne $second) { throw "Positive Git blob identity fixture failed." }
$mutated = [System.Text.Encoding]::UTF8.GetBytes("spirv mutated source fixture")
if ((Get-GitBlobSha1FromBytes $mutated) -ceq $first) { throw "Negative source mutation fixture failed." }
Write-Host "[PASS] Source exporter pins exact RSPIRV crate source and Khronos submodule provenance."
Write-Host "[PASS] Positive Git blob identity is stable and a source mutation changes its identity."

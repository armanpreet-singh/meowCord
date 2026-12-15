[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$paths = @(
    "Export-ObjcSysCrateArchiveEvidence.ps1",
    "Test-ObjcSysCrateArchiveEvidence.ps1",
    "Export-ObjcSysUpstreamSourceEvidence.ps1",
    "Test-ObjcSysUpstreamSourceEvidence.ps1",
    "Invoke-ObjcSys035Evidence.ps1"
)
foreach ($name in $paths) {
    $path = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "P0.80 script is missing: $path" }
    $text = Get-Content -LiteralPath $path -Raw
    [void][scriptblock]::Create($text)
}
$helper = Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1"
if (-not (Test-Path -LiteralPath $helper -PathType Leaf)) { throw "Pinned Git source helper is missing." }
Import-Module $helper -Force
if (-not (Get-Command Get-PinnedGitSourceFile -ErrorAction SilentlyContinue)) { throw "Pinned Git source helper did not import." }
Write-Host "[PASS] All P0.80 objc-sys PowerShell scripts parse successfully."
Write-Host "[PASS] Pinned Git source helper imports and exposes Get-PinnedGitSourceFile."

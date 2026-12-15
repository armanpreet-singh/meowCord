[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$paths = @(
    "Export-Spirv040ArchiveEvidence.ps1",
    "Test-Spirv040ArchiveEvidence.ps1",
    "Export-Spirv040UpstreamSourceEvidence.ps1",
    "Test-Spirv040UpstreamSourceEvidence.ps1",
    "Invoke-Spirv040Evidence.ps1"
)
foreach ($name in $paths) {
    $path = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "P0.81 script is missing: $path" }
    $text = Get-Content -LiteralPath $path -Raw
    [void][scriptblock]::Create($text)
}
$helper = Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1"
if (-not (Test-Path -LiteralPath $helper -PathType Leaf)) { throw "Pinned Git source helper is missing." }
Import-Module $helper -Force
if (-not (Get-Command Get-PinnedGitSourceFile -ErrorAction SilentlyContinue)) { throw "Pinned Git source helper did not import." }
Write-Host "[PASS] All P0.81 PowerShell scripts parse successfully."
Write-Host "[PASS] Existing pinned Git source evidence helper imports successfully."

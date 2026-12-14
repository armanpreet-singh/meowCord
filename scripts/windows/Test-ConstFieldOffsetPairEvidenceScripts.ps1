[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$paths = @(
    "scripts/windows/Export-ConstFieldOffsetPairCrateArchiveEvidence.ps1",
    "scripts/windows/Test-ConstFieldOffsetPairCrateArchiveEvidence.ps1",
    "scripts/windows/Export-ConstFieldOffsetPairUpstreamSourceEvidence.ps1",
    "scripts/windows/Test-ConstFieldOffsetPairUpstreamSourceEvidence.ps1"
)
foreach ($relative in $paths) {
    $file = Join-Path (Join-Path $PSScriptRoot "..\..") $relative.Replace("/", [IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Required P0.79 exporter/test is missing: $relative" }
    [void][scriptblock]::Create((Get-Content -LiteralPath $file -Raw))
}
$invoke = Join-Path $PSScriptRoot "Invoke-ConstFieldOffsetPairEvidence.ps1"
if (-not (Test-Path -LiteralPath $invoke -PathType Leaf)) { throw "P0.79 orchestrator is missing." }
[void][scriptblock]::Create((Get-Content -LiteralPath $invoke -Raw))
Write-Host "[PASS] All P0.79 archive/source exporters, regression guards and orchestration script parse as PowerShell."

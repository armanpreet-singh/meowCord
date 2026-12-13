[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$paths = @(
    "scripts/windows/Export-VtablePairCrateArchiveEvidence.ps1",
    "scripts/windows/Test-VtablePairCrateArchiveEvidence.ps1",
    "scripts/windows/Export-VtablePairUpstreamSourceEvidence.ps1",
    "scripts/windows/Test-VtablePairUpstreamSourceEvidence.ps1"
)
foreach ($relative in $paths) {
    $file = Join-Path (Join-Path $PSScriptRoot "..\..") $relative.Replace("/", [IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Required P0.78 exporter/test is missing: $relative" }
    [void][scriptblock]::Create((Get-Content -LiteralPath $file -Raw))
}
$invoke = Join-Path $PSScriptRoot "Invoke-VtablePairEvidence.ps1"
if (-not (Test-Path -LiteralPath $invoke -PathType Leaf)) { throw "P0.78 orchestrator is missing." }
[void][scriptblock]::Create((Get-Content -LiteralPath $invoke -Raw))
Write-Host "[PASS] All P0.78 archive/source exporters, regression guards and orchestration script parse as PowerShell."

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$scriptNames = @(
    "Export-Bitflags132ArchiveEvidence.ps1",
    "Export-Bitflags132SourceEvidence.ps1",
    "Test-Bitflags132ArchiveEvidence.ps1",
    "Invoke-Bitflags132Evidence.ps1"
)
foreach ($name in $scriptNames) {
    $path = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.97 script missing: $name" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in " + $name + ": " + $errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-Bitflags132ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "bitflags 1.3.2 archive fixtures failed." }
Write-Host "[PASS] P0.97 PowerShell parser checks and archive fixtures passed."

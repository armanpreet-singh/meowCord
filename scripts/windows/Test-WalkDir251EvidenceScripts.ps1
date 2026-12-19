[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptNames = @(
    "Export-WalkDir251ArchiveEvidence.ps1",
    "Test-WalkDir251ArchiveEvidence.ps1",
    "Export-WalkDir251SourceEvidence.ps1",
    "Invoke-WalkDir251Evidence.ps1"
)
foreach ($name in $scriptNames) {
    $path = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required P0.91 script missing: $name"
    }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors) | Out-Null
    if ($errors.Count -gt 0) {
        throw ("PowerShell syntax error in " + $name + ": " + $errors[0].Message)
    }
}

& (Join-Path $PSScriptRoot "Test-WalkDir251ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "walkdir 2.5.1 archive fixtures failed." }
Write-Host "[PASS] P0.91 PowerShell parser checks and archive fixtures passed."

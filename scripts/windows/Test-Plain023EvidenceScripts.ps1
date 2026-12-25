[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$names = @(
    "Export-Plain023ArchiveEvidence.ps1",
    "Export-Plain023SourceEvidence.ps1",
    "Invoke-Plain023Evidence.ps1",
    "Test-Plain023ArchiveEvidence.ps1",
    "Test-Plain023EvidenceScripts.ps1"
)
foreach ($scriptName in $names) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.105 script missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in " + $scriptName + ": " + $errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-Plain023ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "plain archive regression fixtures failed." }
Write-Host "[PASS] P0.105 PowerShell parser and archive fixtures passed."

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$scriptNames = @("Export-Filetime0230ArchiveEvidence.ps1","Export-Filetime0230SourceEvidence.ps1","Test-Filetime0230ArchiveEvidence.ps1","Invoke-Filetime0230Evidence.ps1")
foreach ($name in $scriptNames) {
    $path = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.98 script missing: $name" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in " + $name + ": " + $errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-Filetime0230ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "filetime 0.2.30 archive fixtures failed." }
Write-Host "[PASS] P0.98 PowerShell parser checks and archive fixtures passed."

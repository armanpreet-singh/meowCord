[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$names=@("Export-Fnv107ArchiveEvidence.ps1","Test-Fnv107ArchiveEvidence.ps1","Export-Fnv107SourceEvidence.ps1","Invoke-Fnv107Evidence.ps1")
foreach($scriptName in $names){
 $path=Join-Path $PSScriptRoot $scriptName
 if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Required P0.85 script missing: $scriptName"}
 $tokens=$null;$errors=$null
 [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)|Out-Null
 if($errors.Count -gt 0){throw ("PowerShell syntax error in "+$scriptName+": "+$errors[0].Message)}
}
& (Join-Path $PSScriptRoot "Test-Fnv107ArchiveEvidence.ps1")
if($LASTEXITCODE -ne 0){throw "fnv archive fixtures failed."}
Write-Host "[PASS] P0.85 script parser and archive fixtures passed."

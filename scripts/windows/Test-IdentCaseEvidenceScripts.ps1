[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$names=@("Export-IdentCaseArchiveEvidence.ps1","Test-IdentCaseArchiveEvidence.ps1","Export-IdentCaseSourceEvidence.ps1","Invoke-IdentCaseEvidence.ps1")
foreach($scriptName in $names){
 $path=Join-Path $PSScriptRoot $scriptName
 if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Required P0.88 script missing: $scriptName"}
 $tokens=$null;$errors=$null
 [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)|Out-Null
 if($errors.Count -gt 0){throw ("PowerShell syntax error in "+$scriptName+": "+$errors[0].Message)}
}
& (Join-Path $PSScriptRoot "Test-IdentCaseArchiveEvidence.ps1")
if($LASTEXITCODE -ne 0){throw "ident_case archive fixtures failed."}
Write-Host "[PASS] P0.88 script parser and archive fixtures passed."

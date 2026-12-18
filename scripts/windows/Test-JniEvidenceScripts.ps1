[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$names=@("Export-JniArchiveEvidence.ps1","Test-JniArchiveEvidence.ps1","Export-JniSourceEvidence.ps1","Invoke-JniEvidence.ps1")
foreach($scriptName in $names){
 $path=Join-Path $PSScriptRoot $scriptName
 if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Required P0.89 script missing: $scriptName"}
 $tokens=$null;$errors=$null
 [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)|Out-Null
 if($errors.Count -gt 0){throw ("PowerShell syntax error in "+$scriptName+": "+$errors[0].Message)}
}
& (Join-Path $PSScriptRoot "Test-JniArchiveEvidence.ps1")
if($LASTEXITCODE -ne 0){throw "jni archive fixtures failed."}
Write-Host "[PASS] P0.89 script parser and archive fixtures passed."

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$names=@("Export-Fs2ArchiveEvidence.ps1","Test-Fs2ArchiveEvidence.ps1","Export-Fs2SourceEvidence.ps1","Invoke-Fs2Evidence.ps1")
foreach($scriptName in $names){
 $path=Join-Path $PSScriptRoot $scriptName
 if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Required P0.87 script missing: $scriptName"}
 $tokens=$null;$errors=$null
 [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)|Out-Null
 if($errors.Count -gt 0){throw ("PowerShell syntax error in "+$scriptName+": "+$errors[0].Message)}
}
& (Join-Path $PSScriptRoot "Test-Fs2ArchiveEvidence.ps1")
if($LASTEXITCODE -ne 0){throw "fs2 archive fixtures failed."}
Write-Host "[PASS] P0.87 script parser and archive fixtures passed."

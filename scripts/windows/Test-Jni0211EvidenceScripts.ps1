[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$names=@(
 "Export-Jni0211ArchiveEvidence.ps1",
 "Test-Jni0211ArchiveEvidence.ps1",
 "Export-Jni0211SourceEvidence.ps1",
 "Invoke-Jni0211Evidence.ps1"
)
foreach($name in $names){
 $path=Join-Path $PSScriptRoot $name
 if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Required P0.89 script missing: $name"}
 $tokens=$null;$errors=$null
 [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)|Out-Null
 if($errors.Count -gt 0){throw ("PowerShell syntax error in "+$name+": "+$errors[0].Message)}
}
& (Join-Path $PSScriptRoot "Test-Jni0211ArchiveEvidence.ps1")
if($LASTEXITCODE -ne 0){throw "JNI 0.21.1 archive fixtures failed."}
Write-Host "[PASS] P0.89 script parser and archive fixtures passed."

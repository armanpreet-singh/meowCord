[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$names=@("Export-ScopedTlsHkt015ArchiveEvidence.ps1","Export-ScopedTlsHkt015SourceEvidence.ps1","Invoke-ScopedTlsHkt015Evidence.ps1","Test-ScopedTlsHkt015ArchiveEvidence.ps1","Test-ScopedTlsHkt015EvidenceScripts.ps1")
foreach($name in $names){
 $path=Join-Path $PSScriptRoot $name
 if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Required P0.109 script missing: $name"}
 $tokens=$null;$errors=$null
 [Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)|Out-Null
 if($errors.Count -gt 0){throw ("PowerShell syntax error in "+$name+": "+$errors[0].Message)}
}
& (Join-Path $PSScriptRoot "Test-ScopedTlsHkt015ArchiveEvidence.ps1")
if($LASTEXITCODE -ne 0){throw "scoped-tls-hkt archive fixtures failed."}
Write-Host "[PASS] P0.109 PowerShell parser and archive fixtures passed."

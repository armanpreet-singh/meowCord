[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter=Join-Path $PSScriptRoot "Export-SlintHelperWorkspaceSourceEvidence.ps1"
if(-not(Test-Path -LiteralPath $exporter -PathType Leaf)){throw "Slint helper source exporter not found: $exporter"}

function Assert-Equal { param([object]$Actual,[object]$Expected,[string]$Description);if([string]$Actual -cne [string]$Expected){throw "$Description failed. Expected '$Expected'; got '$Actual'."} }
function Get-GitBlobSha1 {
 param([Parameter(Mandatory=$true)][byte[]]$ContentBytes)
 $prefix=[System.Text.Encoding]::ASCII.GetBytes(("blob {0}" -f $ContentBytes.Length)+[char]0)
 $payload=New-Object byte[] ($prefix.Length+$ContentBytes.Length)
 [System.Buffer]::BlockCopy($prefix,0,$payload,0,$prefix.Length)
 [System.Buffer]::BlockCopy($ContentBytes,0,$payload,$prefix.Length,$ContentBytes.Length)
 $algorithm=[System.Security.Cryptography.SHA1]::Create()
 try{return ([System.BitConverter]::ToString($algorithm.ComputeHash($payload))).Replace("-","").ToLowerInvariant()}finally{$algorithm.Dispose()}
}
function Get-Sha256 { param([string]$Path);return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }

$temp=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-slint-helper-source-test-"+[guid]::NewGuid().ToString("N"))
$source=Join-Path $temp "source"
$output=Join-Path $temp "output"
$negative=Join-Path $temp "negative"
$expectedPath=Join-Path $temp "expected.csv"
New-Item -ItemType Directory -Path $source -Force|Out-Null
try{
 $nl=[System.Environment]::NewLine
 $files=@(
  [pscustomobject]@{Path="LICENSES/MIT.txt";Type="ALTERNATIVE_LICENSE_TEXT";Name="";Version="";Content="Synthetic MIT text"+$nl},
  [pscustomobject]@{Path="LICENSES/Apache-2.0.txt";Type="ALTERNATIVE_LICENSE_TEXT";Name="";Version="";Content="Synthetic Apache text"+$nl},
  [pscustomobject]@{Path="helper_crates/const-field-offset/Cargo.toml";Type="PACKAGE_MANIFEST";Name="const-field-offset";Version="0.2.1";Content='[package]'+$nl+'name = "const-field-offset"'+$nl+'version = "0.2.1"'+$nl+'license = "MIT OR Apache-2.0"'+$nl},
  [pscustomobject]@{Path="helper_crates/const-field-offset/macro/Cargo.toml";Type="PACKAGE_MANIFEST";Name="const-field-offset-macro";Version="0.2.1";Content='[package]'+$nl+'name = "const-field-offset-macro"'+$nl+'version = "0.2.1"'+$nl+'license = "MIT OR Apache-2.0"'+$nl},
  [pscustomobject]@{Path="helper_crates/vtable/Cargo.toml";Type="PACKAGE_MANIFEST";Name="vtable";Version="0.5.1";Content='[package]'+$nl+'name = "vtable"'+$nl+'version = "0.5.1"'+$nl+'license = "MIT OR Apache-2.0"'+$nl},
  [pscustomobject]@{Path="helper_crates/vtable/macro/Cargo.toml";Type="PACKAGE_MANIFEST";Name="vtable-macro";Version="0.5.1";Content='[package]'+$nl+'name = "vtable-macro"'+$nl+'version = "0.5.1"'+$nl+'license = "MIT OR Apache-2.0"'+$nl}
 )
 $expected=New-Object System.Collections.Generic.List[object]
 $utf8=[System.Text.UTF8Encoding]::new($false)
 foreach($item in $files){
   $path=Join-Path $source $item.Path.Replace("/",[System.IO.Path]::DirectorySeparatorChar)
   New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force|Out-Null
   [System.IO.File]::WriteAllText($path,$item.Content,$utf8)
   $bytes=[System.IO.File]::ReadAllBytes($path)
   $expected.Add([pscustomobject]@{Path=$item.Path;EvidenceType=$item.Type;ExpectedGitBlobSha1=(Get-GitBlobSha1 -ContentBytes $bytes);ExpectedSizeBytes=[int64]$bytes.Length;PackageName=$item.Name;PackageVersion=$item.Version})
 }
 $expected|Export-Csv -LiteralPath $expectedPath -NoTypeInformation -Encoding UTF8
 & $exporter -SourceRoot $source -ExpectedSourceManifestPath $expectedPath -OutputDirectory $output
 $recordsPath=Join-Path $output "slint-helper-workspace-source-evidence.csv"
 $hashPath=Join-Path $output "slint-helper-workspace-source-sha256.csv"
 foreach($p in @($recordsPath,$hashPath)){if(-not(Test-Path -LiteralPath $p -PathType Leaf)){throw "Missing Slint source output: $p"}}
 $records=@(Import-Csv -LiteralPath $recordsPath)
 $hashes=@(Import-Csv -LiteralPath $hashPath)
 Assert-Equal $records.Count 6 "Source provenance record count"
 Assert-Equal @($records|Where-Object{$_.EvidenceType -eq "ALTERNATIVE_LICENSE_TEXT"}).Count 2 "Alternative license text count"
 Assert-Equal @($records|Where-Object{$_.EvidenceType -eq "PACKAGE_MANIFEST"}).Count 4 "Package manifest count"
 foreach($record in $records){
   $path=Join-Path (Join-Path $output "slint-helper-source-evidence") $record.SourcePath.Replace("/",[System.IO.Path]::DirectorySeparatorChar)
   if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Captured source file missing: $path"}
   Assert-Equal (Get-GitBlobSha1 -ContentBytes ([System.IO.File]::ReadAllBytes($path))) $record.ActualGitBlobSha1 "Git blob SHA-1 for $($record.SourcePath)"
   Assert-Equal (Get-Sha256 -Path $path) $record.Sha256 "Source SHA-256 for $($record.SourcePath)"
   Assert-Equal (Get-Item -LiteralPath $path).Length ([int64]$record.SizeBytes) "Source byte size for $($record.SourcePath)"
 }
 foreach($record in $hashes){
   $path=Join-Path $output $record.RelativePath.Replace("/",[System.IO.Path]::DirectorySeparatorChar)
   if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Manifest file missing: $path"}
   Assert-Equal (Get-Sha256 -Path $path) $record.Sha256 "Manifest SHA-256 for $($record.RelativePath)"
   Assert-Equal (Get-Item -LiteralPath $path).Length ([int64]$record.SizeBytes) "Manifest size for $($record.RelativePath)"
 }
 $tamper=Join-Path $source "helper_crates/vtable/Cargo.toml"
 [System.IO.File]::AppendAllText($tamper,"# changed"+$nl,$utf8)
 $rejected=$false
 try{& $exporter -SourceRoot $source -ExpectedSourceManifestPath $expectedPath -OutputDirectory $negative}catch{$rejected=$true}
 if(-not $rejected){throw "Exporter accepted a member manifest changed after the expected blob identity was recorded."}
 Write-Host "[PASS] Captured two alternative license texts and four exact Slint helper manifests."
 Write-Host "[PASS] Verified Git blob identities, sizes and SHA-256 values for all six source files."
 Write-Host "[PASS] Verified MIT OR Apache-2.0 expressions for all four member manifests."
 Write-Host "[PASS] Independently verified the compact source evidence manifest."
 Write-Host "[PASS] Rejected source bytes mutated after the pinned identity manifest was created."
}finally{
 if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}
}

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$exporter=Join-Path $PSScriptRoot "Export-Jni0211ArchiveEvidence.ps1"
$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if($null -eq $tar){throw "tar.exe is required for JNI archive fixtures."}
function Write-Utf8([string]$Path,[string]$Text){
 New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force|Out-Null
 [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Hash([string]$Path){(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}
function New-Jni0211Archive([string]$Root,[string]$Output,[string]$License,[bool]$IncludeVcs=$true,[bool]$IncludeMit=$true){
 $p=Join-Path $Root "jni-0.21.1"
 $manifest=@(
  "[package]",
  'name = "jni"',
  'version = "0.21.1"',
  'repository = "https://github.com/jni-rs/jni-rs"',
  ('license = "'+$License+'"')
 ) -join [Environment]::NewLine
 $manifest += [Environment]::NewLine
 Write-Utf8 (Join-Path $p "Cargo.toml") $manifest
 Write-Utf8 (Join-Path $p "Cargo.toml.orig") $manifest
 Write-Utf8 (Join-Path $p "LICENSE-APACHE") "Apache fixture text"
 if($IncludeMit){Write-Utf8 (Join-Path $p "LICENSE-MIT") "MIT fixture text"}
 Write-Utf8 (Join-Path $p "README.md") "Licensed under either Apache or MIT at your option."
 Write-Utf8 (Join-Path $p ".gitignore") "target/"
 Write-Utf8 (Join-Path $p "src/lib.rs") "pub fn fixture() {}"
 if($IncludeVcs){
  $vcs=@{git=@{sha1="09a5911358ffa846b5c85451c050a0e64669e863"};path_in_vcs=""}
  Write-Utf8 (Join-Path $p ".cargo_vcs_info.json") (($vcs|ConvertTo-Json -Depth 4)+[Environment]::NewLine)
 }
 $archive=Join-Path $Output "jni-0.21.1.crate"
 New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force|Out-Null
 & $tar.Source -czf $archive -C $Root "jni-0.21.1"
 if($LASTEXITCODE -ne 0){throw "JNI fixture archive creation failed."}
 return $archive
}
function ExpectFailure([scriptblock]$Action,[string]$Name){
 $failed=$false
 try{& $Action}catch{$failed=$true}
 if(-not $failed){throw "Negative fixture did not reject $Name."}
}
$temp=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-jni0211-test-"+[guid]::NewGuid().ToString("N"))
try{
 $cache=Join-Path $temp "cache";New-Item -ItemType Directory -Path $cache -Force|Out-Null
 $a=New-Jni0211Archive (Join-Path $temp "src") $cache "MIT/Apache-2.0"
 $hash=Hash $a
 $lock=Join-Path $temp "Cargo.lock"
 $lockText=@"
[[package]]
name = "jni"
version = "0.21.1"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$hash"

"@
 Write-Utf8 $lock $lockText
 $out=Join-Path $temp "out"
 & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture @{jni=$hash}
 if($LASTEXITCODE -ne 0){throw "Positive JNI 0.21.1 archive fixture failed."}
 $record=@(Import-Csv (Join-Path $out "jni-crate-archive.csv"))
 if($record.Count -ne 1 -or $record[0].Package -cne "jni" -or $record[0].Version -cne "0.21.1" -or
    $record[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $record[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $record[0].LicenseNoticeCandidateCount -ne "2" -or
    $record[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $record[0].CargoVcsMetadataPresent -cne "True" -or
    $record[0].VcsCommit -cne "09a5911358ffa846b5c85451c050a0e64669e863" -or
    -not [string]::IsNullOrWhiteSpace([string]$record[0].VcsPathInRepository)){
    throw "Positive JNI fixture failed raw slash, dual-license or VCS metadata assertions."
 }
 $badLock=Join-Path $temp "bad-Cargo.lock"
 Write-Utf8 $badLock (($lockText -replace [regex]::Escape($hash),("0"*64)))
 ExpectFailure { & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-checksum") -ExpectedChecksumForFixture @{jni=$hash} } "Cargo.lock checksum mismatch"
 $wrongCache=Join-Path $temp "wrong-cache";New-Item -ItemType Directory -Path $wrongCache -Force|Out-Null
 $wrong=New-Jni0211Archive (Join-Path $temp "wrong-src") $wrongCache "MIT OR Apache-2.0"
 $wrongHash=Hash $wrong
 $wrongLock=Join-Path $temp "wrong-Cargo.lock"
 Write-Utf8 $wrongLock (($lockText -replace [regex]::Escape($hash),$wrongHash))
 ExpectFailure { & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license") -ExpectedChecksumForFixture @{jni=$wrongHash} } "changed raw license expression"
 $noVcsCache=Join-Path $temp "no-vcs-cache";New-Item -ItemType Directory -Path $noVcsCache -Force|Out-Null
 $noVcs=New-Jni0211Archive (Join-Path $temp "no-vcs-src") $noVcsCache "MIT/Apache-2.0" $false
 $noVcsHash=Hash $noVcs
 $noVcsLock=Join-Path $temp "no-vcs-Cargo.lock"
 Write-Utf8 $noVcsLock (($lockText -replace [regex]::Escape($hash),$noVcsHash))
 $noVcsOut=Join-Path $temp "no-vcs-out"
 & $exporter -CargoLockPath $noVcsLock -RegistryCacheRoot $noVcsCache -OutputDirectory $noVcsOut -ExpectedChecksumForFixture @{jni=$noVcsHash}
 if($LASTEXITCODE -ne 0){throw "JNI absent-VCS fixture did not complete."}
 $noVcsRecord=@(Import-Csv (Join-Path $noVcsOut "jni-crate-archive.csv"))
 if($noVcsRecord[0].CargoVcsMetadataPresent -cne "False" -or
    -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsCommit) -or
    -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsPathInRepository)){
    throw "JNI absent-VCS fixture did not preserve empty VCS fields."
 }
 $missingMitCache=Join-Path $temp "missing-mit-cache";New-Item -ItemType Directory -Path $missingMitCache -Force|Out-Null
 $missingMit=New-Jni0211Archive (Join-Path $temp "missing-mit-src") $missingMitCache "MIT/Apache-2.0" $true $false
 $missingHash=Hash $missingMit
 $missingLock=Join-Path $temp "missing-mit-Cargo.lock"
 Write-Utf8 $missingLock (($lockText -replace [regex]::Escape($hash),$missingHash))
 ExpectFailure { & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingMitCache -OutputDirectory (Join-Path $temp "missing-mit-out") -ExpectedChecksumForFixture @{jni=$missingHash} } "missing package-local MIT license file"
 Write-Host "[PASS] JNI 0.21.1 archive fixture captures both license texts and the pinned v0.21.1 VCS commit."
 Write-Host "[PASS] JNI archive fixture records VCS metadata absence without inventing commit or path values."
 Write-Host "[PASS] JNI negative fixtures reject checksum drift, raw-license drift and a missing dual-license candidate."
}
finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}}

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$exporter=Join-Path $PSScriptRoot "Export-SameFile106ArchiveEvidence.ps1"
$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if($null -eq $tar){throw "tar.exe is required for same-file archive fixtures."}
function Write-Utf8([string]$Path,[string]$Text){
 New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force|Out-Null
 [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Hash([string]$Path){(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}
function New-SameFile106Archive([string]$Root,[string]$Output,[string]$License,[bool]$IncludeVcs=$true,[bool]$IncludeUnlicense=$true){
 $p=Join-Path $Root "same-file-1.0.6"
 $manifest=@(
  "[package]",
  'name = "same-file"',
  'version = "1.0.6"',
  'repository = "https://github.com/BurntSushi/same-file"',
  ('license = "'+$License+'"')
 ) -join [Environment]::NewLine
 $manifest += [Environment]::NewLine
 Write-Utf8 (Join-Path $p "Cargo.toml") $manifest
 Write-Utf8 (Join-Path $p "Cargo.toml.orig") $manifest
 Write-Utf8 (Join-Path $p "COPYING") "Dual-licensed under Unlicense and MIT. You may use this code under either license."
 Write-Utf8 (Join-Path $p "LICENSE-MIT") "MIT fixture text"
 if($IncludeUnlicense){Write-Utf8 (Join-Path $p "UNLICENSE") "Unlicense fixture text"}
 Write-Utf8 (Join-Path $p "README.md") "Dual-licensed under MIT or the UNLICENSE."
 Write-Utf8 (Join-Path $p ".gitignore") "target/"
 Write-Utf8 (Join-Path $p "src/lib.rs") "pub fn fixture() {}"
 if($IncludeVcs){
  $vcs=@{git=@{sha1="5799cd323b8eefd17a089c950dac113f66c89c9e"};path_in_vcs=""}
  Write-Utf8 (Join-Path $p ".cargo_vcs_info.json") (($vcs|ConvertTo-Json -Depth 4)+[Environment]::NewLine)
 }
 $archive=Join-Path $Output "same-file-1.0.6.crate"
 New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force|Out-Null
 & $tar.Source -czf $archive -C $Root "same-file-1.0.6"
 if($LASTEXITCODE -ne 0){throw "same-file fixture archive creation failed."}
 return $archive
}
function ExpectFailure([scriptblock]$Action,[string]$Name){
 $failed=$false
 try{& $Action}catch{$failed=$true}
 if(-not $failed){throw "Negative fixture did not reject $Name."}
}
$temp=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-same-file106-test-"+[guid]::NewGuid().ToString("N"))
try{
 $cache=Join-Path $temp "cache";New-Item -ItemType Directory -Path $cache -Force|Out-Null
 $a=New-SameFile106Archive (Join-Path $temp "src") $cache "Unlicense/MIT"
 $hash=Hash $a
 $lock=Join-Path $temp "Cargo.lock"
 $lockText=@"
[[package]]
name = "same-file"
version = "1.0.6"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$hash"

"@
 Write-Utf8 $lock $lockText
 $out=Join-Path $temp "out"
 & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture @{"same-file"=$hash}
 if($LASTEXITCODE -ne 0){throw "Positive same-file 1.0.6 archive fixture failed."}
 $record=@(Import-Csv (Join-Path $out "same-file-crate-archive.csv"))
 if($record.Count -ne 1 -or $record[0].Package -cne "same-file" -or $record[0].Version -cne "1.0.6" -or
    $record[0].LicenseExpressionOriginal -cne "Unlicense/MIT" -or
    $record[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $record[0].LicenseNoticeCandidateCount -ne "3" -or
    $record[0].LicenseNoticeCandidatePaths -cne "COPYING;LICENSE-MIT;UNLICENSE" -or
    $record[0].CargoVcsMetadataPresent -cne "True" -or
    $record[0].VcsCommit -cne "5799cd323b8eefd17a089c950dac113f66c89c9e" -or
    -not [string]::IsNullOrWhiteSpace([string]$record[0].VcsPathInRepository)){
    throw "Positive same-file fixture failed raw slash, triple-license or VCS metadata assertions."
 }
 $badLock=Join-Path $temp "bad-Cargo.lock"
 Write-Utf8 $badLock (($lockText -replace [regex]::Escape($hash),("0"*64)))
 ExpectFailure { & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-checksum") -ExpectedChecksumForFixture @{"same-file"=$hash} } "Cargo.lock checksum mismatch"
 $wrongCache=Join-Path $temp "wrong-cache";New-Item -ItemType Directory -Path $wrongCache -Force|Out-Null
 $wrong=New-SameFile106Archive (Join-Path $temp "wrong-src") $wrongCache "MIT OR Unlicense"
 $wrongHash=Hash $wrong
 $wrongLock=Join-Path $temp "wrong-Cargo.lock"
 Write-Utf8 $wrongLock (($lockText -replace [regex]::Escape($hash),$wrongHash))
 ExpectFailure { & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license") -ExpectedChecksumForFixture @{"same-file"=$wrongHash} } "changed raw license expression"
 $noVcsCache=Join-Path $temp "no-vcs-cache";New-Item -ItemType Directory -Path $noVcsCache -Force|Out-Null
 $noVcs=New-SameFile106Archive (Join-Path $temp "no-vcs-src") $noVcsCache "Unlicense/MIT" $false
 $noVcsHash=Hash $noVcs
 $noVcsLock=Join-Path $temp "no-vcs-Cargo.lock"
 Write-Utf8 $noVcsLock (($lockText -replace [regex]::Escape($hash),$noVcsHash))
 $noVcsOut=Join-Path $temp "no-vcs-out"
 & $exporter -CargoLockPath $noVcsLock -RegistryCacheRoot $noVcsCache -OutputDirectory $noVcsOut -ExpectedChecksumForFixture @{"same-file"=$noVcsHash}
 if($LASTEXITCODE -ne 0){throw "same-file absent-VCS fixture did not complete."}
 $noVcsRecord=@(Import-Csv (Join-Path $noVcsOut "same-file-crate-archive.csv"))
 if($noVcsRecord[0].CargoVcsMetadataPresent -cne "False" -or
    -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsCommit) -or
    -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsPathInRepository)){
    throw "same-file absent-VCS fixture did not preserve empty VCS fields."
 }
 $missingLicenseCache=Join-Path $temp "missing-unlicense-cache";New-Item -ItemType Directory -Path $missingLicenseCache -Force|Out-Null
 $missingLicense=New-SameFile106Archive (Join-Path $temp "missing-unlicense-src") $missingLicenseCache "Unlicense/MIT" $true $false
 $missingHash=Hash $missingLicense
 $missingLock=Join-Path $temp "missing-unlicense-Cargo.lock"
 Write-Utf8 $missingLock (($lockText -replace [regex]::Escape($hash),$missingHash))
 ExpectFailure { & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingLicenseCache -OutputDirectory (Join-Path $temp "missing-unlicense-out") -ExpectedChecksumForFixture @{"same-file"=$missingHash} } "missing package-local UNLICENSE text"
 Write-Host "[PASS] same-file 1.0.6 archive fixture captures COPYING, LICENSE-MIT and UNLICENSE with pinned VCS metadata."
 Write-Host "[PASS] same-file absent-VCS fixture records empty commit/path without inventing provenance."
 Write-Host "[PASS] same-file negative fixtures reject checksum drift, raw-license drift and a missing triple-license candidate."
}
finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}}

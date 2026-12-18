[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$exporter=Join-Path $PSScriptRoot "Export-Fs2ArchiveEvidence.ps1"
$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if($null -eq $tar){throw "tar.exe is required for fs2 fixtures."}
function Write-Utf8([string]$Path,[string]$Text){
 New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force|Out-Null
 [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Hash([string]$Path){(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}
function New-Fs2Archive([string]$Root,[string]$Output,[string]$License){
 $p=Join-Path $Root "fs2-0.4.3"
 $manifest=@("[package]",'name = "fs2"','version = "0.4.3"','repository = "https://github.com/danburkert/fs2-rs"',('license = "'+$License+'"')) -join [Environment]::NewLine
 $manifest += [Environment]::NewLine
 Write-Utf8 (Join-Path $p "Cargo.toml") $manifest
 Write-Utf8 (Join-Path $p "Cargo.toml.orig") $manifest
 Write-Utf8 (Join-Path $p "lib.rs") "pub fn fixture() {}"
 Write-Utf8 (Join-Path $p "LICENSE-APACHE") "Apache fixture text"
 Write-Utf8 (Join-Path $p "LICENSE-MIT") "MIT fixture text"
 $archive=Join-Path $Output "fs2-0.4.3.crate"
 New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force|Out-Null
 & $tar.Source -czf $archive -C $Root "fs2-0.4.3"
 if($LASTEXITCODE -ne 0){throw "Fixture archive creation failed."}
 return $archive
}
function ExpectFailure([scriptblock]$Action,[string]$Name){
 $failed=$false
 try{& $Action}catch{$failed=$true}
 if(-not $failed){throw "Negative fixture did not reject $Name."}
}
$temp=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-fs2107-test-"+[guid]::NewGuid().ToString("N"))
try{
 $root=Join-Path $temp "src";$cache=Join-Path $temp "cache";$out=Join-Path $temp "out"
 New-Item -ItemType Directory -Path $cache -Force|Out-Null
 $a=New-Fs2Archive $root $cache "MIT/Apache-2.0"
 $hash=Hash $a
 $lock=Join-Path $temp "Cargo.lock"
 $lockText = @"
[[package]]
name = "fs2"
version = "0.4.3"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$hash"

"@
 Write-Utf8 $lock $lockText
 & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture @{fs2=$hash}
 if($LASTEXITCODE -ne 0){throw "Positive fs2 archive fixture failed."}
 $record=@(Import-Csv (Join-Path $out "fs2-crate-archive.csv"))
 if($record.Count -ne 1 -or $record[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $record[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $record[0].LicenseNoticeCandidateCount -ne "2" -or
    $record[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $record[0].CargoVcsMetadataPresent -cne "False" -or
    -not [string]::IsNullOrWhiteSpace([string]$record[0].VcsCommit)){throw "Positive fixture failed raw license, candidate path or absent Cargo VCS metadata assertions."}
 $bad=Join-Path $temp "bad.lock"
 Write-Utf8 $bad ((Get-Content -LiteralPath $lock -Raw) -replace [regex]::Escape($hash),("0"*64))
 ExpectFailure {& $exporter -CargoLockPath $bad -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad") -ExpectedChecksumForFixture @{fs2=$hash}} "a Cargo.lock checksum mismatch"
 $wrongCache=Join-Path $temp "wrong-cache";New-Item -ItemType Directory -Path $wrongCache -Force|Out-Null
 $wrong=New-Fs2Archive (Join-Path $temp "wrong-src") $wrongCache "Apache-2.0 OR MIT"
 $wrongHash=Hash $wrong
 $wrongLock=Join-Path $temp "wrong.lock"
 $wrongLockText = (Get-Content -LiteralPath $lock -Raw) -replace [regex]::Escape($hash),$wrongHash
 Write-Utf8 $wrongLock $wrongLockText
 ExpectFailure {& $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong") -ExpectedChecksumForFixture @{fs2=$wrongHash}} "a changed original license string"
 Write-Host "[PASS] fs2 positive archive fixture captures both license files and raw slash metadata."
 Write-Host "[PASS] fs2 negative fixtures reject checksum and license metadata drift."
}
finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}}

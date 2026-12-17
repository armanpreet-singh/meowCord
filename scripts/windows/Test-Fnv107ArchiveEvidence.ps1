[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$exporter=Join-Path $PSScriptRoot "Export-Fnv107ArchiveEvidence.ps1"
$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if($null -eq $tar){throw "tar.exe is required for fnv fixtures."}
function Write-Utf8([string]$Path,[string]$Text){
 New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force|Out-Null
 [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Hash([string]$Path){(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}
function New-FnvArchive([string]$Root,[string]$Output,[string]$License){
 $p=Join-Path $Root "fnv-1.0.7"
 $manifest=@("[package]",'name = "fnv"','version = "1.0.7"','repository = "https://github.com/servo/rust-fnv"',('license = "'+$License+'"')) -join [Environment]::NewLine
 $manifest += [Environment]::NewLine
 Write-Utf8 (Join-Path $p "Cargo.toml") $manifest
 Write-Utf8 (Join-Path $p "Cargo.toml.orig") $manifest
 Write-Utf8 (Join-Path $p "lib.rs") "pub fn fixture() {}"
 Write-Utf8 (Join-Path $p "LICENSE-APACHE") "Apache fixture text"
 Write-Utf8 (Join-Path $p "LICENSE-MIT") "MIT fixture text"
 $vcs=@{git=@{sha1="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"}}
 Write-Utf8 (Join-Path $p ".cargo_vcs_info.json") (($vcs|ConvertTo-Json -Depth 4)+[Environment]::NewLine)
 $archive=Join-Path $Output "fnv-1.0.7.crate"
 New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force|Out-Null
 & $tar.Source -czf $archive -C $Root "fnv-1.0.7"
 if($LASTEXITCODE -ne 0){throw "Fixture archive creation failed."}
 return $archive
}
function ExpectFailure([scriptblock]$Action,[string]$Name){
 $failed=$false
 try{& $Action}catch{$failed=$true}
 if(-not $failed){throw "Negative fixture did not reject $Name."}
}
$temp=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-fnv107-test-"+[guid]::NewGuid().ToString("N"))
try{
 $root=Join-Path $temp "src";$cache=Join-Path $temp "cache";$out=Join-Path $temp "out"
 New-Item -ItemType Directory -Path $cache -Force|Out-Null
 $a=New-FnvArchive $root $cache "Apache-2.0 / MIT"
 $hash=Hash $a
 $lock=Join-Path $temp "Cargo.lock"
 $lockText = @"
[[package]]
name = "fnv"
version = "1.0.7"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$hash"

"@
 Write-Utf8 $lock $lockText
 & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture @{fnv=$hash}
 if($LASTEXITCODE -ne 0){throw "Positive fnv archive fixture failed."}
 $record=@(Import-Csv (Join-Path $out "fnv-crate-archive.csv"))
 if($record.Count -ne 1 -or $record[0].LicenseExpressionOriginal -cne "Apache-2.0 / MIT" -or
    $record[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $record[0].LicenseNoticeCandidateCount -ne "2"){throw "Positive fixture failed legacy-expression/license-file assertions."}
 $bad=Join-Path $temp "bad.lock"
 Write-Utf8 $bad ((Get-Content -LiteralPath $lock -Raw) -replace [regex]::Escape($hash),("0"*64))
 ExpectFailure {& $exporter -CargoLockPath $bad -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad") -ExpectedChecksumForFixture @{fnv=$hash}} "a Cargo.lock checksum mismatch"
 $wrongCache=Join-Path $temp "wrong-cache";New-Item -ItemType Directory -Path $wrongCache -Force|Out-Null
 $wrong=New-FnvArchive (Join-Path $temp "wrong-src") $wrongCache "Apache-2.0 OR MIT"
 $wrongHash=Hash $wrong
 $wrongLock=Join-Path $temp "wrong.lock"
 $wrongLockText = (Get-Content -LiteralPath $lock -Raw) -replace [regex]::Escape($hash),$wrongHash
 Write-Utf8 $wrongLock $wrongLockText
 ExpectFailure {& $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong") -ExpectedChecksumForFixture @{fnv=$wrongHash}} "a changed original license string"
 Write-Host "[PASS] fnv positive archive fixture captures both license files and raw slash metadata."
 Write-Host "[PASS] fnv negative fixtures reject checksum and license metadata drift."
}
finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}}

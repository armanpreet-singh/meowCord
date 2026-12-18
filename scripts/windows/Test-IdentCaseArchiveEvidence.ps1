[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$exporter=Join-Path $PSScriptRoot "Export-IdentCaseArchiveEvidence.ps1"
$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if($null -eq $tar){throw "tar.exe is required for ident_case fixtures."}
function Write-Utf8([string]$Path,[string]$Text){
 New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force|Out-Null
 [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Hash([string]$Path){(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}
function New-IdentCaseArchive([string]$Root,[string]$Output,[string]$License,[bool]$IncludeVcs=$true){
 $p=Join-Path $Root "ident_case-1.0.1"
 $manifest=@("[package]",'name = "ident_case"','version = "1.0.1"','repository = "https://github.com/TedDriggs/ident_case"',('license = "'+$License+'"')) -join [Environment]::NewLine
 $manifest += [Environment]::NewLine
 Write-Utf8 (Join-Path $p "Cargo.toml") $manifest
 Write-Utf8 (Join-Path $p "Cargo.toml.orig") $manifest
 Write-Utf8 (Join-Path $p "LICENSE") "MIT fixture text"
 Write-Utf8 (Join-Path $p "README.md") "A minimal identifier case crate."
 Write-Utf8 (Join-Path $p ".gitignore") "target/`n"
 Write-Utf8 (Join-Path $p ".travis.yml") "language: rust`n"
 Write-Utf8 (Join-Path $p "CHANGELOG.md") "1.0.1`n"
 Write-Utf8 (Join-Path $p "src/lib.rs") "pub fn fixture() {}"
 if($IncludeVcs){$vcs=@{git=@{sha1="bf0d863e3006b40a0d923a81d7b2dd2db1136c2c"}};Write-Utf8 (Join-Path $p ".cargo_vcs_info.json") (($vcs|ConvertTo-Json -Depth 4)+[Environment]::NewLine)}
 $archive=Join-Path $Output "ident_case-1.0.1.crate"
 New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force|Out-Null
 & $tar.Source -czf $archive -C $Root "ident_case-1.0.1"
 if($LASTEXITCODE -ne 0){throw "Fixture archive creation failed."}
 return $archive
}
function ExpectFailure([scriptblock]$Action,[string]$Name){
 $failed=$false
 try{& $Action}catch{$failed=$true}
 if(-not $failed){throw "Negative fixture did not reject $Name."}
}
$temp=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-ident_case107-test-"+[guid]::NewGuid().ToString("N"))
try{
 $root=Join-Path $temp "src";$cache=Join-Path $temp "cache";$out=Join-Path $temp "out"
 New-Item -ItemType Directory -Path $cache -Force|Out-Null
 $a=New-IdentCaseArchive $root $cache "MIT/Apache-2.0"
 $hash=Hash $a
 $lock=Join-Path $temp "Cargo.lock"
 $lockText = @"
[[package]]
name = "ident_case"
version = "1.0.1"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$hash"

"@
 Write-Utf8 $lock $lockText
 & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture @{ident_case=$hash}
 if($LASTEXITCODE -ne 0){throw "Positive ident_case archive fixture failed."}
 $record=@(Import-Csv (Join-Path $out "ident_case-crate-archive.csv"))
 if($record.Count -ne 1 -or $record[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $record[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $record[0].LicenseNoticeCandidateCount -ne "1" -or
    $record[0].LicenseNoticeCandidatePaths -cne "LICENSE" -or
    $record[0].CargoVcsMetadataPresent -cne "True" -or
    $record[0].VcsCommit -cne "bf0d863e3006b40a0d923a81d7b2dd2db1136c2c"){throw "Positive fixture failed raw license, MIT-only candidate or VCS metadata assertions."}
 $bad=Join-Path $temp "bad.lock"
 Write-Utf8 $bad ((Get-Content -LiteralPath $lock -Raw) -replace [regex]::Escape($hash),("0"*64))
 ExpectFailure {& $exporter -CargoLockPath $bad -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad") -ExpectedChecksumForFixture @{ident_case=$hash}} "a Cargo.lock checksum mismatch"
 $wrongCache=Join-Path $temp "wrong-cache";New-Item -ItemType Directory -Path $wrongCache -Force|Out-Null
 $wrong=New-IdentCaseArchive (Join-Path $temp "wrong-src") $wrongCache "Apache-2.0 OR MIT"
 $wrongHash=Hash $wrong
 $wrongLock=Join-Path $temp "wrong.lock"
 $wrongLockText = (Get-Content -LiteralPath $lock -Raw) -replace [regex]::Escape($hash),$wrongHash
 Write-Utf8 $wrongLock $wrongLockText
 ExpectFailure {& $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong") -ExpectedChecksumForFixture @{ident_case=$wrongHash}} "a changed original license string"
 $noVcsCache=Join-Path $temp "no-vcs-cache";New-Item -ItemType Directory -Path $noVcsCache -Force|Out-Null
 $noVcs=New-IdentCaseArchive (Join-Path $temp "no-vcs-src") $noVcsCache "MIT/Apache-2.0" $false
 $noVcsHash=Hash $noVcs
 $noVcsLock=Join-Path $temp "no-vcs.lock"
 $noVcsLockText=@"
[[package]]
name = "ident_case"
version = "1.0.1"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$noVcsHash"

"@
 Write-Utf8 $noVcsLock $noVcsLockText
 $noVcsOut=Join-Path $temp "no-vcs-out"
 & $exporter -CargoLockPath $noVcsLock -RegistryCacheRoot $noVcsCache -OutputDirectory $noVcsOut -ExpectedChecksumForFixture @{ident_case=$noVcsHash}
 if($LASTEXITCODE -ne 0){throw "Positive ident_case archive fixture without Cargo VCS metadata failed."}
 $noVcsRecord=@(Import-Csv (Join-Path $noVcsOut "ident_case-crate-archive.csv"))
 if($noVcsRecord.Count -ne 1 -or $noVcsRecord[0].CargoVcsMetadataPresent -cne "False" -or
    -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsCommit) -or
    -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsPathInRepository)){
    throw "Absent-VCS fixture did not preserve Cargo VCS metadata absence."
 }
 Write-Host "[PASS] ident_case positive archive fixture captures MIT-only LICENSE and the pinned VCS commit."
 Write-Host "[PASS] ident_case archive fixture records absent Cargo VCS metadata without inventing commit/path values."
 Write-Host "[PASS] ident_case negative fixtures reject checksum and license metadata drift."
}
finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}}

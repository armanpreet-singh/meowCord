[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
$exporter=Join-Path $PSScriptRoot "Export-ScopedTlsHkt015ArchiveEvidence.ps1";$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if($null -eq $tar){throw "tar.exe required for fixtures."}
function Write-Utf8([string]$Path,[string]$Text){New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force|Out-Null;[IO.File]::WriteAllText($Path,$Text,([Text.UTF8Encoding]::new($false)))}
function Get-Sha256([string]$Path){(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}
function New-Fixture([string]$Root,[string]$Output,[string]$License,[string]$Vcs="0123456789abcdef0123456789abcdef01234567",[string]$Repo="https://github.com/Diggsey/scoped-tls-hkt",[bool]$Apache=$true,[bool]$Mit=$true,[bool]$VcsPresent=$true){
 $pkg=Join-Path $Root "scoped-tls-hkt-0.1.5";$manifest=@("[package]",'name = "scoped-tls-hkt"','version = "0.1.5"',('repository = "'+$Repo+'"'),('license = "'+$License+'"')) -join [Environment]::NewLine;$manifest+=[Environment]::NewLine
 Write-Utf8 (Join-Path $pkg "Cargo.toml") $manifest;Write-Utf8 (Join-Path $pkg "Cargo.toml.orig") $manifest
 if($Apache){Write-Utf8 (Join-Path $pkg "LICENSE-APACHE") "Apache fixture"};if($Mit){Write-Utf8 (Join-Path $pkg "LICENSE-MIT") "MIT fixture"}
 Write-Utf8 (Join-Path $pkg "README.md") "Licensed under either Apache License 2.0 or MIT at your option.";Write-Utf8 (Join-Path $pkg "src\lib.rs") "pub fn fixture() {}"
 if($VcsPresent){$v=@{git=@{sha1=$Vcs};path_in_vcs=""};Write-Utf8 (Join-Path $pkg ".cargo_vcs_info.json") (($v|ConvertTo-Json -Depth 4)+[Environment]::NewLine)}
 $archive=Join-Path $Output "scoped-tls-hkt-0.1.5.crate";New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force|Out-Null;& $tar.Source -czf $archive -C $Root "scoped-tls-hkt-0.1.5";if($LASTEXITCODE -ne 0){throw "Fixture tar failed."};return $archive
}
function New-Lock([string]$Hash){@"
[[package]]
name = "scoped-tls-hkt"
version = "0.1.5"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Hash"

"@}
function Expect-Failure([scriptblock]$Action,[string]$Description){$failed=$false;try{& $Action}catch{$failed=$true};if(-not $failed){throw "Negative fixture did not reject $Description."}}
$temp=Join-Path ([IO.Path]::GetTempPath()) ("meowCord-scoped-tls-hkt-fixtures-"+[guid]::NewGuid().ToString("N"))
try{
 $cache=Join-Path $temp "cache";New-Item -ItemType Directory -Path $cache -Force|Out-Null
 $archive=New-Fixture (Join-Path $temp "positive") $cache "MIT/Apache-2.0";$hash=Get-Sha256 $archive;$lock=Join-Path $temp "Cargo.lock";Write-Utf8 $lock (New-Lock $hash)
 $out=Join-Path $temp "positive-out";& $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture $hash
 if($LASTEXITCODE -ne 0){throw "Positive fixture failed."}
 $row=@(Import-Csv -LiteralPath (Join-Path $out "scoped-tls-hkt-crate-archive.csv"))[0]
 if($row.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or $row.LicenseNoticeCandidateCount -ne "2" -or $row.VcsCommit -cne "0123456789abcdef0123456789abcdef01234567"){throw "Positive fixture metadata assertions failed."}
 foreach($name in @("LICENSE-APACHE","LICENSE-MIT")){if(-not(Test-Path -LiteralPath (Join-Path (Join-Path $out "license-files") $name) -PathType Leaf)){throw "Candidate not preserved: $name"}}
 $bad=Join-Path $temp "bad.lock";Write-Utf8 $bad (New-Lock ("0"*64));Expect-Failure {& $exporter -CargoLockPath $bad -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-out") -ExpectedChecksumForFixture $hash} "checksum mismatch"
 $wrongCache=Join-Path $temp "wrong-cache";New-Item -ItemType Directory -Path $wrongCache -Force|Out-Null;$wrong=New-Fixture (Join-Path $temp "wrong") $wrongCache "Apache-2.0 OR MIT";$wrongHash=Get-Sha256 $wrong;$wrongLock=Join-Path $temp "wrong.lock";Write-Utf8 $wrongLock (New-Lock $wrongHash);Expect-Failure {& $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-out") -ExpectedChecksumForFixture $wrongHash} "changed license string"
 $missingCache=Join-Path $temp "missing-cache";New-Item -ItemType Directory -Path $missingCache -Force|Out-Null;$missing=New-Fixture (Join-Path $temp "missing") $missingCache "MIT/Apache-2.0" -Apache $false;$missingHash=Get-Sha256 $missing;$missingLock=Join-Path $temp "missing.lock";Write-Utf8 $missingLock (New-Lock $missingHash);Expect-Failure {& $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-out") -ExpectedChecksumForFixture $missingHash} "missing LICENSE-APACHE"
 $vcsCache=Join-Path $temp "vcs-cache";New-Item -ItemType Directory -Path $vcsCache -Force|Out-Null;$badVcs=New-Fixture (Join-Path $temp "vcs") $vcsCache "MIT/Apache-2.0" "bad-commit";$badHash=Get-Sha256 $badVcs;$badLock=Join-Path $temp "bad-vcs.lock";Write-Utf8 $badLock (New-Lock $badHash);Expect-Failure {& $exporter -CargoLockPath $badLock -RegistryCacheRoot $vcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badHash} "invalid Cargo VCS commit"
 Write-Host "[PASS] Positive fixture verifies exact package, raw license, both candidates and VCS metadata."
 Write-Host "[PASS] Negative fixtures reject checksum drift, license drift, missing candidates and invalid VCS commit."
}finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}}

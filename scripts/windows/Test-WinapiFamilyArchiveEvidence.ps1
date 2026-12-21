[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter=Join-Path $PSScriptRoot "Export-WinapiFamilyArchiveEvidence.ps1";$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) {throw "tar.exe is required for archive fixtures."}
function Write-Utf8([string]$Path,[string]$Text) {
 New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
 [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function New-WinapiFixtureSet([string]$Root,[string]$Cache,[string]$RootLicense="MIT/Apache-2.0",[bool]$IncludeApache=$true,[bool]$IncludeMit=$true,[string]$MissingVcsPackage="") {
 $packages=@(
  [pscustomobject]@{Name="winapi";Version="0.3.9";Folder="winapi-0.3.9";Path=""},
  [pscustomobject]@{Name="winapi-i686-pc-windows-gnu";Version="0.4.0";Folder="winapi-i686-pc-windows-gnu-0.4.0";Path="i686"},
  [pscustomobject]@{Name="winapi-x86_64-pc-windows-gnu";Version="0.4.0";Folder="winapi-x86_64-pc-windows-gnu-0.4.0";Path="x86_64"}
 )
 New-Item -ItemType Directory -Path $Root,$Cache -Force | Out-Null
 $hashes=@{};$lock=[System.Collections.Generic.List[string]]::new()
 foreach ($p in $packages) {
  $dir=Join-Path $Root $p.Folder;$lic=if ($p.Name -ceq "winapi") {$RootLicense} else {"MIT/Apache-2.0"}
  $manifest=@("[package]",('name = "'+$p.Name+'"'),('version = "'+$p.Version+'"'),'repository = "https://github.com/retep998/winapi-rs"',('license = "'+$lic+'"'),'build = "build.rs"') -join [Environment]::NewLine
  Write-Utf8 (Join-Path $dir "Cargo.toml") ($manifest+[Environment]::NewLine)
  Write-Utf8 (Join-Path $dir "Cargo.toml.orig") ($manifest+[Environment]::NewLine)
  Write-Utf8 (Join-Path $dir "build.rs") "fn main() {}"
  Write-Utf8 (Join-Path $dir "README.md") "winapi fixture source."
  if ($p.Name -ceq "winapi") {
   if ($IncludeApache) {Write-Utf8 (Join-Path $dir "LICENSE-APACHE") "Apache fixture text."}
   if ($IncludeMit) {Write-Utf8 (Join-Path $dir "LICENSE-MIT") "MIT fixture text."}
   Write-Utf8 (Join-Path $dir "src/um/mod.rs") "pub mod fixture;"
  } else {
   Write-Utf8 (Join-Path $dir "src/lib.rs") "#![no_std]"
   Write-Utf8 (Join-Path $dir "lib/libwinapi-fixture.a") "fixture import archive bytes"
  }
  if ($p.Name -ceq "winapi" -and $p.Name -cne $MissingVcsPackage) {
   $vcs=@{git=@{sha1="796a8e6c2971dc2ff1bcff166e6671284f9b5b6b"};path_in_vcs=$p.Path}
   Write-Utf8 (Join-Path $dir ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4)+[Environment]::NewLine)
  }
  $archive=Join-Path $Cache ($p.Name+"-"+$p.Version+".crate")
  & $tar.Source -czf $archive -C $Root $p.Folder | Out-Null
  if ($LASTEXITCODE -ne 0) {throw "Failed to create fixture archive for $($p.Name)."}
  $hash=(Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant();$hashes[$p.Name]=$hash
  foreach ($line in @("[[package]]",('name = "'+$p.Name+'"'),('version = "'+$p.Version+'"'),'source = "registry+https://github.com/rust-lang/crates.io-index"',('checksum = "'+$hash+'"'),"")) {$lock.Add($line)}
 }
 $lockPath=Join-Path $Root "Cargo.lock";Write-Utf8 $lockPath ($lock -join [Environment]::NewLine)
 return [pscustomobject]@{Hashes=$hashes;LockPath=$lockPath;Cache=$Cache}
}
function Expect-Failure([scriptblock]$Action,[string]$Name) {
 $failed=$false;try {& $Action} catch {$failed=$true}
 if (-not $failed) {throw "Expected negative winapi fixture to fail: $Name"}
}
$temp=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-winapi-fixtures-"+[guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $temp -Force | Out-Null
try {
 $positive=New-WinapiFixtureSet -Root (Join-Path $temp "positive/package") -Cache (Join-Path $temp "positive/cache/registry")
 $out=Join-Path $temp "positive/out"
 & $exporter -CargoLockPath $positive.LockPath -RegistryCacheRoot $positive.Cache -OutputDirectory $out -ExpectedChecksumForFixture $positive.Hashes
 if ($LASTEXITCODE -ne 0) {throw "Positive fixture failed."}
 $rows=@(Import-Csv (Join-Path $out "winapi-family-crate-archives.csv"))
 if ($rows.Count -ne 3 -or @($rows | Where-Object {$_.ArchiveChecksumMatchesCargoLock -cne "True"}).Count -gt 0) {throw "Positive fixture did not produce three checksum-matched records."}
 if (@($rows | Where-Object {$_.Package -ceq "winapi" -and $_.LicenseCandidateCount -eq "2" -and $_.CargoVcsMetadataPresent -ceq "True"}).Count -ne 1) {throw "Root fixture must contain two license candidates and Cargo VCS metadata."}
  if (@($rows | Where-Object {$_.Package -like "winapi-*-pc-windows-gnu" -and $_.CargoVcsMetadataPresent -cne "False" -and $_.VcsCommit -cne ""}).Count -ne 0) {throw "GNU helpers must record package-local Cargo VCS metadata as absent."}
 if (@($rows | Where-Object {$_.Package -like "winapi-*-pc-windows-gnu" -and $_.GnuImportLibraryCount -lt 1}).Count -ne 0) {throw "GNU helper fixture import archive payload missing."}

 $badLock=New-WinapiFixtureSet -Root (Join-Path $temp "bad-lock/package") -Cache (Join-Path $temp "bad-lock/cache/registry")
 $lockText=Get-Content $badLock.LockPath -Raw;$changed=$badLock.Hashes["winapi"].Substring(0,63)+$(if ($badLock.Hashes["winapi"].EndsWith("0")) {"1"} else {"0"})
 Write-Utf8 $badLock.LockPath ($lockText.Replace($badLock.Hashes["winapi"],$changed))
 Expect-Failure {& $exporter -CargoLockPath $badLock.LockPath -RegistryCacheRoot $badLock.Cache -OutputDirectory (Join-Path $temp "bad-lock/out") -ExpectedChecksumForFixture $badLock.Hashes} "lock checksum drift"

 $badLicense=New-WinapiFixtureSet -Root (Join-Path $temp "bad-license/package") -Cache (Join-Path $temp "bad-license/cache/registry") -RootLicense "MIT OR Apache-2.0"
 Expect-Failure {& $exporter -CargoLockPath $badLicense.LockPath -RegistryCacheRoot $badLicense.Cache -OutputDirectory (Join-Path $temp "bad-license/out") -ExpectedChecksumForFixture $badLicense.Hashes} "raw license drift"

 $missingLicense=New-WinapiFixtureSet -Root (Join-Path $temp "missing-license/package") -Cache (Join-Path $temp "missing-license/cache/registry") -IncludeApache $false
 Expect-Failure {& $exporter -CargoLockPath $missingLicense.LockPath -RegistryCacheRoot $missingLicense.Cache -OutputDirectory (Join-Path $temp "missing-license/out") -ExpectedChecksumForFixture $missingLicense.Hashes} "missing root license text"

 $missingVcs=New-WinapiFixtureSet -Root (Join-Path $temp "missing-vcs/package") -Cache (Join-Path $temp "missing-vcs/cache/registry") -MissingVcsPackage "winapi"
 Expect-Failure {& $exporter -CargoLockPath $missingVcs.LockPath -RegistryCacheRoot $missingVcs.Cache -OutputDirectory (Join-Path $temp "missing-vcs/out") -ExpectedChecksumForFixture $missingVcs.Hashes} "missing root Cargo VCS metadata"
}
finally {if (Test-Path -LiteralPath $temp) {Remove-Item -LiteralPath $temp -Recurse -Force}}
Write-Host "[PASS] winapi family archive fixtures: positive trio with absent helper VCS metadata, lock drift, raw license drift, missing candidate and missing root VCS."

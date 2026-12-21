[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputDirectory,[hashtable]$ExpectedChecksumForFixture)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) { $CargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if ($env:CARGO_HOME) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-winapi-family-" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
$CargoLockPath=[System.IO.Path]::GetFullPath($CargoLockPath);$RegistryCacheRoot=[System.IO.Path]::GetFullPath($RegistryCacheRoot);$OutputDirectory=[System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "LiveKit Cargo.lock not found." }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found." }
$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required." }
$repository="https://github.com/retep998/winapi-rs";$pinnedCommit="796a8e6c2971dc2ff1bcff166e6671284f9b5b6b";$license="MIT/Apache-2.0"
$packages=@(
 [pscustomobject]@{Name="winapi";Version="0.3.9";Root="winapi-0.3.9";Path="";Checksum="5c839a674fcd7a98952e593242ea400abe93992746761e38641405d28b00f419"},
 [pscustomobject]@{Name="winapi-i686-pc-windows-gnu";Version="0.4.0";Root="winapi-i686-pc-windows-gnu-0.4.0";Path="i686";Checksum="ac3b87c63620426dd9b991e5ce0329eff545bccbbb34f3be09ff6fb6ab51b7b6"},
 [pscustomobject]@{Name="winapi-x86_64-pc-windows-gnu";Version="0.4.0";Root="winapi-x86_64-pc-windows-gnu-0.4.0";Path="x86_64";Checksum="712e227841d057c1ee1cd2fb22fa7e5a5461ae8e48fa2ca79ec42cfc1931183f"}
)
function Get-Sha256([string]$Path) { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Get-TomlValue([string]$Text,[string]$Key) {
 $m=[regex]::Match($Text,'(?m)^\s*'+[regex]::Escape($Key)+'\s*=\s*"(?<v>[^"]*)"')
 if ($m.Success) {return [string]$m.Groups["v"].Value};return ""
}
function Get-LockRows([string]$Text) {
 $rows=[System.Collections.Generic.List[object]]::new()
 foreach ($block in [regex]::Matches($Text,'(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')) {
  $body=[string]$block.Groups["body"].Value
  $n=[regex]::Match($body,'(?m)^name\s*=\s*"(?<v>[^"]+)"');$v=[regex]::Match($body,'(?m)^version\s*=\s*"(?<v>[^"]+)"')
  $s=[regex]::Match($body,'(?m)^source\s*=\s*"(?<v>[^"]+)"');$c=[regex]::Match($body,'(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"')
  if ($n.Success -and $v.Success -and $s.Success -and $c.Success) {$rows.Add([pscustomobject]@{Name=$n.Groups["v"].Value;Version=$v.Groups["v"].Value;Source=$s.Groups["v"].Value;Checksum=$c.Groups["v"].Value.ToLowerInvariant()})}
 }
 return @($rows)
}
function Assert-SafeEntry([string]$Entry,[string]$Root) {
 $n=$Entry.Replace("\","/")
 if ([string]::IsNullOrWhiteSpace($n) -or $n.StartsWith("/") -or $n -match '^[A-Za-z]:' -or $n -match '(^|/)\.\.?(/|$)' -or $n.Contains(":") -or $n -match '[\x00-\x1f]') {throw "Unsafe archive path: $Entry"}
 $t=$n.TrimEnd("/")
 if ($t -cne $Root -and -not $t.StartsWith("$Root/")) {throw "Archive path escapes package root: $Entry"}
}
$lockRows=Get-LockRows (Get-Content -LiteralPath $CargoLockPath -Raw)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveDir=Join-Path $OutputDirectory "crate-archives";$treeDir=Join-Path $OutputDirectory "package-trees";$licenseDir=Join-Path $OutputDirectory "license-files"
New-Item -ItemType Directory -Path $archiveDir,$treeDir,$licenseDir -Force | Out-Null
$archives=[System.Collections.Generic.List[object]]::new();$members=[System.Collections.Generic.List[object]]::new();$locks=[System.Collections.Generic.List[object]]::new();$candidates=[System.Collections.Generic.List[object]]::new()
foreach ($p in $packages) {
 $packageLockMatches=@($lockRows | Where-Object {$_.Name -ceq $p.Name -and $_.Version -ceq $p.Version -and $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"})
 if ($packageLockMatches.Count -ne 1) {throw "Expected one Cargo.lock row for $($p.Name) $($p.Version)."}
 $expected=$p.Checksum
 if ($null -ne $ExpectedChecksumForFixture -and $ExpectedChecksumForFixture.ContainsKey($p.Name)) {$expected=([string]$ExpectedChecksumForFixture[$p.Name]).ToLowerInvariant()}
 if ($expected -notmatch '^[0-9a-f]{64}$' -or $packageLockMatches[0].Checksum -cne $expected) {throw "Cargo.lock SHA-256 mismatch for $($p.Name)."}
 $name="$($p.Name)-$($p.Version).crate";$cache=@(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $name -File -Recurse)
 if ($cache.Count -eq 0) {throw "Missing $name. Run cargo fetch --locked."}
 $found=$null;foreach ($f in $cache) {if ((Get-Sha256 $f.FullName) -ceq $expected) {$found=$f;break}}
 if ($null -eq $found) {throw "No cached $name matches Cargo.lock."}
 $saved=Join-Path $archiveDir $name;Copy-Item -LiteralPath $found.FullName -Destination $saved -Force
 $listing=@(& $tar.Source -tzf $saved 2>&1 | ForEach-Object {$_.ToString()})
 if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) {throw "Could not list $name."}
 if (@($listing | Group-Object {$_.Replace("\","/").TrimEnd("/")} | Where-Object Count -gt 1).Count -gt 0) {throw "Duplicate paths in $name."}
 foreach ($entry in $listing) {Assert-SafeEntry ([string]$entry) $p.Root}
 $verbose=@(& $tar.Source -tvzf $saved 2>&1 | ForEach-Object {$_.ToString()})
 if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) {throw "Could not inspect archive types for $name."}
 foreach ($entry in $verbose) {if ($entry.Length -gt 0 -and $entry[0] -notin @("-","d")) {throw "Linked or special archive member in $name."}}
 & $tar.Source -xzf $saved -C $treeDir | Out-Null
 if ($LASTEXITCODE -ne 0) {throw "Could not extract $name."}
 $root=Join-Path $treeDir $p.Root
 if (-not (Test-Path -LiteralPath $root -PathType Container)) {throw "Expected package directory missing for $name."}
 if (@(Get-ChildItem -LiteralPath $root -Force -Recurse | Where-Object {($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0}).Count -gt 0) {throw "Reparse point found in extracted $name."}
 foreach ($required in @("Cargo.toml","build.rs",".cargo_vcs_info.json")) {if (-not (Test-Path -LiteralPath (Join-Path $root $required) -PathType Leaf)) {throw "Required package file missing from $name."}}
 $manifest=Get-Content -LiteralPath (Join-Path $root "Cargo.toml") -Raw
 if ((Get-TomlValue $manifest "name") -cne $p.Name -or (Get-TomlValue $manifest "version") -cne $p.Version -or (Get-TomlValue $manifest "license") -cne $license -or (Get-TomlValue $manifest "repository") -cne $repository) {throw "Manifest identity or raw license mismatch for $name."}
 $vcs=Get-Content -LiteralPath (Join-Path $root ".cargo_vcs_info.json") -Raw | ConvertFrom-Json
 $commit=([string]$vcs.git.sha1).ToLowerInvariant();$vcsPath=""
 if ($null -ne $vcs.PSObject.Properties["path_in_vcs"]) {$vcsPath=([string]$vcs.PSObject.Properties["path_in_vcs"].Value).Replace("\","/").Trim("/")}
 if ($commit -cne $pinnedCommit -or $vcsPath -cne $p.Path) {throw "Cargo VCS commit/path mismatch for $name."}
 $files=@(Get-ChildItem -LiteralPath $root -File -Recurse -Force | Sort-Object FullName);$candidatePaths=[System.Collections.Generic.List[string]]::new()
 foreach ($f in $files) {
  $rel=$f.FullName.Substring($root.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
  $leaf=[System.IO.Path]::GetFileName($rel);$role="PUBLISHED_SOURCE_OR_CONTEXT"
  if ($rel -in @("Cargo.toml",".cargo_vcs_info.json","Cargo.lock")) {$role="GENERATED_CARGO_METADATA"}
  elseif ($rel -ceq "Cargo.toml.orig") {$role="ORIGINAL_PUBLISHED_MANIFEST"}
  elseif ($rel -ceq "build.rs") {$role="PUBLISHED_BUILD_SCRIPT"}
  elseif ($rel -match '(^|/)lib/[^/]+\.a$') {$role="GNU_IMPORT_LIBRARY_ARCHIVE"}
  if ($leaf -match '^(?i:LICENSE|COPYING|NOTICE|COPYRIGHT|AUTHORS|UNLICENSE)([-_.].*)?$') {
   $candidatePaths.Add($rel);$copy=Join-Path $licenseDir (Join-Path $p.Name $rel.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
   New-Item -ItemType Directory -Path (Split-Path -Parent $copy) -Force | Out-Null;Copy-Item -LiteralPath $f.FullName -Destination $copy -Force
   $candidates.Add([pscustomobject]@{Package=$p.Name;Version=$p.Version;Path=$rel;SizeBytes=[int64]$f.Length;Sha256=Get-Sha256 $f.FullName})
  }
  $members.Add([pscustomobject]@{Package=$p.Name;Version=$p.Version;PackageRoot=$p.Root;PathInVcs=$vcsPath;RelativePath=$rel;Role=$role;SizeBytes=[int64]$f.Length;Sha256=Get-Sha256 $f.FullName})
 }
 $candidateSet=@($candidatePaths | Sort-Object -Unique)
 if ($p.Name -ceq "winapi" -and ($candidateSet -join ";") -cne "LICENSE-APACHE;LICENSE-MIT") {throw "winapi 0.3.9 must contain both package-local license candidates."}
 $libs=@($files | Where-Object {$_.FullName.Replace("\","/") -match '/lib/[^/]+\.a
 $archives.Add([pscustomobject]@{
  Package=$p.Name;Version=$p.Version;Archive=$name;CargoLockSha256=$expected;ArchiveSha256=$archiveSha
  ArchiveSizeBytes=[int64](Get-Item $saved).Length;ArchiveChecksumMatchesCargoLock="True"
  LicenseExpressionOriginal=$license;LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH"
  Repository=$repository;SourceRepository="retep998/winapi-rs";VcsCommit=$commit;VcsPathInRepository=$vcsPath
  PackageFileCount=$files.Count;LicenseCandidateCount=$candidateSet.Count;LicenseCandidatePaths=($candidateSet -join ";")
  GnuImportLibraryCount=$libs.Count;GnuImportLibraryBytes=$libBytes
  NativeBuildSignal="True";NativeBuildSignalType="custom-build"
 })
 $locks.Add([pscustomobject]@{Project="livekit-windows";Package=$p.Name;Version=$p.Version;CargoLockSha256=$packageLockMatches[0].Checksum;ArchiveSha256=$archiveSha;ArchiveChecksumMatchesCargoLock="True"})
 Write-Host "[PASS] $name checksum and package metadata verified; files=$($files.Count); GNU import archives=$($libs.Count)."
}
$archives | Export-Csv (Join-Path $OutputDirectory "winapi-family-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$locks | Export-Csv (Join-Path $OutputDirectory "winapi-family-lock-verification.csv") -NoTypeInformation -Encoding UTF8
$members | Export-Csv (Join-Path $OutputDirectory "winapi-family-package-files.csv") -NoTypeInformation -Encoding UTF8
$candidates | Export-Csv (Join-Path $OutputDirectory "winapi-family-license-candidates.csv") -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] All three winapi family archives passed checksum, package identity, VCS and safe extraction checks."
})
 $libBytes=0
 if ($libs.Count -gt 0) {$sumBytes=($libs | Measure-Object -Property Length -Sum).Sum;if ($null -ne $sumBytes) {$libBytes=[int64]$sumBytes}}
 $archiveSha=Get-Sha256 $saved
 $archives.Add([pscustomobject]@{
  Package=$p.Name;Version=$p.Version;Archive=$name;CargoLockSha256=$expected;ArchiveSha256=$archiveSha
  ArchiveSizeBytes=[int64](Get-Item $saved).Length;ArchiveChecksumMatchesCargoLock="True"
  LicenseExpressionOriginal=$license;LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH"
  Repository=$repository;SourceRepository="retep998/winapi-rs";VcsCommit=$commit;VcsPathInRepository=$vcsPath
  PackageFileCount=$files.Count;LicenseCandidateCount=$candidateSet.Count;LicenseCandidatePaths=($candidateSet -join ";")
  GnuImportLibraryCount=$libs.Count;GnuImportLibraryBytes=[int64](($libs | Measure-Object Length -Sum).Sum)
  NativeBuildSignal="True";NativeBuildSignalType="custom-build"
 })
 $locks.Add([pscustomobject]@{Project="livekit-windows";Package=$p.Name;Version=$p.Version;CargoLockSha256=$packageLockMatches[0].Checksum;ArchiveSha256=$archiveSha;ArchiveChecksumMatchesCargoLock="True"})
 Write-Host "[PASS] $name checksum and package metadata verified; files=$($files.Count); GNU import archives=$($libs.Count)."
}
$archives | Export-Csv (Join-Path $OutputDirectory "winapi-family-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$locks | Export-Csv (Join-Path $OutputDirectory "winapi-family-lock-verification.csv") -NoTypeInformation -Encoding UTF8
$members | Export-Csv (Join-Path $OutputDirectory "winapi-family-package-files.csv") -NoTypeInformation -Encoding UTF8
$candidates | Export-Csv (Join-Path $OutputDirectory "winapi-family-license-candidates.csv") -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] All three winapi family archives passed checksum, package identity, VCS and safe extraction checks."

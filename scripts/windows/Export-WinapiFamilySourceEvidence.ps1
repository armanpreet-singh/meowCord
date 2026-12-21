[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {throw "ArchiveEvidenceDirectory is required."}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {$OutputDirectory=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-winapi-source-"+(Get-Date -Format "yyyyMMdd-HHmmss"))}
$ArchiveEvidenceDirectory=[System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory);$OutputDirectory=[System.IO.Path]::GetFullPath($OutputDirectory)
$repo="retep998/winapi-rs";$commit="796a8e6c2971dc2ff1bcff166e6671284f9b5b6b"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
function Get-GitBlobForFile([string]$Path) {return Get-GitBlobSha1FromBytes -Bytes ([System.IO.File]::ReadAllBytes($Path))}
function Get-Sha256([string]$Path) {return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}
$archiveCsv=Join-Path $ArchiveEvidenceDirectory "winapi-family-crate-archives.csv";$memberCsv=Join-Path $ArchiveEvidenceDirectory "winapi-family-package-files.csv";$lockCsv=Join-Path $ArchiveEvidenceDirectory "winapi-family-lock-verification.csv"
foreach ($p in @($archiveCsv,$memberCsv,$lockCsv)) {if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {throw "Missing input evidence: $p"}}
$archives=@(Import-Csv $archiveCsv);$members=@(Import-Csv $memberCsv);$locks=@(Import-Csv $lockCsv)
if ($archives.Count -ne 3 -or $locks.Count -ne 3 -or $members.Count -eq 0) {throw "Expected three package archive and lockfile rows."}
if (@($archives | Where-Object {$_.SourceRepository -cne $repo}).Count -gt 0) {throw "A package archive records an unexpected source repository."}
$rootAnchor=@($archives | Where-Object {$_.Package -ceq "winapi"})
if ($rootAnchor.Count -ne 1 -or $rootAnchor[0].CargoVcsMetadataPresent -cne "True" -or $rootAnchor[0].VcsCommit -cne $commit -or $rootAnchor[0].SourcePathInRepository -cne "") {throw "Root winapi Cargo VCS metadata does not anchor the expected pinned source commit."}
$expectedPackagePaths=@{
 "winapi"=""
 "winapi-i686-pc-windows-gnu"="i686"
 "winapi-x86_64-pc-windows-gnu"="x86_64"
}
foreach ($archive in $archives) {
 $name=[string]$archive.Package
 if (-not $expectedPackagePaths.ContainsKey($name) -or $archive.SourcePathInRepository -cne $expectedPackagePaths[$name]) {throw "Unexpected upstream package subtree for $name."}
 if ($name -ceq "winapi") {
  if ($archive.CargoVcsMetadataPresent -cne "True" -or $archive.VcsCommit -cne $commit) {throw "Root winapi Cargo VCS provenance changed."}
 } else {
  if ($archive.CargoVcsMetadataPresent -cne "False" -or -not [string]::IsNullOrEmpty([string]$archive.VcsCommit)) {throw "GNU helper Cargo VCS absence was not recorded faithfully for $name."}
 }
}
$treeUri = "https://api.github.com/repos/$repo/git/trees/$($commit)?recursive=1"
$tree=Invoke-RestMethod -Uri $treeUri -Headers @{Accept="application/vnd.github+json";"X-GitHub-Api-Version"="2022-11-28"} -Method Get
if ($tree.truncated) {throw "Pinned source Git tree response was truncated."}
$index=[System.Collections.Generic.Dictionary[string,object]]::new([System.StringComparer]::Ordinal)
foreach ($entry in @($tree.tree)) {if ($entry.type -ceq "blob") {$index[[string]$entry.path]=$entry}}
if ($index.Count -lt 8000) {throw "Pinned upstream Git tree unexpectedly incomplete."}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$releaseRef=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/git/ref/tags/0.3.9" -Headers @{Accept="application/vnd.github+json";"X-GitHub-Api-Version"="2022-11-28"} -Method Get
if ($releaseRef.object.sha -cne $commit -or $releaseRef.object.type -cne "commit") {throw "The 0.3.9 tag does not resolve directly to the expected pinned commit."}
$commitRecord=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/commits/$commit" -Headers @{Accept="application/vnd.github+json";"X-GitHub-Api-Version"="2022-11-28"} -Method Get
if ($commitRecord.sha -cne $commit -or $commitRecord.commit.verification.verified -ne $true) {throw "GitHub did not verify the pinned upstream 0.3.9 commit signature."}
$releaseRecord=[pscustomobject]@{Repository=$repo;Tag="0.3.9";Commit=$commit;Tree=$commitRecord.commit.tree.sha;SignatureVerified=$commitRecord.commit.verification.verified;VerificationReason=$commitRecord.commit.verification.reason;VerifiedAt=$commitRecord.commit.verification.verified_at}
$releaseRecord | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $OutputDirectory "winapi-upstream-release-record.json") -Encoding UTF8
$probeRoot=Join-Path $OutputDirectory "pinned-source-probes";New-Item -ItemType Directory -Path $probeRoot -Force | Out-Null
$cross=[System.Collections.Generic.List[object]]::new();$identity=[System.Collections.Generic.List[object]]::new();$probes=[System.Collections.Generic.List[object]]::new();$imports=[System.Collections.Generic.List[object]]::new()
foreach ($archive in $archives) {
 $package=[string]$archive.Package;$rows=@($members | Where-Object {$_.Package -ceq $package})
 if ($rows.Count -eq 0) {throw "Empty package file list for $package."}
 $packageRoot=Join-Path $ArchiveEvidenceDirectory ("package-trees\"+[string]$rows[0].PackageRoot)
 if (-not (Test-Path -LiteralPath $packageRoot -PathType Container)) {throw "Missing package tree for $package."}
 $pathPrefix=[string]$archive.SourcePathInRepository;$matched=0;$generated=0
 foreach ($row in $rows) {
  $relative=([string]$row.RelativePath).Replace("\","/").Trim("/")
  if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {throw "Unsafe package-relative path in $package."}
  $local=Join-Path $packageRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
  if (-not (Test-Path -LiteralPath $local -PathType Leaf)) {throw "Archive member missing from extracted tree: $package/$relative"}
  if ($relative -in @("Cargo.toml",".cargo_vcs_info.json","Cargo.lock")) {
   $generated++;$cross.Add([pscustomobject]@{Package=$package;Version=$archive.Version;ArchivePath=$relative;UpstreamPath="";Role=$row.Role;ArchiveSizeBytes=[int64]$row.SizeBytes;ArchiveSha256=$row.Sha256;SourceSizeBytes="";ExpectedGitBlobSha1="";ActualGitBlobSha1="";Result="GENERATED_CARGO_PACKAGE_METADATA"});continue
  }
  $sourceRel=if ($relative -ceq "Cargo.toml.orig") {"Cargo.toml"} else {$relative}
  $upstream=if ([string]::IsNullOrWhiteSpace($pathPrefix)) {$sourceRel} else {"$pathPrefix/$sourceRel"}
  if (-not $index.ContainsKey($upstream)) {throw "No pinned upstream Git blob for $upstream."}
  $entry=$index[$upstream];$size=[int64](Get-Item $local).Length
  if ($size -ne [int64]$entry.size) {throw "Source size mismatch for $package/$relative."}
  $blob=Get-GitBlobForFile $local
  if ($blob -cne ([string]$entry.sha).ToLowerInvariant()) {throw "Git blob mismatch for $package/$relative -> $upstream."}
  $matched++
  $cross.Add([pscustomobject]@{Package=$package;Version=$archive.Version;ArchivePath=$relative;UpstreamPath=$upstream;Role=$row.Role;ArchiveSizeBytes=$size;ArchiveSha256=$row.Sha256;SourceSizeBytes=[int64]$entry.size;ExpectedGitBlobSha1=([string]$entry.sha).ToLowerInvariant();ActualGitBlobSha1=$blob;Result="True"})
  if ($relative -match '(^|/)lib/[^/]+\.a$') {
   $arch=if ($package -match "i686") {"i686-pc-windows-gnu"} else {"x86_64-pc-windows-gnu"}
   $imports.Add([pscustomobject]@{Package=$package;Version=$archive.Version;ArchivePath=$relative;UpstreamPath=$upstream;SizeBytes=$size;Sha256=$row.Sha256;GitBlobSha1=$blob;Classification="GNU_IMPORT_LIBRARY_ARCHIVE";TargetArchitecture=$arch})
  }
 }
 if ($matched -eq 0 -or $matched -ne ($rows.Count-$generated)) {throw "Incomplete source crosswalk for $package."}
 $identity.Add([pscustomobject]@{Package=$package;Version=$archive.Version;Repository=$repo;Commit=$commit;PackagePathInRepository=$pathPrefix;CargoVcsMetadataPresent=$archive.CargoVcsMetadataPresent;PublishedFileCount=$rows.Count;PinnedGitBlobMatches=$matched;GeneratedCargoMetadataCount=$generated;CargoLockSha256=$archive.CargoLockSha256;ArchiveSha256=$archive.ArchiveSha256;IdentityBasis=[string]$archive.SourceIdentityBasis})
}
function Save-Probe([string]$Path,[string]$Label) {
 if (-not $index.ContainsKey($Path)) {throw "Pinned source probe absent: $Path"}
 $entry=$index[$Path];$dest=Join-Path $probeRoot ($Label -replace '[^A-Za-z0-9_.-]','_')
 Invoke-WebRequest -Uri "https://raw.githubusercontent.com/$repo/$commit/$Path" -OutFile $dest -UseBasicParsing
 $size=[int64](Get-Item $dest).Length;$blob=Get-GitBlobForFile $dest
 if ($size -ne [int64]$entry.size -or $blob -cne ([string]$entry.sha).ToLowerInvariant()) {throw "Pinned text probe failed Git identity: $Path"}
 $probes.Add([pscustomobject]@{Path=$Path;Label=$Label;SizeBytes=$size;Sha256=Get-Sha256 $dest;GitBlobSha1=$blob;Result="True"})
 return $dest
}
$rootBuild=Save-Probe "build.rs" "root-build-rs"
$null=Save-Probe "Cargo.toml" "root-cargo-toml"
$null=Save-Probe "README.md" "root-readme"
$null=Save-Probe "LICENSE-APACHE" "root-license-apache"
$null=Save-Probe "LICENSE-MIT" "root-license-mit"
$null=Save-Probe "src/um/mod.rs" "root-um-mod-header"
foreach ($arch in @("i686","x86_64")) {
 foreach ($p in @("Cargo.toml","build.rs","src/lib.rs","LICENSE-APACHE","LICENSE-MIT")) {$null=Save-Probe "$arch/$p" ("$arch-"+($p -replace '/','-'))}
}
$features=@{};$buildRows=[System.Collections.Generic.List[object]]::new()
$tuple='^\s*\("(?<name>[^"]+)",\s*&\[(?<deps>[^\]]*)\],\s*&\[(?<libs>[^\]]*)\]\),'
foreach ($line in (Get-Content -LiteralPath $rootBuild -Raw -ErrorAction Stop) -split '\r?\n') {
 $m=[regex]::Match($line,$tuple)
 if ($m.Success) {
  $deps=@([regex]::Matches($m.Groups["deps"].Value,'"([^"]+)"') | ForEach-Object {$_.Groups[1].Value})
  $libs=@([regex]::Matches($m.Groups["libs"].Value,'"([^"]+)"') | ForEach-Object {$_.Groups[1].Value})
  $features[$m.Groups["name"].Value]=[pscustomobject]@{Dependencies=$deps;Libraries=$libs}
 }
}
$requested=@("fileapi","handleapi","processthreadsapi","winbase","winerror")
$closure=[System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal);$pending=[System.Collections.Generic.Queue[string]]::new()
foreach ($f in $requested) {if (-not $features.ContainsKey($f)) {throw "Expected LiveKit enabled feature not found in winapi build.rs: $f"};$pending.Enqueue($f)}
while ($pending.Count -gt 0) {$f=$pending.Dequeue();if ($closure.Add($f)) {foreach ($d in $features[$f].Dependencies) {$pending.Enqueue($d)}}}
$libs=@();foreach ($f in $closure) {$libs+=$features[$f].Libraries};$libs=@($libs | Sort-Object -Unique)
$expectedLibraries=@("advapi32","cfgmgr32","kernel32","user32")
if (($libs -join ";") -cne ($expectedLibraries -join ";")) {throw "Current MSVC feature closure changed expected system-library candidates. Expected $($expectedLibraries -join ';'); found $($libs -join ';')."}
foreach ($f in $requested) {$buildRows.Add([pscustomobject]@{Package="winapi";Evidence="INVENTORY_FEATURE";Name=$f;Dependencies=($features[$f].Dependencies -join ";");Libraries=($features[$f].Libraries -join ";");Observation="Enabled feature from LiveKit Windows x64 MSVC native build footprint."})}
foreach ($f in ($closure | Sort-Object)) {if ($f -notin $requested) {$buildRows.Add([pscustomobject]@{Package="winapi";Evidence="TRANSITIVE_FEATURE_CLOSURE";Name=$f;Dependencies=($features[$f].Dependencies -join ";");Libraries=($features[$f].Libraries -join ";");Observation="Dependency feature enabled by winapi build.rs closure."})}}
foreach ($lib in $libs) {$buildRows.Add([pscustomobject]@{Package="winapi";Evidence="SYSTEM_LIBRARY_LINK_CANDIDATE";Name=$lib;Dependencies="";Libraries=$lib;Observation="Selected in DATA for current feature closure; emitted through cargo:rustc-link-lib using target-dependent kind/prefix."})}
$buildRows.Add([pscustomobject]@{Package="winapi";Evidence="ROOT_BUILD_SCRIPT_RULE";Name="WINDOWS_TARGET_GATE";Dependencies="";Libraries="";Observation="Root build.rs calls try_everything only when TARGET has windows as its OS component."})
$buildRows.Add([pscustomobject]@{Package="winapi";Evidence="ROOT_BUILD_SCRIPT_RULE";Name="DEFAULT_LINK_KIND";Dependencies="";Libraries="";Observation="dylib by default; WINAPI_STATIC_NOBUNDLE selects static-nobundle."})
$buildRows.Add([pscustomobject]@{Package="winapi";Evidence="ROOT_BUILD_SCRIPT_RULE";Name="GNU_LIBRARY_PREFIX";Dependencies="";Libraries="";Observation="winapi_ prefix for i686/x86_64 GNU targets unless WINAPI_NO_BUNDLED_LIBRARIES is set."})
foreach ($arch in @("i686","x86_64")) {
 $helperBuild=Get-Content -LiteralPath (Join-Path $probeRoot ("$arch-build.rs")) -Raw
 $target=if ($arch -ceq "i686") {"i686-pc-windows-gnu"} else {"x86_64-pc-windows-gnu"}
 if (-not $helperBuild.Contains("WINAPI_NO_BUNDLED_LIBRARIES") -or -not $helperBuild.Contains($target) -or -not $helperBuild.Contains("cargo:rustc-link-search=native=")) {throw "Helper build.rs target-gated link-search rules do not match $target."}
 if ($helperBuild.Contains("cargo:rustc-link-lib=")) {throw "Helper build.rs unexpectedly emits rustc-link-lib for $target."}
 $buildRows.Add([pscustomobject]@{Package="winapi-$arch-pc-windows-gnu";Evidence="GNU_HELPER_BUILD_SCRIPT";Name=$target;Dependencies="";Libraries="";Observation="Adds package-local lib path only for matching GNU target unless WINAPI_NO_BUNDLED_LIBRARIES is set; does not emit rustc-link-lib."})
}
$cross | Export-Csv (Join-Path $OutputDirectory "winapi-family-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$identity | Export-Csv (Join-Path $OutputDirectory "winapi-family-source-identity.csv") -NoTypeInformation -Encoding UTF8
$probes | Export-Csv (Join-Path $OutputDirectory "winapi-family-pinned-source-probes.csv") -NoTypeInformation -Encoding UTF8
$buildRows | Export-Csv (Join-Path $OutputDirectory "winapi-build-script-analysis.csv") -NoTypeInformation -Encoding UTF8
$imports | Export-Csv (Join-Path $OutputDirectory "winapi-gnu-import-library-inventory.csv") -NoTypeInformation -Encoding UTF8
$manifestPath=Join-Path $OutputDirectory "winapi-family-source-evidence-sha256.csv";$manifest=[System.Collections.Generic.List[object]]::new()
foreach ($f in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object {$_.FullName -cne $manifestPath} | Sort-Object FullName)) {$manifest.Add([pscustomobject]@{RelativePath=$f.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/");SizeBytes=[int64]$f.Length;Sha256=Get-Sha256 $f.FullName})}
$manifest | Export-Csv $manifestPath -NoTypeInformation -Encoding UTF8
foreach ($helper in @("winapi-i686-pc-windows-gnu","winapi-x86_64-pc-windows-gnu")) {
 $expectedRows=@($archives | Where-Object {$_.Package -ceq $helper})
 $actualCount=@($imports | Where-Object {$_.Package -ceq $helper}).Count
 if ($expectedRows.Count -ne 1 -or $actualCount -ne [int]$expectedRows[0].GnuImportLibraryCount) {
  throw "GNU import-library crosswalk count mismatch for $helper. Expected $($expectedRows[0].GnuImportLibraryCount); found $actualCount."
 }
}
Write-Host "[PASS] All non-generated package members crosswalk to pinned Git tree by size and Git blob SHA-1."
Write-Host "[PASS] Build-script feature/link analysis and GNU import archive inventory captured."

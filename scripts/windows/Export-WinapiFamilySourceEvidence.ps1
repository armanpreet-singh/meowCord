[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {throw "ArchiveEvidenceDirectory is required."}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {$OutputDirectory=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-winapi-source-"+(Get-Date -Format "yyyyMMdd-HHmmss"))}
$ArchiveEvidenceDirectory=[System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory);$OutputDirectory=[System.IO.Path]::GetFullPath($OutputDirectory)
$repo="retep998/winapi-rs"
$commit="796a8e6c2971dc2ff1bcff166e6671284f9b5b6b"
$helperCommit="b76bbbf40dbfe5bec35a566caa70fd852824213a"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
function Get-GitBlobForFile([string]$Path) {return Get-GitBlobSha1FromBytes -Bytes ([System.IO.File]::ReadAllBytes($Path))}
function Get-Sha256([string]$Path) {return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}
$archiveCsv=Join-Path $ArchiveEvidenceDirectory "winapi-family-crate-archives.csv"
$memberCsv=Join-Path $ArchiveEvidenceDirectory "winapi-family-package-files.csv"
$lockCsv=Join-Path $ArchiveEvidenceDirectory "winapi-family-lock-verification.csv"
foreach ($p in @($archiveCsv,$memberCsv,$lockCsv)) {if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {throw "Missing input evidence: $p"}}
$archives=@(Import-Csv $archiveCsv);$members=@(Import-Csv $memberCsv);$locks=@(Import-Csv $lockCsv)
if ($archives.Count -ne 3 -or $locks.Count -ne 3 -or $members.Count -eq 0) {throw "Expected three package archive rows, three lockfile rows and a non-empty file inventory."}
if (@($archives | Where-Object {$_.SourceRepository -cne $repo}).Count -gt 0) {throw "A package archive records an unexpected source repository."}
$expectedPackages=@{
 "winapi"=[pscustomobject]@{Path="";Commit=$commit;HasVcs="True"}
 "winapi-i686-pc-windows-gnu"=[pscustomobject]@{Path="i686";Commit=$helperCommit;HasVcs="False"}
 "winapi-x86_64-pc-windows-gnu"=[pscustomobject]@{Path="x86_64";Commit=$helperCommit;HasVcs="False"}
}
foreach ($archive in $archives) {
 $name=[string]$archive.Package
 if (-not $expectedPackages.ContainsKey($name)) {throw "Unexpected package in source evidence: $name"}
 $expected=$expectedPackages[$name]
 if ($archive.SourcePathInRepository -cne $expected.Path -or $archive.ExpectedSourceCommit -cne $expected.Commit -or $archive.CargoVcsMetadataPresent -cne $expected.HasVcs) {throw "Source commit/subtree/Cargo VCS mismatch for $name."}
 if ($name -ceq "winapi" -and $archive.VcsCommit -cne $commit) {throw "Root winapi Cargo VCS commit mismatch."}
 if ($name -cne "winapi" -and -not [string]::IsNullOrEmpty([string]$archive.VcsCommit)) {throw "GNU helper unexpectedly records Cargo VCS metadata: $name"}
}
$rootTreeUri="https://api.github.com/repos/$repo/git/trees/$($commit)?recursive=1"
$rootTree=Invoke-RestMethod -Uri $rootTreeUri -Headers @{Accept="application/vnd.github+json";"X-GitHub-Api-Version"="2022-11-28"} -Method Get
if ($rootTree.truncated) {throw "Root winapi Git tree response was truncated."}
$rootIndex=[System.Collections.Generic.Dictionary[string,object]]::new([System.StringComparer]::Ordinal)
foreach ($entry in @($rootTree.tree)) {if ($entry.type -ceq "blob") {$rootIndex[[string]$entry.path]=$entry}}
if ($rootIndex.Count -lt 8000) {throw "Root winapi Git tree is unexpectedly incomplete: $($rootIndex.Count) blobs."}
$helperTreeUri="https://api.github.com/repos/$repo/git/trees/$($helperCommit)?recursive=1"
$helperTree=Invoke-RestMethod -Uri $helperTreeUri -Headers @{Accept="application/vnd.github+json";"X-GitHub-Api-Version"="2022-11-28"} -Method Get
if ($helperTree.truncated) {throw "GNU helper Git tree response was truncated."}
$helperIndex=[System.Collections.Generic.Dictionary[string,object]]::new([System.StringComparer]::Ordinal)
foreach ($entry in @($helperTree.tree)) {if ($entry.type -ceq "blob") {$helperIndex[[string]$entry.path]=$entry}}
if ($helperIndex.Count -lt 5000) {throw "GNU helper Git tree is unexpectedly incomplete: $($helperIndex.Count) blobs."}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$releaseRef=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/git/ref/tags/0.3.9" -Headers @{Accept="application/vnd.github+json";"X-GitHub-Api-Version"="2022-11-28"} -Method Get
if ($releaseRef.object.sha -cne $commit -or $releaseRef.object.type -cne "commit") {throw "The 0.3.9 tag does not resolve directly to the expected root source commit."}
$rootCommitRecord=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/commits/$commit" -Headers @{Accept="application/vnd.github+json";"X-GitHub-Api-Version"="2022-11-28"} -Method Get
if ($rootCommitRecord.sha -cne $commit -or $rootCommitRecord.commit.verification.verified -ne $true) {throw "GitHub did not verify the pinned winapi 0.3.9 source commit signature."}
$rootRecord=[pscustomobject]@{Repository=$repo;Package="winapi 0.3.9";Tag="0.3.9";Commit=$commit;Tree=$rootCommitRecord.commit.tree.sha;RecursiveTreeBlobCount=$rootIndex.Count;SignatureVerified=$rootCommitRecord.commit.verification.verified;VerificationReason=$rootCommitRecord.commit.verification.reason;VerifiedAt=$rootCommitRecord.commit.verification.verified_at}
$rootRecord | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $OutputDirectory "winapi-upstream-release-record.json") -Encoding UTF8
$helperCommitRecord=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/commits/$helperCommit" -Headers @{Accept="application/vnd.github+json";"X-GitHub-Api-Version"="2022-11-28"} -Method Get
if ($helperCommitRecord.sha -cne $helperCommit -or $helperCommitRecord.commit.verification.verified -ne $true) {throw "GitHub did not verify the pinned GNU helper source commit signature."}
$helperRecord=[pscustomobject]@{Repository=$repo;Packages="winapi-i686-pc-windows-gnu 0.4.0;winapi-x86_64-pc-windows-gnu 0.4.0";Commit=$helperCommit;Tree=$helperCommitRecord.commit.tree.sha;RecursiveTreeBlobCount=$helperIndex.Count;CommitDate=$helperCommitRecord.commit.author.date;Subject=([string]$helperCommitRecord.commit.message -split "\r?\n")[0];SignatureVerified=$helperCommitRecord.commit.verification.verified;VerificationReason=$helperCommitRecord.commit.verification.reason;VerifiedAt=$helperCommitRecord.commit.verification.verified_at;SourcePaths="i686;x86_64"}
$helperRecord | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $OutputDirectory "winapi-helper-upstream-source-record.json") -Encoding UTF8
$probeRoot=Join-Path $OutputDirectory "pinned-source-probes";New-Item -ItemType Directory -Path $probeRoot -Force | Out-Null
$cross=[System.Collections.Generic.List[object]]::new();$identity=[System.Collections.Generic.List[object]]::new();$probes=[System.Collections.Generic.List[object]]::new();$imports=[System.Collections.Generic.List[object]]::new()
foreach ($archive in $archives) {
 $package=[string]$archive.Package;$rows=@($members | Where-Object {$_.Package -ceq $package})
 if ($rows.Count -eq 0) {throw "Empty package file list for $package."}
 $packageRoot=Join-Path $ArchiveEvidenceDirectory ("package-trees\"+[string]$rows[0].PackageRoot)
 if (-not (Test-Path -LiteralPath $packageRoot -PathType Container)) {throw "Missing package tree for $package."}
 $pathPrefix=[string]$archive.SourcePathInRepository;$packageCommit=[string]$archive.ExpectedSourceCommit
 $packageIndex=if ($package -ceq "winapi") {$rootIndex} else {$helperIndex}
 $matched=0;$generated=0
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
  if (-not $packageIndex.ContainsKey($upstream)) {throw "No pinned Git blob for $repo/$upstream at $packageCommit."}
  $entry=$packageIndex[$upstream];$size=[int64](Get-Item $local).Length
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
 $identity.Add([pscustomobject]@{Package=$package;Version=$archive.Version;Repository=$repo;Commit=$packageCommit;PackagePathInRepository=$pathPrefix;CargoVcsMetadataPresent=$archive.CargoVcsMetadataPresent;PublishedFileCount=$rows.Count;PinnedGitBlobMatches=$matched;GeneratedCargoMetadataCount=$generated;CargoLockSha256=$archive.CargoLockSha256;ArchiveSha256=$archive.ArchiveSha256;IdentityBasis=[string]$archive.SourceIdentityBasis})
}
function Save-Probe([string]$Path,[string]$Label,[string]$SourceCommit,$SourceIndex,[string]$EvidenceScope="PACKAGE_SOURCE") {
 if (-not $SourceIndex.ContainsKey($Path)) {throw ("Pinned source probe absent at "+$SourceCommit+": "+$Path)}
 $entry=$SourceIndex[$Path]
 $destination=Join-Path $probeRoot ($Label -replace '[^A-Za-z0-9_.-]','_')
  $pinned=Get-PinnedGitSourceFile -Repository $repo -Commit $SourceCommit -Path $Path -Destination $destination
  $uri=[string]$pinned.RawUrl
  $size=[int64]$pinned.SizeBytes
  $blob=[string]$pinned.ActualGitBlobSha1
 if ($size -ne [int64]$entry.size -or $blob -cne ([string]$entry.sha).ToLowerInvariant()) {throw ("Pinned text probe failed Git identity: "+$Path+" at "+$SourceCommit)}
 $probes.Add([pscustomobject]@{Path=$Path;Label=$Label;SourceCommit=$SourceCommit;EvidenceScope=$EvidenceScope;SizeBytes=$size;Sha256=Get-Sha256 $destination;GitBlobSha1=$blob;Result="True"})
 return $destination
}
try {
 $rootBuild=Save-Probe "build.rs" "root-build-rs" $commit $rootIndex
 $null=Save-Probe "Cargo.toml" "root-cargo-toml" $commit $rootIndex
 $null=Save-Probe "README.md" "root-readme" $commit $rootIndex
 $null=Save-Probe "LICENSE-APACHE" "root-license-apache" $commit $rootIndex
 $null=Save-Probe "LICENSE-MIT" "root-license-mit" $commit $rootIndex
 $null=Save-Probe "src/um/mod.rs" "root-um-mod-header" $commit $rootIndex
}
finally { Clear-PinnedGitSourceStores }
try {
 foreach ($architecture in @("i686","x86_64")) {
  foreach ($path in @("Cargo.toml","build.rs","src/lib.rs")) {
   $null=Save-Probe "$architecture/$path" ("$architecture-"+($path -replace '/','-')) $helperCommit $helperIndex
  }
 }
 $null=Save-Probe "LICENSE-APACHE" "helper-source-root-LICENSE-APACHE" $helperCommit $helperIndex "REPOSITORY_ROOT_LICENSE_CONTEXT_NOT_IN_HELPER_PACKAGE_ARCHIVE"
 $null=Save-Probe "LICENSE-MIT" "helper-source-root-LICENSE-MIT" $helperCommit $helperIndex "REPOSITORY_ROOT_LICENSE_CONTEXT_NOT_IN_HELPER_PACKAGE_ARCHIVE"
}
finally { Clear-PinnedGitSourceStores }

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

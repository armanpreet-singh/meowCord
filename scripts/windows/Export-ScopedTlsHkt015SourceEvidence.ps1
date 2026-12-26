[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory=Join-Path ([IO.Path]::GetTempPath()) ("meowCord-scoped-tls-hkt-0.1.5-source-" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
$ArchiveEvidenceDirectory=[IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory=[IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv=Join-Path $ArchiveEvidenceDirectory "scoped-tls-hkt-crate-archive.csv"
$packageCsv=Join-Path $ArchiveEvidenceDirectory "scoped-tls-hkt-package-files.csv"
$lockCsv=Join-Path $ArchiveEvidenceDirectory "scoped-tls-hkt-lock-verification.csv"
foreach($f in @($archiveCsv,$packageCsv,$lockCsv)){if(-not(Test-Path -LiteralPath $f -PathType Leaf)){throw "Required archive evidence missing: $f"}}
$archiveRows=@(Import-Csv -LiteralPath $archiveCsv);$packageRows=@(Import-Csv -LiteralPath $packageCsv);$lockRows=@(Import-Csv -LiteralPath $lockCsv)
if($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0 -or $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio"){throw "Archive evidence row count or project mismatch."}
$a=$archiveRows[0];$commit=([string]$a.VcsCommit).ToLowerInvariant();$repo=[string]$a.SourceRepository;$packagePath=([string]$a.VcsPathInRepository).Replace("\","/").Trim("/")
if($a.Package -cne "scoped-tls-hkt" -or $a.Version -cne "0.1.5" -or $a.CargoLockSha256 -cne "e9603871ffe5df3ac39cb624790c296dbd47a400d202f56bf3e414045099524d" -or $a.ArchiveChecksumMatchesCargoLock -cne "True" -or $a.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or $a.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or $repo -cne "Diggsey/scoped-tls-hkt" -or $a.ReleaseTag -cne "NOT_ASSERTED" -or $a.CargoVcsMetadataPresent -cne "True" -or $commit -notmatch '^[0-9a-f]{40}$' -or $packagePath -cne "" -or $a.LicenseNoticeCandidateCount -ne "2" -or $a.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or $lockRows[0].CargoLockSha256 -cne $a.CargoLockSha256){throw "Archive identity, checksum, raw license, VCS metadata or candidate scope invalid."}
$tree=Join-Path $ArchiveEvidenceDirectory "package-tree\scoped-tls-hkt-0.1.5"
if(-not(Test-Path -LiteralPath $tree -PathType Container)){throw "Extracted package tree missing."}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$filesRoot=Join-Path $OutputDirectory "upstream-files";$contextRoot=Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $filesRoot,$contextRoot -Force | Out-Null
$crosswalk=[Collections.Generic.List[object]]::new();$source=[Collections.Generic.List[object]]::new()
$basis="PUBLISHED_CARGO_VCS_METADATA_AND_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK"
$identity=@([pscustomobject]@{Repository=$repo;Commit=$commit;ReleaseTag="NOT_ASSERTED";PackagePathInRepository=$packagePath;CargoVcsMetadataPresentInArchive="True";IdentityBasis=$basis;SourceIdentityMethod="The published .cargo_vcs_info.json pins the immutable commit; every original published file is checked against Git blobs at that commit. No release tag asserted."})
try{
 $hasOrig=@($packageRows|Where-Object RelativePath -ceq "Cargo.toml.orig").Count -eq 1
 foreach($row in $packageRows){
  $rel=([string]$row.RelativePath).Replace("\","/").Trim("/")
  if([string]::IsNullOrWhiteSpace($rel) -or $rel.StartsWith("/") -or $rel -match '(^|/)\.\.?(/|$)' -or $rel.Contains(":")){throw "Unsafe archive path '$rel'."}
  if($rel -in @("Cargo.lock",".cargo_vcs_info.json") -or ($rel -ceq "Cargo.toml" -and $hasOrig)){
   $crosswalk.Add([pscustomobject]@{ArchivePath=$rel;UpstreamPath="";Commit=$commit;Role=$row.Role;ArchiveSizeBytes=$row.SizeBytes;ArchiveSha256=$row.Sha256;SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1="";IdentityBasis=$basis;Result="GENERATED_PACKAGE_METADATA"});continue
  }
  $srcRel=if($rel -ceq "Cargo.toml.orig"){"Cargo.toml"}else{$rel}
  $upstream=if($packagePath){"$packagePath/$srcRel"}else{$srcRel}
  $archiveFile=Join-Path $tree ($rel.Replace("/",[IO.Path]::DirectorySeparatorChar))
  if(-not(Test-Path -LiteralPath $archiveFile -PathType Leaf)){throw "Archive member missing: $rel"}
  $destination=Join-Path $filesRoot ($rel.Replace("/",[IO.Path]::DirectorySeparatorChar))
  $record=Get-PinnedGitSourceFile -Repository $repo -Commit $commit -Path $upstream -Destination $destination
  $sha=(Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant();$size=[int64](Get-Item -LiteralPath $archiveFile).Length
  if($sha -cne $record.Sha256 -or $size -ne [int64]$record.SizeBytes){throw "Archive member '$rel' differs from pinned source '$upstream'."}
  if($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1){throw "Git blob SHA-1 mismatch for '$upstream'."}
  $crosswalk.Add([pscustomobject]@{ArchivePath=$rel;UpstreamPath=$upstream;Commit=$commit;Role=$row.Role;ArchiveSizeBytes=$size;ArchiveSha256=$sha;SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256;ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1;IdentityBasis=$basis;Result="True"})
  $role=if($rel -in @("LICENSE-APACHE","LICENSE-MIT")){"PACKAGE_LICENSE_TEXT_CANDIDATE"}elseif($rel -ceq "Cargo.toml.orig"){"PUBLISHED_SOURCE_PACKAGE_MANIFEST"}else{"PUBLISHED_PACKAGE_SOURCE"}
  $source.Add([pscustomobject]@{Repository=$repo;Commit=$commit;SourcePath=$upstream;SizeBytes=$record.SizeBytes;Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl;IdentityBasis=$basis;EvidenceRole=$role})
 }
 $generated=@($crosswalk|Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count;$matched=@($crosswalk|Where-Object Result -ceq "True").Count
 if($matched -eq 0 -or $matched -ne ($packageRows.Count-$generated)){throw "Not every original package file matched the pinned Git tree."}
 foreach($candidate in @("LICENSE-APACHE","LICENSE-MIT")){if(@($crosswalk|Where-Object{$_.ArchivePath -ceq $candidate -and $_.Result -ceq "True"}).Count -ne 1){throw "Missing exact source match for $candidate."}}
 $probes=[Collections.Generic.List[object]]::new()
 foreach($path in @("LICENSE-APACHE","LICENSE-MIT","LICENSE","LICENSE.txt","COPYING","NOTICE","README.md","Cargo.toml")){
  try{$rec=Get-PinnedGitSourceFile -Repository $repo -Commit $commit -Path $path -Destination (Join-Path $contextRoot $path);$probes.Add([pscustomobject]@{Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="True";SizeBytes=$rec.SizeBytes;Sha256=$rec.Sha256;GitBlobSha1=$rec.ActualGitBlobSha1;EvidencePath=(Join-Path $contextRoot $path);IdentityBasis=$basis})}
  catch{if($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for'){$probes.Add([pscustomobject]@{Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="False";SizeBytes="";Sha256="";GitBlobSha1="";EvidencePath="";IdentityBasis=$basis})}else{throw}}
 }
 $probes|Export-Csv -LiteralPath (Join-Path $OutputDirectory "scoped-tls-hkt-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}finally{Clear-PinnedGitSourceStores}
$identity|Export-Csv -LiteralPath (Join-Path $OutputDirectory "scoped-tls-hkt-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk|Export-Csv -LiteralPath (Join-Path $OutputDirectory "scoped-tls-hkt-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source|Export-Csv -LiteralPath (Join-Path $OutputDirectory "scoped-tls-hkt-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath=Join-Path $OutputDirectory "scoped-tls-hkt-source-evidence-sha256.csv";$manifest=[Collections.Generic.List[object]]::new()
foreach($f in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force|Where-Object{$_.FullName -ne $manifestPath}|Sort-Object FullName)){$rel=$f.FullName.Substring($OutputDirectory.Length).TrimStart([IO.Path]::DirectorySeparatorChar,[IO.Path]::AltDirectorySeparatorChar).Replace("\","/");$manifest.Add([pscustomobject]@{RelativePath=$rel;SizeBytes=[int64]$f.Length;Sha256=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})}
$manifest|Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every original scoped-tls-hkt archive file matches Diggsey/scoped-tls-hkt@$commit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Both package license candidates are retained and match the immutable source tree."

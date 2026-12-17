[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)){throw "ArchiveEvidenceDirectory is required."}
if([string]::IsNullOrWhiteSpace($OutputDirectory)){
 $OutputDirectory=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-fnv-1.0.7-source-"+(Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory=[System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory=[System.IO.Path]::GetFullPath($OutputDirectory)
$archive=Import-Csv -LiteralPath (Join-Path $ArchiveEvidenceDirectory "fnv-crate-archive.csv")
if(@($archive).Count -ne 1 -or $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
   $archive.LicenseExpressionOriginal -cne "Apache-2.0 / MIT" -or
   $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH"){throw "fnv archive evidence preconditions failed."}
$repo="servo/rust-fnv"
if($archive.Repository -cne "https://github.com/$repo"){throw "Unexpected fnv upstream repository."}
$commit=[string]$archive.VcsCommit
$packagePath=([string]$archive.VcsPathInRepository).Replace("\","/").Trim("/")
if($commit -notmatch '^[0-9a-f]{40}$' -or $packagePath -match '(^|/)\.\.?(/|$)'){throw "Invalid fnv immutable source identity."}
$tree=Join-Path $ArchiveEvidenceDirectory "package-tree\fnv-1.0.7"
$files=@(Import-Csv -LiteralPath (Join-Path $ArchiveEvidenceDirectory "fnv-package-files.csv"))
$cross=[System.Collections.Generic.List[object]]::new()
$source=[System.Collections.Generic.List[object]]::new()
foreach($f in $files){
 $rel=([string]$f.RelativePath).Replace("\","/").Trim("/")
 if($rel -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")){
  $cross.Add([pscustomobject]@{ArchivePath=$rel;UpstreamPath="";Commit=$commit;ArchiveSha256=$f.Sha256;SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1="";Result="GENERATED_PACKAGE_METADATA"})
  continue
 }
 $srcRel=if($rel -ceq "Cargo.toml.orig"){"Cargo.toml"}else{$rel}
 $upstream=if([string]::IsNullOrWhiteSpace($packagePath)){$srcRel}else{"$packagePath/$srcRel"}
 $archiveFile=Join-Path $tree ($rel.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
 $dest=Join-Path (Join-Path $OutputDirectory "upstream-files") ($srcRel.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
 $record=Get-PinnedGitSourceFile -Repository $repo -Commit $commit -Path $upstream -Destination $dest
 $sha=(Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
 $size=[int64](Get-Item -LiteralPath $archiveFile).Length
 if($sha -cne $record.Sha256 -or $size -ne [int64]$record.SizeBytes){throw "fnv archive source member mismatch: $rel"}
 $cross.Add([pscustomobject]@{ArchivePath=$rel;UpstreamPath=$upstream;Commit=$commit;ArchiveSha256=$sha;SourceSha256=$record.Sha256;ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1;Result="True"})
 $source.Add([pscustomobject]@{Repository=$repo;Commit=$commit;SourcePath=$upstream;SizeBytes=$record.SizeBytes;Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$dest;RawUrl=$record.RawUrl})
}
if(@($cross|Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -gt 0){throw "fnv source crosswalk failed."}
$cross|Export-Csv -LiteralPath (Join-Path $OutputDirectory "fnv-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source|Export-Csv -LiteralPath (Join-Path $OutputDirectory "fnv-upstream-source-evidence.csv") -NoTypeInformation -Encoding UTF8

$probeNames=@("LICENSE-APACHE","LICENSE-MIT","LICENSE","LICENSE.txt","COPYING","NOTICE","README.md","Cargo.toml")
$probes=[System.Collections.Generic.List[object]]::new()
foreach($path in $probeNames){
 $dest=Join-Path (Join-Path $OutputDirectory "upstream-context") $path
 try{
  $rec=Get-PinnedGitSourceFile -Repository $repo -Commit $commit -Path $path -Destination $dest
  $probes.Add([pscustomobject]@{Path=$path;Exists="True";SizeBytes=$rec.SizeBytes;Sha256=$rec.Sha256;GitBlobSha1=$rec.ActualGitBlobSha1;EvidencePath=$dest})
  $source.Add([pscustomobject]@{Repository=$repo;Commit=$commit;SourcePath=$path;SizeBytes=$rec.SizeBytes;Sha256=$rec.Sha256;GitBlobSha1=$rec.ActualGitBlobSha1;EvidencePath=$dest;RawUrl=$rec.RawUrl})
 }catch{
  if($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for'){
   $probes.Add([pscustomobject]@{Path=$path;Exists="False";SizeBytes="";Sha256="";GitBlobSha1="";EvidencePath=""})
  }else{throw}
 }
}
$probes|Export-Csv -LiteralPath (Join-Path $OutputDirectory "fnv-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
$source|Export-Csv -LiteralPath (Join-Path $OutputDirectory "fnv-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifest=[System.Collections.Generic.List[object]]::new()
foreach($f in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse)){
 $rel=$f.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
 $manifest.Add([pscustomobject]@{RelativePath=$rel;SizeBytes=[int64]$f.Length;Sha256=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest|Export-Csv -LiteralPath (Join-Path $OutputDirectory "fnv-source-evidence-sha256.csv") -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] fnv 1.0.7 pinned Cargo VCS source crosswalk matched archive members by size, SHA-256 and Git blob SHA-1."

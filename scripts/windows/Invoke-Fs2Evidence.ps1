[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
if([string]::IsNullOrWhiteSpace($OutputRoot)){$OutputRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-fs2-0.4.3-"+(Get-Date -Format "yyyyMMdd-HHmmss"))}
$OutputRoot=[System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut=Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut=Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force|Out-Null
& (Join-Path $PSScriptRoot "Export-Fs2ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if($LASTEXITCODE -ne 0){throw "fs2 archive exporter failed."}
& (Join-Path $PSScriptRoot "Export-Fs2SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if($LASTEXITCODE -ne 0){throw "fs2 source exporter failed."}
$archive=Import-Csv (Join-Path $archiveOut "fs2-crate-archive.csv")
$cross=@(Import-Csv (Join-Path $sourceOut "fs2-source-crosswalk.csv"))
if($archive.Package -cne "fs2" -or $archive.Version -cne "0.4.3" -or
   $archive.CargoLockSha256 -cne "9564fc758e15025b46aa6643b1b77d047d1a56a1aea6e01002ac0c7026876213" -or
   $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
   $archive.ArchiveMemberCount -ne "11" -or $archive.LicenseNoticeCandidateCount -ne "2" -or
   $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
   $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
   $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
   $archive.CargoVcsMetadataPresent -cne "False" -or
   -not [string]::IsNullOrWhiteSpace([string]$archive.VcsCommit) -or
   -not [string]::IsNullOrWhiteSpace([string]$archive.VcsPathInRepository) -or
   @($cross|Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -gt 0 -or
   @($cross|Where-Object Result -eq "True").Count -ne 10){throw "Final fs2 archive/source assertions failed."}
$summary=@(
 "# P0.87 fs2 0.4.3 Evidence Summary","",
 "- Exact crates.io archive SHA-256 matches the LiveKit Cargo.lock.",
 "- The archive has no Cargo VCS metadata; source identity is based on the 0.4.3 release tag and complete ten-file crosswalk.",
 "- All ten published source-tree files match the pinned release commit by size, SHA-256 and Git blob SHA-1.",
 "- Original package license metadata is preserved as MIT/Apache-2.0, unresolved.",
 "- Both Apache and MIT package-local license texts are captured and hashed.",
 "- Published source files are crosswalked to immutable upstream Git source by size, SHA-256 and Git blob SHA-1.",
 "- Pinned upstream license and package-context probes are separate from archive evidence.",
 "- The P1 queue row remains OPEN pending human selection and notice-scope review."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "fs2-0.4.3-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.87 fs2 0.4.3 archive/source evidence verified."

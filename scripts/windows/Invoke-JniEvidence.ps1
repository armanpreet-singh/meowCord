[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
if([string]::IsNullOrWhiteSpace($OutputRoot)){$OutputRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-jni-0.21.1-"+(Get-Date -Format "yyyyMMdd-HHmmss"))}
$OutputRoot=[System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut=Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut=Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force|Out-Null
& (Join-Path $PSScriptRoot "Export-JniArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if($LASTEXITCODE -ne 0){throw "jni archive exporter failed."}
& (Join-Path $PSScriptRoot "Export-JniSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if($LASTEXITCODE -ne 0){throw "jni source exporter failed."}
$archive=Import-Csv (Join-Path $archiveOut "jni-crate-archive.csv")
$cross=@(Import-Csv (Join-Path $sourceOut "jni-source-crosswalk.csv"))
if($archive.Package -cne "jni" -or $archive.Version -cne "0.21.1" -or
   $archive.CargoLockSha256 -cne "1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97" -or
   $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
   $archive.LicenseNoticeCandidateCount -ne "2" -or $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
   $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
   $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
   $archive.SourceRepository -cne "jni-rs/jni-rs" -or
   @($cross|Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -gt 0 -or
   @($cross|Where-Object Result -eq "True").Count -le 0 -or
   @($cross|Where-Object Result -eq "True").Count -ne @($cross|Where-Object Result -ne "GENERATED_PACKAGE_METADATA").Count){throw "Final jni archive/source assertions failed."}
$summary=@(
 "# P0.89 jni 0.21.1 Evidence Summary","",
 "- Exact crates.io archive SHA-256 matches the LiveKit Cargo.lock.",
 "- The archive Cargo VCS metadata presence/absence is recorded; source identity is anchored by the 0.21.1 release tag commit and complete seven-file crosswalk.",
 "- All non-generated original published source-tree files match the pinned 0.21.1 release tag commit by size, SHA-256 and Git blob SHA-1.",
 "- Original package license metadata is preserved as MIT/Apache-2.0, unresolved.",
 "- Both package-local Apache and MIT license texts are captured and matched to the pinned source.",
 "- The README expressly states the package is licensed under either license at the recipient’s option; preserve this wording as source evidence without rewriting Cargo metadata.",
 "- Published source files are crosswalked to immutable upstream Git source by size, SHA-256 and Git blob SHA-1.",
 "- Pinned upstream license and package-context probes are separate from archive evidence.",
 "- The P1 queue row remains OPEN pending human license review; the README's at-your-option wording is retained as source evidence, not used to rewrite the raw Cargo value."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "jni-0.21.1-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.89 jni 0.21.1 archive/source evidence verified."

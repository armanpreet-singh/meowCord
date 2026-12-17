[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
if([string]::IsNullOrWhiteSpace($OutputRoot)){$OutputRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-fnv-1.0.7-"+(Get-Date -Format "yyyyMMdd-HHmmss"))}
$OutputRoot=[System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut=Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut=Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force|Out-Null
& (Join-Path $PSScriptRoot "Export-Fnv107ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if($LASTEXITCODE -ne 0){throw "fnv archive exporter failed."}
& (Join-Path $PSScriptRoot "Export-Fnv107SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if($LASTEXITCODE -ne 0){throw "fnv source exporter failed."}
$archive=Import-Csv (Join-Path $archiveOut "fnv-crate-archive.csv")
$cross=@(Import-Csv (Join-Path $sourceOut "fnv-source-crosswalk.csv"))
if($archive.ArchiveChecksumMatchesCargoLock -cne "True" -or $archive.LicenseNoticeCandidateCount -ne "2" -or
   $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
   @($cross|Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -gt 0){throw "Final fnv archive/source assertions failed."}
$summary=@(
 "# P0.85 fnv 1.0.7 Evidence Summary","",
 "- Exact crates.io archive SHA-256 matches the LiveKit Cargo.lock.",
 "- Original package license metadata is preserved as Apache-2.0 / MIT, unresolved.",
 "- Both Apache and MIT package-local license texts are captured and hashed.",
 "- Published source files are crosswalked to immutable upstream Git source by size, SHA-256 and Git blob SHA-1.",
 "- Pinned upstream license and package-context probes are separate from archive evidence.",
 "- The P1 queue row remains OPEN pending human selection and notice-scope review."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "fnv-1.0.7-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.85 fnv 1.0.7 archive/source evidence verified."

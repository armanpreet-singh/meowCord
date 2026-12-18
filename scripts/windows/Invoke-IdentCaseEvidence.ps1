[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
if([string]::IsNullOrWhiteSpace($OutputRoot)){$OutputRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-ident_case-1.0.1-"+(Get-Date -Format "yyyyMMdd-HHmmss"))}
$OutputRoot=[System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut=Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut=Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force|Out-Null
& (Join-Path $PSScriptRoot "Export-IdentCaseArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if($LASTEXITCODE -ne 0){throw "ident_case archive exporter failed."}
& (Join-Path $PSScriptRoot "Export-IdentCaseSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if($LASTEXITCODE -ne 0){throw "ident_case source exporter failed."}
$archive=Import-Csv (Join-Path $archiveOut "ident_case-crate-archive.csv")
$cross=@(Import-Csv (Join-Path $sourceOut "ident_case-source-crosswalk.csv"))
if($archive.Package -cne "ident_case" -or $archive.Version -cne "1.0.1" -or
   $archive.CargoLockSha256 -cne "b9e0384b61958566e926dc50660321d12159025e767c18e043daf26b70104c39" -or
   $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
   $archive.LicenseNoticeCandidateCount -ne "1" -or $archive.LicenseNoticeCandidatePaths -cne "LICENSE" -or
   $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
   $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
   $archive.SourceRepository -cne "TedDriggs/ident_case" -or
   @($cross|Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -gt 0 -or
   @($cross|Where-Object Result -eq "True").Count -ne 7){throw "Final ident_case archive/source assertions failed."}
$summary=@(
 "# P0.88 ident_case 1.0.1 Evidence Summary","",
 "- Exact crates.io archive SHA-256 matches the LiveKit Cargo.lock.",
 "- The archive Cargo VCS metadata presence/absence is recorded; source identity is anchored by the 1.0.1 version-bump commit and complete seven-file crosswalk.",
 "- All seven original published source-tree files match the pinned 1.0.1 version-bump commit by size, SHA-256 and Git blob SHA-1.",
 "- Original package license metadata is preserved as MIT/Apache-2.0, unresolved.",
 "- The single captured package-local LICENSE is MIT-only; no Apache license file was found in the published package.",
 "- The README does not clarify the second license component.",
 "- Published source files are crosswalked to immutable upstream Git source by size, SHA-256 and Git blob SHA-1.",
 "- Pinned upstream license and package-context probes are separate from archive evidence.",
 "- The P1 queue row remains OPEN because source evidence shows a MIT-only LICENSE while package metadata declares MIT/Apache-2.0."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "ident_case-1.0.1-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.88 ident_case 1.0.1 archive/source evidence verified."

[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
if([string]::IsNullOrWhiteSpace($OutputRoot)){$OutputRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-jni-0.21.1-"+(Get-Date -Format "yyyyMMdd-HHmmss"))}
$OutputRoot=[System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut=Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut=Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force|Out-Null
& (Join-Path $PSScriptRoot "Export-Jni0211ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if($LASTEXITCODE -ne 0){throw "jni 0.21.1 archive exporter failed."}
& (Join-Path $PSScriptRoot "Export-Jni0211SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if($LASTEXITCODE -ne 0){throw "jni 0.21.1 source exporter failed."}
$archive=Import-Csv (Join-Path $archiveOut "jni-crate-archive.csv")
$cross=@(Import-Csv (Join-Path $sourceOut "jni-source-crosswalk.csv"))
$trueRows=@($cross|Where-Object Result -ceq "True")
$generatedRows=@($cross|Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$licenseRows=@($trueRows|Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") })
if($archive.Package -cne "jni" -or $archive.Version -cne "0.21.1" -or
   $archive.CargoLockSha256 -cne "1a87aa2bb7d2af34197c04845522473242e1aa17c12f4935d5856491a7fb8c97" -or
   $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
   $archive.LicenseNoticeCandidateCount -ne "2" -or $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
   $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
   $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
   $archive.SourceRepository -cne "jni-rs/jni-rs" -or
   $archive.CargoVcsMetadataPresent -cne "True" -or
   $archive.VcsCommit -cne "09a5911358ffa846b5c85451c050a0e64669e863" -or
   -not [string]::IsNullOrWhiteSpace([string]$archive.VcsPathInRepository) -or
   $trueRows.Count -eq 0 -or $trueRows.Count -ne ($cross.Count-$generatedRows.Count) -or
   $licenseRows.Count -ne 2){throw "Final jni 0.21.1 archive/source assertions failed."}
$summary=@(
 "# P0.89 jni 0.21.1 Evidence Summary","",
 "- Exact crates.io archive SHA-256 matches the LiveKit Cargo.lock.",
 "- Cargo VCS metadata is present and pins the signed upstream v0.21.1 release tag commit; the package path is repository root.",
 "- Every original published package member matches the pinned Git tree by byte size, SHA-256 and Git blob SHA-1; generated Cargo metadata is classified separately.",
 "- Both package-local LICENSE-APACHE and LICENSE-MIT files are preserved and match pinned source.",
 "- The pinned README says the project is licensed under either license at the recipient's option.",
 "- Original Cargo metadata MIT/Apache-2.0 remains UNRESOLVED_LEGACY_SLASH; source wording is preserved without rewriting the Cargo expression.",
 "- The P1 queue row remains OPEN pending human review; no license or redistribution approval is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "jni-0.21.1-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.89 jni 0.21.1 archive/source evidence verified."

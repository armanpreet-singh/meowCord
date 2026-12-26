[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference="Stop"
if([string]::IsNullOrWhiteSpace($OutputRoot)){$OutputRoot=Join-Path ([IO.Path]::GetTempPath()) ("meowCord-scoped-tls-hkt-0.1.5-"+(Get-Date -Format "yyyyMMdd-HHmmss"))}
$OutputRoot=[IO.Path]::GetFullPath($OutputRoot);$archiveOut=Join-Path $OutputRoot "crate-archive-evidence";$sourceOut=Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force|Out-Null
& (Join-Path $PSScriptRoot "Export-ScopedTlsHkt015ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if($LASTEXITCODE -ne 0){throw "Archive evidence exporter failed."}
& (Join-Path $PSScriptRoot "Export-ScopedTlsHkt015SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if($LASTEXITCODE -ne 0){throw "Pinned source exporter failed."}
$archiveRows=@(Import-Csv -LiteralPath (Join-Path $archiveOut "scoped-tls-hkt-crate-archive.csv"));$crosswalk=@(Import-Csv -LiteralPath (Join-Path $sourceOut "scoped-tls-hkt-source-crosswalk.csv"));$identity=@(Import-Csv -LiteralPath (Join-Path $sourceOut "scoped-tls-hkt-source-identity.csv"))
foreach($readme in @((Join-Path $archiveOut "package-tree\scoped-tls-hkt-0.1.5\README.md"),(Join-Path $sourceOut "upstream-files\README.md"))){
 if(-not(Test-Path -LiteralPath $readme -PathType Leaf)){throw "Published or pinned README missing."}
 if((Get-Content -LiteralPath $readme -Raw) -notmatch "(?is)licensed\s+under\s+either[\s\S]*?at\s+your\s+option"){throw "Published or pinned README lacks the expected either-at-option wording."}
}
$matched=@($crosswalk|Where-Object Result -ceq "True");$generated=@($crosswalk|Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
if($archiveRows.Count -ne 1 -or $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or $archiveRows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or $archiveRows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or $archiveRows[0].VcsCommit -notmatch '^[0-9a-f]{40}$' -or $archiveRows[0].LicenseNoticeCandidateCount -ne "2" -or $archiveRows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or $identity.Count -ne 1 -or $identity[0].Commit -cne $archiveRows[0].VcsCommit -or $identity[0].IdentityBasis -cne "PUBLISHED_CARGO_VCS_METADATA_AND_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK" -or $matched.Count -eq 0 -or $matched.Count -ne ($crosswalk.Count-$generated.Count)){throw "Final archive/source evidence assertions failed."}
$summary=@("# P0.109 scoped-tls-hkt 0.1.5 Evidence Summary","","- Published archive SHA-256 matches the exact Slint/Tokio Cargo.lock checksum.","- Every original published package file matches the embedded immutable upstream commit by size, SHA-256 and Git blob SHA-1.","- LICENSE-APACHE and LICENSE-MIT are preserved as separate package-local candidates.","- Raw Cargo license metadata remains MIT/Apache-2.0; the slash remains unresolved in SPDX terms.","- Published and pinned README files explicitly state Apache-2.0 or MIT at the recipient's option.","- No release tag, license approval, compatibility or redistribution decision is asserted; the P1 human review remains OPEN.")
Set-Content -LiteralPath (Join-Path $OutputRoot "scoped-tls-hkt-0.1.5-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.109 scoped-tls-hkt archive, immutable source crosswalk and license evidence validated."

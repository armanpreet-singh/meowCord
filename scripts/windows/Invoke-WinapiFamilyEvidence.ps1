[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {$OutputRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-winapi-family-"+(Get-Date -Format "yyyyMMdd-HHmmss"))}
$OutputRoot=[System.IO.Path]::GetFullPath($OutputRoot);New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
$archiveOut=Join-Path $OutputRoot "crate-archive-evidence";$sourceOut=Join-Path $OutputRoot "upstream-source-evidence"
& (Join-Path $PSScriptRoot "Export-WinapiFamilyArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) {throw "winapi family archive exporter failed."}
& (Join-Path $PSScriptRoot "Export-WinapiFamilySourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) {throw "winapi family source/build exporter failed."}
$archives=@(Import-Csv (Join-Path $archiveOut "winapi-family-crate-archives.csv"))
$locks=@(Import-Csv (Join-Path $archiveOut "winapi-family-lock-verification.csv"))
$cross=@(Import-Csv (Join-Path $sourceOut "winapi-family-source-crosswalk.csv"))
$generated=@($cross | Where-Object {$_.Result -ceq "GENERATED_CARGO_PACKAGE_METADATA"})
$matched=@($cross | Where-Object {$_.Result -ceq "True"})
$imports=@(Import-Csv (Join-Path $sourceOut "winapi-gnu-import-library-inventory.csv"))
$build=@(Import-Csv (Join-Path $sourceOut "winapi-build-script-analysis.csv"))
if ($archives.Count -ne 3 -or $locks.Count -ne 3) {throw "Expected three exact archive and lock verification records."}
if ($matched.Count -eq 0 -or $matched.Count -ne ($cross.Count-$generated.Count)) {throw "Incomplete pinned source crosswalk."}
foreach ($helper in @("winapi-i686-pc-windows-gnu","winapi-x86_64-pc-windows-gnu")) {
 $expectedRows=@($archives | Where-Object {$_.Package -ceq $helper})
 $actualCount=@($imports | Where-Object {$_.Package -ceq $helper}).Count
 if ($expectedRows.Count -ne 1 -or $actualCount -ne [int]$expectedRows[0].GnuImportLibraryCount) {
  throw "Incomplete or mismatched GNU import-library crosswalk for $helper."
 }
}
if (@($build | Where-Object {$_.Evidence -ceq "SYSTEM_LIBRARY_LINK_CANDIDATE"}).Count -eq 0) {throw "No root winapi system link directives were identified."}
$summary=@(
 "# P0.95 winapi 0.3.9 package-family evidence","",
 "- Exact winapi 0.3.9 and both GNU helper crates 0.4.0 match their LiveKit Cargo.lock archive checksums.",
 "- Root winapi Cargo VCS metadata and signed tag 0.3.9 pin root source to commit 796a8e6c2971dc2ff1bcff166e6671284f9b5b6b.",
 "- The GNU helper archives omit Cargo VCS metadata. Their published files crosswalk to i686/ and x86_64/ subtrees at separate signature-verified commit b76bbbf40dbfe5bec35a566caa70fd852824213a.",
 "- All non-generated published files crosswalk to immutable Git tree blobs by byte size and Git blob SHA-1. Generated Cargo metadata is separated.",
 "- Root winapi build.rs features are mapped through its dependency graph to system-library link candidates. Default link kind and target-specific prefix rules are captured.",
 "- The two GNU helper packages contain architecture-specific lib archive payloads. Their build scripts add a native search path only for matching GNU targets.",
 "- These GNU helpers are target-specific and are not asserted as active payload for meowCord's x86_64-pc-windows-msvc build.",
 "- Preserve raw MIT/Apache-2.0 unchanged. All three P1 package review rows remain OPEN; this is provenance evidence, not legal clearance."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "winapi-family-evidence-summary.md") -Value $summary -Encoding UTF8
$manifest=Join-Path $OutputRoot "winapi-family-evidence-sha256.csv";$rows=[System.Collections.Generic.List[object]]::new()
foreach ($f in @(Get-ChildItem -LiteralPath $OutputRoot -File -Recurse | Where-Object {$_.FullName -cne $manifest} | Sort-Object FullName)) {$rows.Add([pscustomobject]@{RelativePath=$f.FullName.Substring($OutputRoot.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/");SizeBytes=[int64]$f.Length;Sha256=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})}
$rows | Export-Csv $manifest -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] P0.95 winapi family archive, source and build evidence complete."

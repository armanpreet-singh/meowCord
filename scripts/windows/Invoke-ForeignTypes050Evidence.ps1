[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-foreign-types-0.5.0-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null

& (Join-Path $PSScriptRoot "Export-ForeignTypes050ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) { throw "foreign-types archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-ForeignTypes050SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) { throw "foreign-types pinned source exporter failed." }

$archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveOut "foreign-types-crate-archive.csv"))
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOut "foreign-types-source-crosswalk.csv"))
$identity = @(Import-Csv -LiteralPath (Join-Path $sourceOut "foreign-types-source-identity.csv"))
$matched = @($crosswalk | Where-Object Result -ceq "True")
$generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
if ($archiveRows.Count -ne 1 -or
    $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archiveRows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archiveRows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archiveRows[0].LicenseNoticeCandidateCount -ne "2" -or
    $archiveRows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archiveRows[0].BuildScriptPresent -cne "False" -or
    $archiveRows[0].NormalDependencies -cne "foreign-types-macros;foreign-types-shared" -or
    $identity.Count -ne 1 -or
    [string]::IsNullOrWhiteSpace([string]$identity[0].Commit) -or
    $matched.Count -eq 0 -or
    $matched.Count -ne ($crosswalk.Count - $generated.Count)) {
    throw "Final foreign-types archive/source evidence assertions failed."
}
foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT")) {
    if (@($crosswalk | Where-Object { $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" }).Count -ne 1) {
        throw "Expected exactly one verified source match for package candidate $candidate."
    }
}
$summary = @(
    "# P0.103 foreign-types 0.5.0 Evidence Summary",
    "",
    "- Exact crates.io archive SHA-256 matches the unique Slint/Tokio Cargo.lock row.",
    "- Five original published package files crosswalk to the immutable upstream Git commit by byte size, SHA-256 and Git blob SHA-1.",
    "- Two generated Cargo package metadata files are separately itemized and are not treated as upstream source files.",
    "- Package-local LICENSE-APACHE and LICENSE-MIT candidates are separately captured and hash-verified.",
    "- Published Cargo VCS metadata provides the exact commit but omits optional path_in_vcs; the verified workspace member path foreign-types/ is preserved.",
    "- Package LICENSE-APACHE, LICENSE-MIT and README workspace symlinks are captured with their link blobs and resolved root-file target hashes.",
    "- Original Cargo license expression remains MIT/Apache-2.0; interpretation remains unresolved legacy slash.",
    "- Normal dependencies are foreign-types-macros and foreign-types-shared; no build script is present.",
    "- Source identity is derived from published Cargo VCS metadata; otherwise v0.5.0 is accepted only after complete source crosswalk.",
    "- The P1 package-review row remains OPEN pending human review; no license approval or redistribution conclusion is made."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "foreign-types-0.5.0-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.103 foreign-types 0.5.0 archive, source crosswalk and two license candidate evidence are internally consistent."

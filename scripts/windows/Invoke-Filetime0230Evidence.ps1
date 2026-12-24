[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputRoot)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-filetime-0.2.30-" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOut = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOut = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
& (Join-Path $PSScriptRoot "Export-Filetime0230ArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOut
if ($LASTEXITCODE -ne 0) { throw "filetime archive exporter failed." }
& (Join-Path $PSScriptRoot "Export-Filetime0230SourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOut -OutputDirectory $sourceOut
if ($LASTEXITCODE -ne 0) { throw "filetime pinned source exporter failed." }
$archive = @(Import-Csv (Join-Path $archiveOut "filetime-crate-archive.csv"))
$lockRows = @(Import-Csv (Join-Path $archiveOut "filetime-lock-verification.csv"))
$crosswalk = @(Import-Csv (Join-Path $sourceOut "filetime-source-crosswalk.csv"))
$matched = @($crosswalk | Where-Object Result -ceq "True")
$generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
$licenses = @($matched | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") })
$buildRows = @($matched | Where-Object { $_.ArchivePath -ceq "build.rs" -and $_.Role -ceq "CUSTOM_BUILD_SCRIPT_SOURCE" })
$analysis = @(Import-Csv (Join-Path $sourceOut "filetime-build-script-analysis.csv"))
if ($archive.Count -ne 1 -or $archive[0].Package -cne "filetime" -or $archive[0].Version -cne "0.2.30" -or
    $archive[0].CargoLockSha256 -cne "e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7" -or
    $archive[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or $archive[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive[0].VcsCommit -cne "13bf4e976d2488444a9c0245fe05bf177126cb28" -or
    $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio" -or
    $matched.Count -eq 0 -or $matched.Count -ne ($crosswalk.Count - $generated.Count) -or
    $licenses.Count -ne 2 -or $buildRows.Count -ne 1 -or $analysis.Count -ne 1 -or
    $analysis[0].RustcVersionProbe -cne "True" -or $analysis[0].EmitsCfgRust199 -cne "True" -or
    $analysis[0].CargoLinkLibDirective -cne "False" -or $analysis[0].CargoLinkSearchDirective -cne "False" -or
    $analysis[0].CcBuildUsage -cne "False" -or $analysis[0].CmakeUsage -cne "False") {
    throw "Final filetime 0.2.30 archive/source/build-script assertions failed."
}
$summary = @(
    "# P0.98 filetime 0.2.30 Evidence Summary","",
    "- Exact crates.io archive SHA-256 matches the single Slint/Tokio Cargo.lock package record.",
    "- Published Cargo.toml and Cargo.toml.orig preserve package identity, repository and raw license value.",
    "- Cargo VCS metadata pins the immutable upstream 0.2.30 release commit at repository root.",
    "- Every original published archive member matches the pinned Git tree by byte size, SHA-256 and Git blob SHA-1; generated Cargo metadata is classified separately.",
    "- LICENSE-APACHE and LICENSE-MIT are captured from the published archive and match the pinned source.",
    "- build.rs is crosswalked to pinned source; it probes rustc version and emits rust_199 cfg.",
    "- No native link directive, cc::Build usage or cmake::Config usage was observed in filetime build.rs; not a full transitive native-link audit.",
    "- Preserve MIT/Apache-2.0 as UNRESOLVED_LEGACY_SLASH; the P1 review row remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "filetime-0.2.30-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] P0.98 filetime 0.2.30 archive, pinned-source and build-script evidence is internally consistent."

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$path = Join-Path $PSScriptRoot "Export-LibseatPairCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "libseat pair archive exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw

$required = @(
    "libseat 0.2.4", "libseat-sys 0.2.0",
    "6656c69b6e0366ffb83faa232f3e4fda5fc91161722d140f2c95ce2e90b1ef31",
    "e8a484fa48be5f62a8d3ffed767779d0ab808cfead91de98ef4362d469097dfb",
    "00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c",
    "cfc67eeb449b5a034a192a2fa8d23ca44d59832d",
    "PolyMeilex/libseat-rs", "libseat-sys", "cargo-vcs-info.json",
    "ArchiveChecksumMatchesCargoLock", "VcsPathMetadataStatus",
    "LICENSE_OR_NOTICE_FILE", "PUBLISHED_CARGO_VCS_PROVENANCE",
    "Get-LockRows", "Assert-SafeEntry", "Get-Sha256",
    "pkg_config::probe_library", "cc::Build::new", "use_bindgen"
)
foreach ($needle in $required) {
    if (-not $source.Contains($needle)) { throw "libseat pair archive exporter is missing required control: $needle" }
}

if ($source -notmatch 'PackageRoot\s*=\s*"libseat-0\.2\.4"' -or
    $source -notmatch 'PackageRoot\s*=\s*"libseat-sys-0\.2\.0"' -or
    $source -notmatch 'UpstreamPackagePath\s*=\s*""' -or
    $source -notmatch 'UpstreamPackagePath\s*=\s*"libseat-sys"') {
    throw "The two crate package roots/source paths must remain distinct."
}
if ($source -notmatch 'VcsCommit\s*=\s*"00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c"' -or
    $source -notmatch 'VcsCommit\s*=\s*"cfc67eeb449b5a034a192a2fa8d23ca44d59832d"') {
    throw "Each crate must retain its own package-specific source commit pin."
}
if ($source -notmatch 'ArchiveChecksumMatchesCargoLock\s*=\s*"True"' -or
    $source -notmatch 'VcsCommit\s*=\s*\$actualCommit' -or
    $source -notmatch 'PackageFileCount\s*=\s*\$filesLocal\.Count') {
    throw "Archive checksum, VCS identity and complete package file inventory must be recorded."
}
if ($source -notmatch 'tar\.exe' -and -not $source.Contains('Get-Command tar.exe')) {
    throw "Archive exporter must use the Windows tar.exe verifier."
}
if (-not $source.Contains("P0.17 review rows remain OPEN")) {
    throw "Archive evidence must preserve OPEN review status and avoid a legal clearance conclusion."
}

if (-not $source.Contains('$hiddenSnapshotFile.FullName') -or
    -not $source.Contains('Remove-Item -LiteralPath $hiddenSnapshotFile.FullName -Force') -or
    -not $source.Contains('vcs-provenance/')) {
    throw "Hidden package snapshot duplicates must be excluded from artifact manifests while Cargo VCS JSON is retained under a non-hidden evidence path."
}

Write-Host "[PASS] Two package identities, checksums, commits and source paths are pinned independently."
Write-Host "[PASS] Tar path/type checks, lockfile uniqueness, manifest identity and Cargo VCS comparisons are present."
Write-Host "[PASS] Native build/link controls, package file hashes and license/notice candidate capture are guarded."
Write-Host "[PASS] Archive evidence preserves P0.17 OPEN status."

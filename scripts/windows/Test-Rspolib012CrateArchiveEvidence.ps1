[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "Export-Rspolib012CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "rspolib archive exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$required = @(
    "rspolib 0.1.2",
    "4fda9a7796aff63a7b1b39ccc93fffaaf65e20042984b4843041a49ca4677535",
    "https://github.com/mondeja/rspolib",
    "registry+https://github.com/rust-lang/crates.io-index",
    ".cargo_vcs_info.json",
    "VcsPathMetadataStatus",
    "CargoLockChecksumSha256",
    "Cargo.toml.orig",
    '$originalManifest',
    "LicenseFileDeclared",
    "LICENSE_OR_NOTICE_FILE",
    "BuildScriptClassification",
    "PURE_RUST_CODE_GENERATION",
    "NativeLinkSignalPresent",
    "Get-LockRows",
    "Assert-SafeEntry",
    "Get-Sha256",
    "P0.17 rspolib review row remains OPEN"
)
foreach ($needle in $required) {
    if (-not $source.Contains($needle)) { throw "rspolib archive exporter is missing required control: $needle" }
}
if ($source -notmatch 'Name\s*=\s*"rspolib"' -or $source -notmatch 'Version\s*=\s*"0\.1\.2"' -or
    $source -notmatch 'PackageRoot\s*=\s*"rspolib-0\.1\.2"') {
    throw "The archive exporter must pin the exact rspolib package name/version/root."
}
if ($source -notmatch 'ArchiveChecksumMatchesCargoLock\s*=\s*"True"' -or
    $source -notmatch 'VcsCommit\s*=\s*\$commit' -or
    $source -notmatch 'VcsPathInRepository\s*=\s*\$vcsPathValue') {
    throw "Published checksum and archive-derived Cargo VCS identity must be recorded."
}
if ($source -notmatch 'OUT_DIR' -or $source -notmatch 'poparser-transitions\.rs' -or
    $source -notmatch 'cargo:rerun-if-changed=build\.rs') {
    throw "rspolib build.rs pure-Rust code-generation signals are not guarded."
}
if ($source -notmatch 'NativeLinkSignalPresent\s*=\s*\$nativeLinkSignal' -or
    $source -notmatch 'BuildScriptClassification\s*=\s*\$buildClassification') {
    throw "The custom-build indicator must not be conflated with native linking."
}
if ($source -notmatch 'Get-ChildItem -LiteralPath \$packageDirectory -File -Recurse -Force') {
    throw "The full published archive file inventory must include hidden package files."
}
Write-Host "[PASS] rspolib archive exporter pins the exact Cargo identity and checksum."
Write-Host "[PASS] Cargo VCS commit/path are sourced from the published archive metadata."
Write-Host "[PASS] Build script code generation and native-link classification are separate."
Write-Host "[PASS] License/notice candidates and full package file hashes are captured."
Write-Host "[PASS] P0.17 rspolib review remains OPEN."

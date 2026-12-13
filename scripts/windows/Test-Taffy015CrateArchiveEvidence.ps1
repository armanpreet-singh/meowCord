[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "Export-Taffy015CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "taffy archive exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$required = @(
    "taffy 0.15.1",
    "31f7bd2d97198df05186f93a3a3c306845f40e8b3c22bf9279cdd7e5cf5fea7d",
    "DioxusLabs/taffy",
    "0064bd54cbe38bf1d8bcd6ec6ab0704d45fb048a",
    "registry+https://github.com/rust-lang/crates.io-index",
    ".cargo_vcs_info.json",
    "VcsPathMetadataStatus",
    "CargoLockChecksumSha256",
    "Cargo.toml.orig",
    "IncludeSpecification",
    "IncludeExcludesLicenseFile",
    "LICENSE_OR_NOTICE_FILE",
    "BuildScriptPresent",
    "NO_BUILD_SCRIPT",
    "NativeLinkSignalPresent",
    "Get-LockRows",
    "Assert-SafeEntry",
    "Get-Sha256",
    "P0.17 taffy 0.15.1 review row remains OPEN"
)
foreach ($needle in $required) {
    if (-not $source.Contains($needle)) { throw "taffy archive exporter is missing required control: $needle" }
}
if ($source -notmatch 'Name\s*=\s*"taffy"' -or $source -notmatch 'Version\s*=\s*"0\.15\.1"' -or
    $source -notmatch 'PackageRoot\s*=\s*"taffy-0\.15\.1"') {
    throw "The archive exporter must pin the exact taffy package name/version/root."
}
if ($source -notmatch 'ArchiveChecksumMatchesCargoLock\s*=\s*"True"' -or
    $source -notmatch 'VcsCommit\s*=\s*\$commit' -or
    $source -notmatch 'VcsPathInRepository\s*=\s*\$vcsPathValue') {
    throw "Published checksum and archive-derived Cargo VCS identity must be recorded."
}
if (-not $source.Contains('(?ms)^include\s*=\s*\[(?<body>.*?)\]') -or
    -not $source.Contains('$includeExcludesLicenseFile')) {
    throw "Published crate include-list evidence must be captured."
}
if ($source -notmatch 'BuildScriptPresent\s*=\s*\$buildScriptPresent' -or
    $source -notmatch 'NativeLinkSignalPresent\s*=\s*\$nativeLinkSignal') {
    throw "Build-script presence and native-link status must be independently recorded."
}
if ($source -notmatch 'Get-ChildItem -LiteralPath \$packageDirectory -File -Recurse -Force') {
    throw "The full published archive file inventory must include hidden package files."
}
Write-Host "[PASS] taffy archive exporter pins exact Cargo identity, checksum and immutable v0.15.1 commit."
Write-Host "[PASS] Published manifest include-list, license/notice candidates and Cargo VCS metadata are captured."
Write-Host "[PASS] Build script presence and native-link signal are independently recorded."
Write-Host "[PASS] P0.17 taffy 0.15.1 review remains OPEN."

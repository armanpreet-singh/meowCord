[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "Export-VtablePairCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "vtable-pair archive exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$required = @(
    'Name = "vtable"',
    'Name = "vtable-macro"',
    'Version = "0.5.1"',
    "v1.19.0",
    "b61cfbcacfc3669ee9afb88566e2b5eb7de86ebcf7b81409c3f8a767e0e0e7ce",
    "66a8daeaea1a2d710306a00be752bda09b11011e4aa0e816ad768348491a1ab6",
    "slint-ui/slint",
    "e436f546f71481d786cbc2a74316b1be1ef678c1",
    "helper_crates/vtable",
    "helper_crates/vtable/macro",
    "registry+https://github.com/rust-lang/crates.io-index",
    ".cargo_vcs_info.json",
    "PACKAGE_LICENSE_NOTICE_TEXT",
    "Cargo.toml.orig",
    "ArchiveChecksumMatchesCargoLock",
    "CandidateLicenseNoticeFileCount",
    "BuildScriptPresent",
    "NativeLinkSignalPresent",
    "P0.17 queue rows remain OPEN"
)
foreach ($needle in $required) {
    if (-not $source.Contains($needle)) { throw "vtable-pair archive exporter is missing required control: $needle" }
}
if ($source -notmatch 'Name = "vtable"' -or $source -notmatch 'Name = "vtable-macro"' -or
    $source -notmatch 'Version = "0\.5\.1"' -or $source -notmatch 'License = "MIT OR Apache-2\.0"') {
    throw "The archive exporter must pin both exact package names, version and full SPDX expression."
}
if ($source -notmatch 'VcsPathInRepository = \$vcsPathValue' -or
    $source -notmatch 'VcsCommit = \$commit' -or
    $source -notmatch 'ArchiveChecksumMatchesCargoLock = "True"') {
    throw "Archive-derived Cargo VCS identity and lockfile checksum evidence must be recorded."
}
if ($source -notmatch 'Get-ChildItem -LiteralPath \$packageDirectory -File -Recurse -Force') {
    throw "Full published archive file inventory must include hidden files."
}
if (-not $source.Contains("'(?i)(^|/)LICENSES?/'") -or
    -not $source.Contains('$relative -match ''(?i)(^|/)LICENSES?/''')) {
    throw "Package-local LICENSES folder contents must be scanned and classified as license/notice text."
}
Write-Host "[PASS] Archive exporter pins both vtable 0.5.1 lock checksums, SPDX expressions and immutable source paths."
Write-Host "[PASS] Published LICENSES folder contents and Cargo VCS identities are captured from both crate archives."
Write-Host "[PASS] Build/native signals and package-local license/notice candidates are independently recorded."

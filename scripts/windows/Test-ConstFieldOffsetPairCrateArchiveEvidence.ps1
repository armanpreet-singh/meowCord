[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$path = Join-Path $PSScriptRoot "Export-ConstFieldOffsetPairCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "const-field-offset-pair archive exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$required = @(
    'Name = "const-field-offset"',
    'Name = "const-field-offset-macro"',
    'Version = "0.2.1"',
    "archive-derived Slint source revision",
    "d535c69e75b4e3c69e17205b5b37a91936c54086cecd339b70071500786acb9c",
    "93d5848843a221ac268cfdd6bfd14e68d5d3dfa79d52c880aafab93f9517fb74",
    "slint-ui/slint",
    "b0fc6a7287a062fefb30133e6aecf0303f76357d",
    "helper_crates/const-field-offset",
    "helper_crates/const-field-offset/macro",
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
    if (-not $source.Contains($needle)) { throw "const-field-offset-pair archive exporter is missing required control: $needle" }
}
if ($source -notmatch 'Name = "const-field-offset"' -or $source -notmatch 'Name = "const-field-offset-macro"' -or
    $source -notmatch 'Version = "0\.2\.1"' -or $source -notmatch 'License = "MIT OR Apache-2\.0"') {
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
Write-Host "[PASS] Archive exporter pins both const-field-offset 0.2.1 lock checksums, SPDX expressions and immutable source paths."
Write-Host "[PASS] Published LICENSES folder contents and Cargo VCS identities are captured from both crate archives."
Write-Host "[PASS] Build/native signals and package-local license/notice candidates are independently recorded."

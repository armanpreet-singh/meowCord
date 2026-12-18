[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-Cesu8ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for cesu8 fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function New-Cesu8Archive([string]$Root,[string]$Output,[string]$License,[bool]$IncludeNotice=$true) {
    $package = Join-Path $Root "cesu8-1.1.0"
    $manifest = @(
        "[package]",
        'name = "cesu8"',
        'version = "1.1.0"',
        'repository = "https://github.com/emk/cesu8-rs"',
        ('license = "'+$License+'"')
    ) -join [Environment]::NewLine
    Write-Utf8 (Join-Path $package "Cargo.toml") ($manifest+[Environment]::NewLine)
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") ($manifest+[Environment]::NewLine)
    Write-Utf8 (Join-Path $package "src\lib.rs") "pub fn fixture() {}"
    Write-Utf8 (Join-Path $package "README.md") "# cesu8 fixture"
    if ($IncludeNotice) { Write-Utf8 (Join-Path $package "COPYRIGHT-RUST.txt") "Apache 2.0 or MIT at your option fixture notice." }
    $vcs = @{ git = @{ sha1 = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" } }
    Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs|ConvertTo-Json -Depth 4)+[Environment]::NewLine)
    $archive = Join-Path $Output "cesu8-1.1.0.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "cesu8-1.1.0"
    if ($LASTEXITCODE -ne 0) { throw "Fixture archive creation failed." }
    return $archive
}
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "cesu8"
version = "1.1.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-cesu8-archive-test-"+[guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-Cesu8Archive (Join-Path $temp "positive-src") $cache "Apache-2.0/MIT"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-Lock $hash)
    $out = Join-Path $temp "positive-out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture @{cesu8=$hash}
    if ($LASTEXITCODE -ne 0) { throw "Positive cesu8 archive fixture failed." }
    $rows = @(Import-Csv -LiteralPath (Join-Path $out "cesu8-crate-archive.csv"))
    if ($rows.Count -ne 1 -or $rows[0].LicenseExpressionOriginal -cne "Apache-2.0/MIT" -or
        $rows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $rows[0].LicenseNoticeCandidateCount -ne "1" -or
        $rows[0].LicenseNoticeCandidatePaths -cne "COPYRIGHT-RUST.txt") {
        throw "Positive fixture did not preserve the exact license value and notice candidate."
    }
    if (-not (Test-Path -LiteralPath (Join-Path $out "license-files\COPYRIGHT-RUST.txt") -PathType Leaf)) {
        throw "Positive fixture did not preserve COPYRIGHT-RUST.txt."
    }

    $badLock = Join-Path $temp "bad.lock"
    Write-Utf8 $badLock (New-Lock ("0"*64))
    Expect-Failure {
        & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-lock-out") -ExpectedChecksumForFixture @{cesu8=$hash}
    } "a Cargo.lock checksum mismatch"

    $wrongCache = Join-Path $temp "wrong-cache"
    New-Item -ItemType Directory -Path $wrongCache -Force | Out-Null
    $wrongArchive = New-Cesu8Archive (Join-Path $temp "wrong-license-src") $wrongCache "Apache-2.0 OR MIT"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLock = Join-Path $temp "wrong-license.lock"
    Write-Utf8 $wrongLock (New-Lock $wrongHash)
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture @{cesu8=$wrongHash}
    } "a changed published license string"

    $missingCache = Join-Path $temp "missing-notice-cache"
    New-Item -ItemType Directory -Path $missingCache -Force | Out-Null
    $missingArchive = New-Cesu8Archive (Join-Path $temp "missing-notice-src") $missingCache "Apache-2.0/MIT" $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-notice.lock"
    Write-Utf8 $missingLock (New-Lock $missingHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-notice-out") -ExpectedChecksumForFixture @{cesu8=$missingHash}
    } "a missing COPYRIGHT-RUST.txt candidate"

    Write-Host "[PASS] cesu8 positive fixture preserves raw Apache-2.0/MIT metadata and COPYRIGHT-RUST.txt."
    Write-Host "[PASS] cesu8 negative fixtures reject checksum, license metadata and notice-candidate drift."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

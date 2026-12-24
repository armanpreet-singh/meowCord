[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-Bitflags132ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for bitflags fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    $parent = Split-Path -Parent $Path
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,[System.Text.UTF8Encoding]::new($false))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-BitflagsArchive([string]$Root,[string]$Cache,[string]$License,[bool]$IncludeApache=$true,[bool]$IncludeMit=$true,[string]$VcsCommit="ed185cfb1c447c1b4bd6ac021c9ec3bb02c9e2f2") {
    $package = Join-Path $Root "bitflags-1.3.2"
    $manifest = @"
[package]
name = "bitflags"
version = "1.3.2"
license = "$License"
repository = "https://github.com/bitflags/bitflags"
"@
    Write-Utf8 (Join-Path $package "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") $manifest
    $vcs = @{ git = @{ sha1 = $VcsCommit }; path_in_vcs = "" }
    Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    if ($IncludeApache) { Write-Utf8 (Join-Path $package "LICENSE-APACHE") "Apache license fixture" }
    if ($IncludeMit) { Write-Utf8 (Join-Path $package "LICENSE-MIT") "MIT license fixture" }
    Write-Utf8 (Join-Path $package "README.md") "bitflags fixture readme"
    Write-Utf8 (Join-Path $package "src/lib.rs") "pub fn fixture() {}"
    New-Item -ItemType Directory -Path $Cache -Force | Out-Null
    $archive = Join-Path $Cache "bitflags-1.3.2.crate"
    & $tar.Source -czf $archive -C $Root "bitflags-1.3.2"
    if ($LASTEXITCODE -ne 0) { throw "bitflags fixture archive creation failed." }
    return $archive
}
function New-LockText([string]$Checksum) {
    return @"
[[package]]
name = "bitflags"
version = "1.3.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Name) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Name." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-bitflags132-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    $archive = New-BitflagsArchive (Join-Path $temp "src") $cache "MIT/Apache-2.0"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-LockText $hash)
    $output = Join-Path $temp "out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output -ExpectedChecksumForFixture $hash
    if ($LASTEXITCODE -ne 0) { throw "Positive bitflags 1.3.2 archive fixture failed." }
    $archiveRecord = @(Import-Csv (Join-Path $output "bitflags-crate-archive.csv"))
    $lockRecord = @(Import-Csv (Join-Path $output "bitflags-lock-verification.csv"))
    $files = @(Import-Csv (Join-Path $output "bitflags-package-files.csv"))
    if ($archiveRecord.Count -ne 1 -or $archiveRecord[0].Package -cne "bitflags" -or
        $archiveRecord[0].Version -cne "1.3.2" -or
        $archiveRecord[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
        $archiveRecord[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $archiveRecord[0].VcsCommit -cne "ed185cfb1c447c1b4bd6ac021c9ec3bb02c9e2f2" -or
        $archiveRecord[0].LicenseNoticeCandidateCount -cne "2" -or
        $archiveRecord[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
        $lockRecord.Count -ne 1 -or $lockRecord[0].Project -cne "slint-tokio" -or
        $files.Count -lt 5) {
        throw "Positive bitflags fixture failed package identity, checksum, raw license, VCS or candidate assertions."
    }

    $badLock = Join-Path $temp "bad-Cargo.lock"
    Write-Utf8 $badLock (New-LockText ("0" * 64))
    Expect-Failure {
        & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-lock") -ExpectedChecksumForFixture $hash
    } "Cargo.lock checksum mismatch"

    $wrongCache = Join-Path $temp "wrong-license-cache"
    $wrongArchive = New-BitflagsArchive (Join-Path $temp "wrong-license-src") $wrongCache "MIT OR Apache-2.0"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLock = Join-Path $temp "wrong-license-Cargo.lock"
    Write-Utf8 $wrongLock (New-LockText $wrongHash)
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture $wrongHash
    } "rewritten SPDX license expression"

    $missingCache = Join-Path $temp "missing-license-cache"
    $missingArchive = New-BitflagsArchive (Join-Path $temp "missing-license-src") $missingCache "MIT/Apache-2.0" $true $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-license-Cargo.lock"
    Write-Utf8 $missingLock (New-LockText $missingHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-license-out") -ExpectedChecksumForFixture $missingHash
    } "missing LICENSE-MIT text"

    $badVcsCache = Join-Path $temp "bad-vcs-cache"
    $badVcsArchive = New-BitflagsArchive (Join-Path $temp "bad-vcs-src") $badVcsCache "MIT/Apache-2.0" $true $true ("0" * 40)
    $badVcsHash = Get-Sha256 $badVcsArchive
    $badVcsLock = Join-Path $temp "bad-vcs-Cargo.lock"
    Write-Utf8 $badVcsLock (New-LockText $badVcsHash)
    Expect-Failure {
        & $exporter -CargoLockPath $badVcsLock -RegistryCacheRoot $badVcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badVcsHash
    } "Cargo VCS commit drift"

    Write-Host "[PASS] bitflags 1.3.2 fixture captures both LICENSE-APACHE and LICENSE-MIT with the expected source commit."
    Write-Host "[PASS] Cargo.lock checksum is verified against the exact published archive."
    Write-Host "[PASS] Negative fixtures reject lock drift, SPDX rewriting, missing license text and VCS commit drift."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

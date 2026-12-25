[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-RustcHash110ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for rustc-hash fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-RustcHashArchive(
    [string]$Root,
    [string]$Output,
    [string]$License,
    [string]$VcsCommit = "fbcc67902418573430946cceb308cbe001806c88",
    [string]$Repository = "https://github.com/rust-lang-nursery/rustc-hash",
    [bool]$IncludeApache = $true,
    [bool]$IncludeMit = $true,
    [bool]$IncludeVcs = $true
) {
    $package = Join-Path $Root "rustc-hash-1.1.0"
    $manifest = @(
        "[package]",
        'name = "rustc-hash"',
        'version = "1.1.0"',
        ('repository = "'+$Repository+'"'),
        ('license = "'+$License+'"')
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $package "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") $manifest
    if ($IncludeApache) { Write-Utf8 (Join-Path $package "LICENSE-APACHE") "Apache fixture candidate." }
    if ($IncludeMit) { Write-Utf8 (Join-Path $package "LICENSE-MIT") "MIT fixture candidate." }
    Write-Utf8 (Join-Path $package "README.md") "# rustc-hash fixture"
    Write-Utf8 (Join-Path $package "src\lib.rs") "pub fn fixture() {}"
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = $VcsCommit } }
        Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $archive = Join-Path $Output "rustc-hash-1.1.0.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "rustc-hash-1.1.0"
    if ($LASTEXITCODE -ne 0) { throw "Fixture archive creation failed." }
    return $archive
}
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "rustc-hash"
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

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-rustc-hash-110-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-RustcHashArchive (Join-Path $temp "positive-src") $cache "Apache-2.0/MIT"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-Lock $hash)
    $out = Join-Path $temp "positive-out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture $hash
    if ($LASTEXITCODE -ne 0) { throw "Positive rustc-hash archive fixture failed." }
    $rows = @(Import-Csv -LiteralPath (Join-Path $out "rustc-hash-crate-archive.csv"))
    if ($rows.Count -ne 1 -or $rows[0].LicenseExpressionOriginal -cne "Apache-2.0/MIT" -or
        $rows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $rows[0].LicenseNoticeCandidateCount -ne "2" -or
        $rows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
        $rows[0].CargoVcsMetadataPresent -cne "True" -or
        $rows[0].VcsCommit -cne "fbcc67902418573430946cceb308cbe001806c88") {
        throw "Positive rustc-hash fixture failed raw license, candidate or VCS metadata assertions."
    }
    foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT")) {
        if (-not (Test-Path -LiteralPath (Join-Path (Join-Path $out "license-files") $candidate) -PathType Leaf)) {
            throw "Positive fixture did not preserve candidate $candidate."
        }
    }

    $badLock = Join-Path $temp "bad-lock.lock"
    Write-Utf8 $badLock (New-Lock ("0"*64))
    Expect-Failure {
        & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-lock-out") -ExpectedChecksumForFixture $hash
    } "a Cargo.lock checksum mismatch"

    $wrongLicenseCache = Join-Path $temp "wrong-license-cache"
    New-Item -ItemType Directory -Path $wrongLicenseCache -Force | Out-Null
    $wrongLicenseArchive = New-RustcHashArchive (Join-Path $temp "wrong-license-src") $wrongLicenseCache "MIT OR Apache-2.0"
    $wrongLicenseHash = Get-Sha256 $wrongLicenseArchive
    $wrongLicenseLock = Join-Path $temp "wrong-license.lock"
    Write-Utf8 $wrongLicenseLock (New-Lock $wrongLicenseHash)
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLicenseLock -RegistryCacheRoot $wrongLicenseCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture $wrongLicenseHash
    } "a changed package license string"

    $missingCache = Join-Path $temp "missing-candidate-cache"
    New-Item -ItemType Directory -Path $missingCache -Force | Out-Null
    $missingArchive = New-RustcHashArchive (Join-Path $temp "missing-candidate-src") $missingCache "Apache-2.0/MIT" -IncludeApache $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-candidate.lock"
    Write-Utf8 $missingLock (New-Lock $missingHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-candidate-out") -ExpectedChecksumForFixture $missingHash
    } "a missing LICENSE-APACHE candidate"

    $badVcsCache = Join-Path $temp "bad-vcs-cache"
    New-Item -ItemType Directory -Path $badVcsCache -Force | Out-Null
    $badVcsArchive = New-RustcHashArchive (Join-Path $temp "bad-vcs-src") $badVcsCache "Apache-2.0/MIT" "not-a-git-commit"
    $badVcsHash = Get-Sha256 $badVcsArchive
    $badVcsLock = Join-Path $temp "bad-vcs.lock"
    Write-Utf8 $badVcsLock (New-Lock $badVcsHash)
    Expect-Failure {
        & $exporter -CargoLockPath $badVcsLock -RegistryCacheRoot $badVcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badVcsHash
    } "an invalid embedded Cargo VCS commit"

    Write-Host "[PASS] rustc-hash positive fixture preserves raw Apache-2.0/MIT metadata and both license candidates."
    Write-Host "[PASS] rustc-hash fixture requires the exact embedded immutable Cargo VCS commit."
    Write-Host "[PASS] Negative fixtures reject checksum drift, license drift, missing license candidates and invalid VCS identity."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

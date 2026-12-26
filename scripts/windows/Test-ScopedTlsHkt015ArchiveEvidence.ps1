[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-ScopedTlsHkt015ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for scoped-tls-hkt fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-ScopedTlsArchive(
    [string]$Root,
    [string]$Output,
    [string]$License,
    [string]$VcsCommit = "0123456789abcdef0123456789abcdef01234567",
    [string]$Repository = "https://github.com/Diggsey/scoped-tls-hkt-hkt",
    [bool]$IncludeApache = $true,
    [bool]$IncludeMit = $true,
    [bool]$IncludeVcs = $true
) {
    $package = Join-Path $Root "scoped-tls-hkt-0.1.5"
    $manifest = @(
        "[package]",
        'name = "scoped-tls-hkt"',
        'version = "0.1.5"',
        ('repository = "'+$Repository+'"'),
        ('license = "'+$License+'"')
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $package "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") $manifest
    if ($IncludeApache) { Write-Utf8 (Join-Path $package "LICENSE-APACHE") "Apache fixture candidate." }
    if ($IncludeMit) { Write-Utf8 (Join-Path $package "LICENSE-MIT") "MIT fixture candidate." }
    Write-Utf8 (Join-Path $package "README.md") "scoped-tls-hkt fixture"
    Write-Utf8 (Join-Path $package "src\lib.rs") "pub fn fixture() {}"
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = $VcsCommit }; path_in_vcs = "" }
        Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $archive = Join-Path $Output "scoped-tls-hkt-0.1.5.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "scoped-tls-hkt-0.1.5"
    if ($LASTEXITCODE -ne 0) { throw "Fixture archive creation failed." }
    return $archive
}
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "scoped-tls-hkt"
version = "0.1.5"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-scoped-tls-hkt-101-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-ScopedTlsArchive (Join-Path $temp "positive-src") $cache "MIT/Apache-2.0"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-Lock $hash)
    $out = Join-Path $temp "positive-out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture $hash
    if ($LASTEXITCODE -ne 0) { throw "Positive scoped-tls-hkt archive fixture failed." }
    $rows = @(Import-Csv -LiteralPath (Join-Path $out "scoped-tls-hkt-crate-archive.csv"))
    if ($rows.Count -ne 1 -or $rows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
        $rows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $rows[0].LicenseNoticeCandidateCount -ne "2" -or
        $rows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
        $rows[0].CargoVcsMetadataPresent -cne "True" -or
        $rows[0].VcsCommit -cne "0123456789abcdef0123456789abcdef01234567") {
        throw "Positive scoped-tls-hkt fixture failed raw license, candidate or VCS metadata assertions."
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
    $wrongLicenseArchive = New-ScopedTlsArchive (Join-Path $temp "wrong-license-src") $wrongLicenseCache "Apache-2.0 OR MIT"
    $wrongLicenseHash = Get-Sha256 $wrongLicenseArchive
    $wrongLicenseLock = Join-Path $temp "wrong-license.lock"
    Write-Utf8 $wrongLicenseLock (New-Lock $wrongLicenseHash)
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLicenseLock -RegistryCacheRoot $wrongLicenseCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture $wrongLicenseHash
    } "a changed package license string"

    $missingCache = Join-Path $temp "missing-candidate-cache"
    New-Item -ItemType Directory -Path $missingCache -Force | Out-Null
    $missingArchive = New-ScopedTlsArchive (Join-Path $temp "missing-candidate-src") $missingCache "MIT/Apache-2.0" -IncludeApache $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-candidate.lock"
    Write-Utf8 $missingLock (New-Lock $missingHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-candidate-out") -ExpectedChecksumForFixture $missingHash
    } "a missing LICENSE-APACHE candidate"

    $badVcsCache = Join-Path $temp "bad-vcs-cache"
    New-Item -ItemType Directory -Path $badVcsCache -Force | Out-Null
    $badVcsArchive = New-ScopedTlsArchive (Join-Path $temp "bad-vcs-src") $badVcsCache "MIT/Apache-2.0" "not-a-git-commit"
    $badVcsHash = Get-Sha256 $badVcsArchive
    $badVcsLock = Join-Path $temp "bad-vcs.lock"
    Write-Utf8 $badVcsLock (New-Lock $badVcsHash)
    Expect-Failure {
        & $exporter -CargoLockPath $badVcsLock -RegistryCacheRoot $badVcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badVcsHash
    } "an invalid embedded Cargo VCS commit"

    Write-Host "[PASS] scoped-tls-hkt positive fixture preserves raw MIT/Apache-2.0 metadata and both license candidates."
    Write-Host "[PASS] scoped-tls-hkt fixture requires the exact embedded immutable Cargo VCS commit."
    Write-Host "[PASS] Negative fixtures reject checksum drift, license drift, missing license candidates and invalid VCS identity."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-Cgl032ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for cgl fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-CglArchive(
    [string]$Root,
    [string]$Output,
    [string]$License,
    [string]$VcsCommit = "0123456789abcdef0123456789abcdef01234567",
    [bool]$IncludeCopying = $true,
    [bool]$IncludeVcs = $true
) {
    $package = Join-Path $Root "cgl-0.3.2"
    $manifest = @(
        "[package]",
        'name = "cgl"',
        'version = "0.3.2"',
        'repository = "https://github.com/servo/cgl-rs"',
        ('license = "'+$License+'"'),
        "",
        "[dependencies]",
        'libc = "0.2"'
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    $normalizedManifest = @(
        "[package]",
        'name = "cgl"',
        'version = "0.3.2"',
        'repository = "https://github.com/servo/cgl-rs"',
        ('license = "'+$License+'"'),
        "",
        "[dependencies.libc]",
        'version = "0.2"'
    ) -join [Environment]::NewLine
    $normalizedManifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $package "Cargo.toml") $normalizedManifest
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") $manifest
    if ($IncludeCopying) {
        Write-Utf8 (Join-Path $package "COPYING") "CGL package notice fixture."
    }
    Write-Utf8 (Join-Path $package "LICENSE-APACHE") "Apache license fixture candidate."
    Write-Utf8 (Join-Path $package "LICENSE-MIT") "MIT license fixture candidate."
    Write-Utf8 (Join-Path $package "src\lib.rs") "pub fn fixture() {}"
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = $VcsCommit } }
        Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $archive = Join-Path $Output "cgl-0.3.2.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "cgl-0.3.2"
    if ($LASTEXITCODE -ne 0) { throw "cgl fixture archive creation failed." }
    return $archive
}
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "cgl"
version = "0.3.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative cgl fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-cgl-032-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-CglArchive (Join-Path $temp "positive-src") $cache "MIT / Apache-2.0"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-Lock $hash)
    $out = Join-Path $temp "positive-out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture $hash
    if ($LASTEXITCODE -ne 0) { throw "Positive cgl archive fixture failed." }
    $rows = @(Import-Csv -LiteralPath (Join-Path $out "cgl-crate-archive.csv"))
    if ($rows.Count -ne 1 -or
        $rows[0].Package -cne "cgl" -or
        $rows[0].Version -cne "0.3.2" -or
        $rows[0].LicenseExpressionOriginal -cne "MIT / Apache-2.0" -or
        $rows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $rows[0].LicenseNoticeCandidateCount -ne "3" -or
        $rows[0].LicenseNoticeCandidatePaths -cne "COPYING;LICENSE-APACHE;LICENSE-MIT" -or
        $rows[0].CargoVcsMetadataPresent -cne "True" -or
        $rows[0].VcsCommit -cne "0123456789abcdef0123456789abcdef01234567" -or
        $rows[0].NormalDependencies -cne "libc" -or
        $rows[0].NormalLibcInNormalizedManifest -cne "True" -or
        $rows[0].OriginalManifestPresent -cne "True" -or
        $rows[0].NormalLibcInOriginalManifest -cne "True" -or
        $rows[0].BuildScriptPresent -cne "False") {
        throw "Positive cgl fixture failed package, checksum, raw license, candidate, VCS or dependency assertions."
    }
    foreach ($candidate in @("COPYING","LICENSE-APACHE","LICENSE-MIT")) {
        if (-not (Test-Path -LiteralPath (Join-Path (Join-Path $out "license-files") $candidate) -PathType Leaf)) {
            throw "Positive fixture did not preserve candidate $candidate."
        }
    }

    $badLock = Join-Path $temp "bad-lock.lock"
    Write-Utf8 $badLock (New-Lock ("0"*64))
    Expect-Failure {
        & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-lock-out") -ExpectedChecksumForFixture $hash
    } "a Cargo.lock checksum mismatch"

    $wrongCache = Join-Path $temp "wrong-license-cache"
    New-Item -ItemType Directory -Path $wrongCache -Force | Out-Null
    $wrongArchive = New-CglArchive (Join-Path $temp "wrong-license-src") $wrongCache "MIT OR Apache-2.0"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLock = Join-Path $temp "wrong-license.lock"
    Write-Utf8 $wrongLock (New-Lock $wrongHash)
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture $wrongHash
    } "a changed raw Cargo license string"

    $missingCache = Join-Path $temp "missing-copying-cache"
    New-Item -ItemType Directory -Path $missingCache -Force | Out-Null
    $missingArchive = New-CglArchive (Join-Path $temp "missing-copying-src") $missingCache "MIT / Apache-2.0" -IncludeCopying $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-copying.lock"
    Write-Utf8 $missingLock (New-Lock $missingHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-copying-out") -ExpectedChecksumForFixture $missingHash
    } "a missing COPYING evidence candidate"

    $badVcsCache = Join-Path $temp "bad-vcs-cache"
    New-Item -ItemType Directory -Path $badVcsCache -Force | Out-Null
    $badVcsArchive = New-CglArchive (Join-Path $temp "bad-vcs-src") $badVcsCache "MIT / Apache-2.0" "not-a-valid-commit"
    $badVcsHash = Get-Sha256 $badVcsArchive
    $badVcsLock = Join-Path $temp "bad-vcs.lock"
    Write-Utf8 $badVcsLock (New-Lock $badVcsHash)
    Expect-Failure {
        & $exporter -CargoLockPath $badVcsLock -RegistryCacheRoot $badVcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badVcsHash
    } "invalid embedded Cargo VCS metadata"

    Write-Host "[PASS] cgl positive fixture preserves raw MIT / Apache-2.0 metadata and all three candidates."
    Write-Host "[PASS] cgl fixture preserves Cargo VCS provenance and the normal libc dependency."
    Write-Host "[PASS] Negative fixtures reject checksum, license, missing candidate and invalid VCS metadata."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

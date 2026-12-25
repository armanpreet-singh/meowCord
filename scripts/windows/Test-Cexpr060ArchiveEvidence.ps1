[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-Cexpr060ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for cexpr fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-CexprArchive(
    [string]$Root,
    [string]$Output,
    [string]$License,
    [string]$VcsCommit = "c7ccdfbc37b508cfda1171ab4f89afaeb72e82f3",
    [bool]$IncludeLicenseMit = $true,
    [bool]$IncludeVcs = $true
) {
    $package = Join-Path $Root "cexpr-0.6.0"
    $manifest = @(
        "[package]",
        'name = "cexpr"',
        'version = "0.6.0"',
        'repository = "https://github.com/jethrogb/rust-cexpr"',
        ('license = "'+$License+'"'),
        "",
        "[dependencies]",
        'nom = { version = "7", default-features = false, features = ["std"] }',
        "",
        "[dev-dependencies]",
        'clang-sys = ">= 0.13.0, < 0.29.0"'
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    $normalizedManifest = @(
        "[package]",
        'name = "cexpr"',
        'version = "0.6.0"',
        'repository = "https://github.com/jethrogb/rust-cexpr"',
        ('license = "'+$License+'"'),
        "",
        "[dependencies.nom]",
        'version = "7"',
        "default-features = false",
        'features = ["std"]',
        "",
        "[dev-dependencies.clang-sys]",
        'version = ">= 0.13.0, < 0.29.0"'
    ) -join [Environment]::NewLine
    $normalizedManifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $package "Cargo.toml") $normalizedManifest
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") $manifest
    Write-Utf8 (Join-Path $package "LICENSE-APACHE") "Apache license fixture candidate."
    if ($IncludeLicenseMit) {
        Write-Utf8 (Join-Path $package "LICENSE-MIT") "MIT license fixture candidate."
    }
    Write-Utf8 (Join-Path $package "src\lib.rs") "pub fn fixture() {}"
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = $VcsCommit } }
        Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $archive = Join-Path $Output "cexpr-0.6.0.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "cexpr-0.6.0"
    if ($LASTEXITCODE -ne 0) { throw "Fixture archive creation failed." }
    return $archive
}
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "cexpr"
version = "0.6.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-cexpr-060-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-CexprArchive (Join-Path $temp "positive-src") $cache "Apache-2.0/MIT"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-Lock $hash)
    $out = Join-Path $temp "positive-out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture $hash
    if ($LASTEXITCODE -ne 0) { throw "Positive cexpr archive fixture failed." }
    $rows = @(Import-Csv -LiteralPath (Join-Path $out "cexpr-crate-archive.csv"))
    $paths = @($rows[0].LicenseNoticeCandidatePaths -split ";")
    if ($rows.Count -ne 1 -or $rows[0].LicenseExpressionOriginal -cne "Apache-2.0/MIT" -or
        $rows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $rows[0].LicenseNoticeCandidateCount -ne "2" -or
        ($paths -join ";") -cne "LICENSE-APACHE;LICENSE-MIT" -or
        $rows[0].CargoVcsMetadataPresent -cne "True" -or
        $rows[0].SourceCommit -cne "c7ccdfbc37b508cfda1171ab4f89afaeb72e82f3" -or
        $rows[0].NormalDependencies -cne "nom" -or
        $rows[0].DevDependencies -cne "clang-sys" -or
        $rows[0].NormalNomInNormalizedManifest -cne "True" -or
        $rows[0].DevClangSysInNormalizedManifest -cne "True" -or
        $rows[0].OriginalManifestPresent -cne "True" -or
        $rows[0].NormalNomInOriginalManifest -cne "True" -or
        $rows[0].DevClangSysInOriginalManifest -cne "True" -or
        $rows[0].BuildScriptPresent -cne "False") {
        throw "Positive fixture failed raw license, candidates, VCS identity or normal/dev dependency assertions."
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

    $wrongCache = Join-Path $temp "wrong-license-cache"
    New-Item -ItemType Directory -Path $wrongCache -Force | Out-Null
    $wrongArchive = New-CexprArchive (Join-Path $temp "wrong-license-src") $wrongCache "Apache-2.0 OR MIT"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLock = Join-Path $temp "wrong-license.lock"
    Write-Utf8 $wrongLock (New-Lock $wrongHash)
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture $wrongHash
    } "a changed package license string"

    $missingCache = Join-Path $temp "missing-license-cache"
    New-Item -ItemType Directory -Path $missingCache -Force | Out-Null
    $missingArchive = New-CexprArchive (Join-Path $temp "missing-license-src") $missingCache "Apache-2.0/MIT" -IncludeLicenseMit $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-license.lock"
    Write-Utf8 $missingLock (New-Lock $missingHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-license-out") -ExpectedChecksumForFixture $missingHash
    } "a missing LICENSE-MIT candidate"

    $badVcsCache = Join-Path $temp "bad-vcs-cache"
    New-Item -ItemType Directory -Path $badVcsCache -Force | Out-Null
    $badVcsArchive = New-CexprArchive (Join-Path $temp "bad-vcs-src") $badVcsCache "Apache-2.0/MIT" "0123456789abcdef0123456789abcdef01234567"
    $badVcsHash = Get-Sha256 $badVcsArchive
    $badVcsLock = Join-Path $temp "bad-vcs.lock"
    Write-Utf8 $badVcsLock (New-Lock $badVcsHash)
    Expect-Failure {
        & $exporter -CargoLockPath $badVcsLock -RegistryCacheRoot $badVcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badVcsHash
    } "a VCS commit that differs from the candidate published source commit"

    Write-Host "[PASS] cexpr positive fixture preserves raw Apache-2.0/MIT metadata and both license candidates."
    Write-Host "[PASS] cexpr fixture preserves Cargo VCS source identity and distinguishes normal nom from dev-only clang-sys."
    Write-Host "[PASS] Negative fixtures reject checksum, raw license, missing LICENSE-MIT and VCS commit drift."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

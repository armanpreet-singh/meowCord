[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-MinimalLexical021ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for minimal-lexical fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-MinimalLexicalArchive(
    [string]$Root,
    [string]$Output,
    [string]$License,
    [string]$VcsCommit = "e997c46656ebe83e696b866bd954da1fa3f64eef",
    [bool]$IncludeLicenseMd = $true,
    [bool]$IncludeVcs = $true
) {
    $package = Join-Path $Root "minimal-lexical-0.2.1"
    $manifest = @(
        "[package]",
        'name = "minimal-lexical"',
        'version = "0.2.1"',
        'repository = "https://github.com/Alexhuszagh/minimal-lexical"',
        ('license = "'+$License+'"')
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $package "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") $manifest
    Write-Utf8 (Join-Path $package "LICENSE-APACHE") "Apache fixture candidate."
    Write-Utf8 (Join-Path $package "LICENSE-MIT") "MIT fixture candidate."
    if ($IncludeLicenseMd) {
        Write-Utf8 (Join-Path $package "LICENSE.md") @"
Minimal-lexical is dual licensed under the Apache 2.0 license as well as the MIT license.

src/bellerophon.rs is loosely based off the Golang implementation.
That code is subject to a 3-clause BSD license.
Copyright (c) 2009 The Go Authors. All rights reserved.
Source: golang/go/src/strconv/extfloat.go
"@
    }
    Write-Utf8 (Join-Path $package "README.md") "# minimal-lexical fixture"
    Write-Utf8 (Join-Path $package "src\lib.rs") "pub fn fixture() {}"
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = $VcsCommit } }
        Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $archive = Join-Path $Output "minimal-lexical-0.2.1.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "minimal-lexical-0.2.1"
    if ($LASTEXITCODE -ne 0) { throw "Fixture archive creation failed." }
    return $archive
}
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "minimal-lexical"
version = "0.2.1"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-minimal-lexical-021-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-MinimalLexicalArchive (Join-Path $temp "positive-src") $cache "MIT/Apache-2.0"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-Lock $hash)
    $out = Join-Path $temp "positive-out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture $hash
    if ($LASTEXITCODE -ne 0) { throw "Positive minimal-lexical archive fixture failed." }
    $rows = @(Import-Csv -LiteralPath (Join-Path $out "minimal-lexical-crate-archive.csv"))
    $paths = @($rows[0].LicenseNoticeCandidatePaths -split ";")
    if ($rows.Count -ne 1 -or $rows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
        $rows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $rows[0].LicenseNoticeCandidateCount -ne "3" -or
        ($paths -join ";") -cne "LICENSE-APACHE;LICENSE-MIT;LICENSE.md" -or
        $rows[0].CargoVcsMetadataPresent -cne "True" -or
        $rows[0].VcsCommit -cne "e997c46656ebe83e696b866bd954da1fa3f64eef") {
        throw "Positive fixture failed raw license, three-candidate or immutable VCS metadata assertions."
    }
    foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT","LICENSE.md")) {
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
    $wrongArchive = New-MinimalLexicalArchive (Join-Path $temp "wrong-license-src") $wrongCache "Apache-2.0 OR MIT"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLock = Join-Path $temp "wrong-license.lock"
    Write-Utf8 $wrongLock (New-Lock $wrongHash)
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture $wrongHash
    } "a changed package license string"

    $missingCache = Join-Path $temp "missing-license-md-cache"
    New-Item -ItemType Directory -Path $missingCache -Force | Out-Null
    $missingArchive = New-MinimalLexicalArchive (Join-Path $temp "missing-license-md-src") $missingCache "MIT/Apache-2.0" -IncludeLicenseMd $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-license-md.lock"
    Write-Utf8 $missingLock (New-Lock $missingHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-license-md-out") -ExpectedChecksumForFixture $missingHash
    } "a missing LICENSE.md third-party notice candidate"

    $badVcsCache = Join-Path $temp "bad-vcs-cache"
    New-Item -ItemType Directory -Path $badVcsCache -Force | Out-Null
    $badVcsArchive = New-MinimalLexicalArchive (Join-Path $temp "bad-vcs-src") $badVcsCache "MIT/Apache-2.0" "0123456789abcdef0123456789abcdef01234567"
    $badVcsHash = Get-Sha256 $badVcsArchive
    $badVcsLock = Join-Path $temp "bad-vcs.lock"
    Write-Utf8 $badVcsLock (New-Lock $badVcsHash)
    Expect-Failure {
        & $exporter -CargoLockPath $badVcsLock -RegistryCacheRoot $badVcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badVcsHash
    } "a VCS commit that differs from upstream tag v0.2.1"

    Write-Host "[PASS] minimal-lexical positive fixture preserves raw MIT/Apache-2.0 metadata and all three license/context candidates."
    Write-Host "[PASS] minimal-lexical fixture pins Cargo VCS metadata to the immutable v0.2.1 tag commit."
    Write-Host "[PASS] Negative fixtures reject checksum, raw license, missing LICENSE.md and VCS commit drift."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

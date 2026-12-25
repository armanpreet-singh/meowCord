[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-ForeignTypes050ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for foreign-types fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-DowncastArchive([string]$Root,[string]$Output,[string]$License,[string]$VcsCommit="0123456789abcdef0123456789abcdef01234567",[bool]$IncludeMit=$true) {
    $package = Join-Path $Root "foreign-types-0.5.0"
    New-Item -ItemType Directory -Path (Join-Path $package "src") -Force | Out-Null
    $manifest = @(
        "[package]",
        'name = "foreign-types"',
        'version = "0.5.0"',
        'repository = "https://github.com/sfackler/foreign-types"',
        ('license = "'+$License+'"'),
        "",
        "[features]",
        'default = ["std"]',
        'std = []',
        "",
        "[dependencies]",
        'foreign-types-macros = { version = "0.2", path = "../foreign-types-macros" }',
        'foreign-types-shared = { version = "0.3", path = "../foreign-types-shared" }'
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    $normalized = @(
        "[package]",
        'name = "foreign-types"',
        'version = "0.5.0"',
        'repository = "https://github.com/sfackler/foreign-types"',
        ('license = "'+$License+'"'),
        "",
        "[features]",
        'default = ["std"]',
        'std = []',
        "",
        "[dependencies]",
        'foreign-types-macros = { version = "0.2" }',
        'foreign-types-shared = { version = "0.3" }'
    ) -join [Environment]::NewLine
    $normalized += [Environment]::NewLine
    Write-Utf8 (Join-Path $package "Cargo.toml") $normalized
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") $manifest
    Write-Utf8 (Join-Path $package "LICENSE-APACHE") "Apache license fixture candidate."
    if ($IncludeMit) { Write-Utf8 (Join-Path $package "LICENSE-MIT") "MIT license fixture candidate." }
    Write-Utf8 (Join-Path $package "README.md") "# foreign-types fixture"
    Write-Utf8 (Join-Path $package "src\lib.rs") "pub fn fixture() {}"
    $vcs = @{ git = @{ sha1 = $VcsCommit }; path_in_vcs = "foreign-types" }
    Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    $archive = Join-Path $Output "foreign-types-0.5.0.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "foreign-types-0.5.0"
    if ($LASTEXITCODE -ne 0) { throw "foreign-types fixture archive creation failed." }
    return $archive
}
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "foreign-types"
version = "0.5.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative foreign-types fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-foreign-types-121-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-DowncastArchive (Join-Path $temp "positive-src") $cache "MIT/Apache-2.0"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-Lock $hash)
    $out = Join-Path $temp "positive-out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture $hash
    if ($LASTEXITCODE -ne 0) { throw "Positive foreign-types archive fixture failed." }
    $rows = @(Import-Csv -LiteralPath (Join-Path $out "foreign-types-crate-archive.csv"))
    if ($rows.Count -ne 1 -or
        $rows[0].Package -cne "foreign-types" -or
        $rows[0].Version -cne "0.5.0" -or
        $rows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
        $rows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $rows[0].LicenseNoticeCandidateCount -ne "2" -or
        $rows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
        $rows[0].CargoVcsMetadataPresent -cne "True" -or
        $rows[0].VcsCommit -cne "0123456789abcdef0123456789abcdef01234567" -or
        $rows[0].BuildScriptPresent -cne "False" -or
        $rows[0].NormalDependencies -cne "foreign-types-macros;foreign-types-shared") {
        throw "Positive foreign-types fixture failed package, checksum, raw license, candidate or VCS assertions."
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
    $wrongArchive = New-DowncastArchive (Join-Path $temp "wrong-license-src") $wrongCache "MIT OR Apache-2.0"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLock = Join-Path $temp "wrong-license.lock"
    Write-Utf8 $wrongLock (New-Lock $wrongHash)
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture $wrongHash
    } "a changed raw Cargo license string"

    $missingCache = Join-Path $temp "missing-license-cache"
    New-Item -ItemType Directory -Path $missingCache -Force | Out-Null
    $missingArchive = New-DowncastArchive (Join-Path $temp "missing-license-src") $missingCache "MIT/Apache-2.0" -IncludeMit $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-license.lock"
    Write-Utf8 $missingLock (New-Lock $missingHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-license-out") -ExpectedChecksumForFixture $missingHash
    } "a missing LICENSE-MIT evidence candidate"

    $badVcsCache = Join-Path $temp "bad-vcs-cache"
    New-Item -ItemType Directory -Path $badVcsCache -Force | Out-Null
    $badVcsArchive = New-DowncastArchive (Join-Path $temp "bad-vcs-src") $badVcsCache "MIT/Apache-2.0" "not-a-valid-commit"
    $badVcsHash = Get-Sha256 $badVcsArchive
    $badVcsLock = Join-Path $temp "bad-vcs.lock"
    Write-Utf8 $badVcsLock (New-Lock $badVcsHash)
    Expect-Failure {
        & $exporter -CargoLockPath $badVcsLock -RegistryCacheRoot $badVcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badVcsHash
    } "invalid embedded Cargo VCS metadata"

    Write-Host "[PASS] foreign-types positive fixture preserves raw MIT/Apache-2.0 metadata and both license candidates."
    Write-Host "[PASS] foreign-types fixture preserves Cargo VCS provenance and confirms no build script."
    Write-Host "[PASS] Negative fixtures reject checksum, raw license, missing candidate and invalid VCS metadata."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

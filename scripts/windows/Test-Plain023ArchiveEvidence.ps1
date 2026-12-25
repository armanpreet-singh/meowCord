[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-Plain023ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for plain fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-PlainArchive(
    [string]$Root,
    [string]$Output,
    [string]$License,
    [string]$VcsCommit = "0123456789abcdef0123456789abcdef01234567",
    [bool]$IncludeApache = $true,
    [bool]$IncludeMit = $true,
    [bool]$IncludeVcs = $false
) {
    $package = Join-Path $Root "plain-0.2.3"
    $manifest = @(
        "[package]",
        'name = "plain"',
        'version = "0.2.3"',
        'repository = "https://github.com/randomites/plain"',
        ('license = "'+$License+'"')
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $package "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") $manifest
    if ($IncludeApache) { Write-Utf8 (Join-Path $package "LICENSE-APACHE") "Apache fixture candidate." }
    if ($IncludeMit) { Write-Utf8 (Join-Path $package "LICENSE-MIT") "MIT fixture candidate." }
    Write-Utf8 (Join-Path $package "README.md") "# plain fixture"
    Write-Utf8 (Join-Path $package "src\lib.rs") "pub fn fixture() {}"
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = $VcsCommit }; path_in_vcs = "" }
        Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $archive = Join-Path $Output "plain-0.2.3.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "plain-0.2.3"
    if ($LASTEXITCODE -ne 0) { throw "Fixture archive creation failed." }
    return $archive
}
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "plain"
version = "0.2.3"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-plain-023-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-PlainArchive (Join-Path $temp "positive-src") $cache "MIT/Apache-2.0"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-Lock $hash)
    $out = Join-Path $temp "positive-out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $out -ExpectedChecksumForFixture $hash
    if ($LASTEXITCODE -ne 0) { throw "Positive plain archive fixture failed." }
    $rows = @(Import-Csv -LiteralPath (Join-Path $out "plain-crate-archive.csv"))
    if ($rows.Count -ne 1 -or $rows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
        $rows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $rows[0].LicenseNoticeCandidateCount -ne "2" -or
        $rows[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
        $rows[0].CargoVcsMetadataPresent -cne "False" -or
        -not [string]::IsNullOrWhiteSpace($rows[0].VcsCommit) -or
        $rows[0].ReleaseTag -cne "v0.2.3" -or
        $rows[0].ReleaseTagCommit -cne "af19e083bf302343f3801afff35da660593ba504") {
        throw "Positive fixture failed raw license, two-candidate or VCS metadata assertions."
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
    $wrongArchive = New-PlainArchive (Join-Path $temp "wrong-license-src") $wrongCache "Apache-2.0 OR MIT"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLock = Join-Path $temp "wrong-license.lock"
    Write-Utf8 $wrongLock (New-Lock $wrongHash)
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture $wrongHash
    } "a changed package license string"

    $missingCache = Join-Path $temp "missing-license-cache"
    New-Item -ItemType Directory -Path $missingCache -Force | Out-Null
    $missingArchive = New-PlainArchive (Join-Path $temp "missing-license-src") $missingCache "MIT/Apache-2.0" -IncludeApache $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-license.lock"
    Write-Utf8 $missingLock (New-Lock $missingHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-license-out") -ExpectedChecksumForFixture $missingHash
    } "a missing LICENSE-APACHE candidate"

    $missingVcsCache = Join-Path $temp "missing-vcs-cache"
    New-Item -ItemType Directory -Path $missingVcsCache -Force | Out-Null
    $missingVcsArchive = New-PlainArchive (Join-Path $temp "missing-vcs-src") $missingVcsCache "MIT/Apache-2.0" -IncludeVcs $false
    $missingVcsHash = Get-Sha256 $missingVcsArchive
    $missingVcsLock = Join-Path $temp "missing-vcs.lock"
    Write-Utf8 $missingVcsLock (New-Lock $missingVcsHash)
    Expect-Failure {
        & $exporter -CargoLockPath $missingVcsLock -RegistryCacheRoot $missingVcsCache -OutputDirectory (Join-Path $temp "missing-vcs-out") -ExpectedChecksumForFixture $missingVcsHash
    } "missing immutable Cargo VCS metadata"

    $badVcsCache = Join-Path $temp "bad-vcs-cache"
    New-Item -ItemType Directory -Path $badVcsCache -Force | Out-Null
    $badVcsArchive = New-PlainArchive (Join-Path $temp "bad-vcs-src") $badVcsCache "MIT/Apache-2.0" "not-a-git-commit" -IncludeVcs $true
    $badVcsHash = Get-Sha256 $badVcsArchive
    $badVcsLock = Join-Path $temp "bad-vcs.lock"
    Write-Utf8 $badVcsLock (New-Lock $badVcsHash)
    Expect-Failure {
        & $exporter -CargoLockPath $badVcsLock -RegistryCacheRoot $badVcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badVcsHash
    } "an invalid immutable source commit"

    Write-Host "[PASS] plain positive fixture preserves raw MIT/Apache-2.0 metadata and both license candidates."
    Write-Host "[PASS] plain fixture records absent Cargo VCS metadata and pins the upstream v0.2.3 tag identity."
    Write-Host "[PASS] Negative fixtures reject checksum drift, license drift, a missing candidate, missing VCS metadata and invalid optional VCS commit metadata."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

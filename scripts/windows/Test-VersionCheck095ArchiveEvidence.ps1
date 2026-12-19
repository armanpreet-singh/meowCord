[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-VersionCheck095ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for version_check archive fixtures." }

function Write-Utf8([string]$Path, [string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path, $Text, ([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-VersionCheck095Archive(
    [string]$Root,
    [string]$Output,
    [string]$License,
    [bool]$IncludeVcs = $true,
    [bool]$IncludeApache = $true,
    [bool]$IncludeMit = $true
) {
    $packageDirectory = Join-Path $Root "version_check-0.9.5"
    $manifest = @(
        "[package]",
        'name = "version_check"',
        'version = "0.9.5"',
        'repository = "https://github.com/SergioBenitez/version_check"',
        ('license = "' + $License + '"')
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $packageDirectory "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $packageDirectory "Cargo.toml.orig") $manifest
    if ($IncludeApache) { Write-Utf8 (Join-Path $packageDirectory "LICENSE-APACHE") "Apache-2.0 fixture text" }
    if ($IncludeMit) { Write-Utf8 (Join-Path $packageDirectory "LICENSE-MIT") "MIT fixture text" }
    Write-Utf8 (Join-Path $packageDirectory "README.md") "Licensed under either Apache-2.0 or MIT, at your option."
    Write-Utf8 (Join-Path $packageDirectory ".gitignore") "target/"
    Write-Utf8 (Join-Path $packageDirectory "src/lib.rs") "pub fn fixture() {}"
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = "d77ef9f27cc336719b2d839d09ee6635dd22f758" }; path_in_vcs = "" }
        Write-Utf8 (Join-Path $packageDirectory ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $archive = Join-Path $Output "version_check-0.9.5.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "version_check-0.9.5"
    if ($LASTEXITCODE -ne 0) { throw "version_check fixture archive creation failed." }
    return $archive
}
function Expect-Failure([scriptblock]$Action, [string]$Name) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Name." }
}
function New-LockText([string]$Checksum) {
    return @"
[[package]]
name = "version_check"
version = "0.9.5"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-version_check251-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-VersionCheck095Archive (Join-Path $temp "src") $cache "MIT/Apache-2.0"
    $archiveHash = Get-Sha256 $archive

    $liveKitLock = Join-Path $temp "livekit-Cargo.lock"
    $slintLock = Join-Path $temp "slint-Cargo.lock"
    $lockText = New-LockText $archiveHash
    Write-Utf8 $liveKitLock $lockText
    Write-Utf8 $slintLock $lockText

    $output = Join-Path $temp "out"
    & $exporter -CargoLockPath $liveKitLock -AdditionalCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output -ExpectedChecksumForFixture @{"version_check" = $archiveHash}
    if ($LASTEXITCODE -ne 0) { throw "Positive version_check 0.9.5 archive fixture failed." }

    $archiveRecord = @(Import-Csv (Join-Path $output "version_check-crate-archive.csv"))
    $lockRecords = @(Import-Csv (Join-Path $output "version_check-lock-verification.csv"))
    if ($archiveRecord.Count -ne 1 -or $archiveRecord[0].Package -cne "version_check" -or
        $archiveRecord[0].Version -cne "0.9.5" -or
        $archiveRecord[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
        $archiveRecord[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $archiveRecord[0].SourceRepository -cne "SergioBenitez/version_check" -or
        $archiveRecord[0].LicenseNoticeCandidateCount -ne "2" -or
        $archiveRecord[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
        $archiveRecord[0].VcsCommit -cne "d77ef9f27cc336719b2d839d09ee6635dd22f758" -or
        $archiveRecord[0].SourceTag -cne "v0.9.5" -or
        $archiveRecord[0].SourceTagObjectType -cne "commit" -or
        $archiveRecord[0].SourceTagCommitSignatureStatus -cne "UNSIGNED" -or
        -not [string]::IsNullOrWhiteSpace([string]$archiveRecord[0].VcsPathInRepository)) {
        throw "Positive version_check fixture failed identity, repository, raw slash, license candidate or VCS assertions."
    }
    $projects = @($lockRecords | Select-Object -ExpandProperty Project | Sort-Object)
    if ($lockRecords.Count -ne 2 -or ($projects -join ";") -cne "livekit-windows;slint-tokio" -or
        @($lockRecords | Where-Object { $_.CargoLockSha256 -cne $archiveHash -or $_.ArchiveChecksumMatchesCargoLock -cne "True" }).Count -ne 0) {
        throw "Positive version_check fixture did not verify both Windows PoC lockfiles against the shared archive."
    }

    $badPrimaryLock = Join-Path $temp "bad-livekit-Cargo.lock"
    Write-Utf8 $badPrimaryLock (New-LockText ("0" * 64))
    Expect-Failure {
        & $exporter -CargoLockPath $badPrimaryLock -AdditionalCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-primary") -ExpectedChecksumForFixture @{"version_check" = $archiveHash}
    } "LiveKit Cargo.lock checksum mismatch"

    $badSecondaryLock = Join-Path $temp "bad-slint-Cargo.lock"
    Write-Utf8 $badSecondaryLock (New-LockText ("0" * 64))
    Expect-Failure {
        & $exporter -CargoLockPath $liveKitLock -AdditionalCargoLockPath $badSecondaryLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-secondary") -ExpectedChecksumForFixture @{"version_check" = $archiveHash}
    } "Slint Cargo.lock checksum mismatch"

    $wrongCache = Join-Path $temp "wrong-cache"
    New-Item -ItemType Directory -Path $wrongCache -Force | Out-Null
    $wrongArchive = New-VersionCheck095Archive (Join-Path $temp "wrong-src") $wrongCache "MIT OR Unlicense"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLockText = New-LockText $wrongHash
    $wrongLiveKitLock = Join-Path $temp "wrong-livekit-Cargo.lock"
    $wrongSlintLock = Join-Path $temp "wrong-slint-Cargo.lock"
    Write-Utf8 $wrongLiveKitLock $wrongLockText
    Write-Utf8 $wrongSlintLock $wrongLockText
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLiveKitLock -AdditionalCargoLockPath $wrongSlintLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license") -ExpectedChecksumForFixture @{"version_check" = $wrongHash}
    } "changed raw license expression"

    $noVcsCache = Join-Path $temp "no-vcs-cache"
    New-Item -ItemType Directory -Path $noVcsCache -Force | Out-Null
    $noVcsArchive = New-VersionCheck095Archive (Join-Path $temp "no-vcs-src") $noVcsCache "MIT/Apache-2.0" $false
    $noVcsHash = Get-Sha256 $noVcsArchive
    $noVcsLockText = New-LockText $noVcsHash
    $noVcsLiveKitLock = Join-Path $temp "no-vcs-livekit-Cargo.lock"
    $noVcsSlintLock = Join-Path $temp "no-vcs-slint-Cargo.lock"
    Write-Utf8 $noVcsLiveKitLock $noVcsLockText
    Write-Utf8 $noVcsSlintLock $noVcsLockText
    $noVcsOutput = Join-Path $temp "no-vcs-out"
    & $exporter -CargoLockPath $noVcsLiveKitLock -AdditionalCargoLockPath $noVcsSlintLock -RegistryCacheRoot $noVcsCache -OutputDirectory $noVcsOutput -ExpectedChecksumForFixture @{"version_check" = $noVcsHash}
    if ($LASTEXITCODE -ne 0) { throw "version_check absent-VCS fixture did not complete." }
    $noVcsRecord = @(Import-Csv (Join-Path $noVcsOutput "version_check-crate-archive.csv"))
    if ($noVcsRecord[0].CargoVcsMetadataPresent -cne "False" -or
        -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsCommit) -or
        -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsPathInRepository)) {
        throw "version_check absent-VCS fixture did not preserve empty VCS fields."
    }

    $sourceExporter = Join-Path $PSScriptRoot "Export-VersionCheck095SourceEvidence.ps1"
    Expect-Failure {
        & $sourceExporter -ArchiveEvidenceDirectory $noVcsOutput -OutputDirectory (Join-Path $temp "no-vcs-source-out")
    } "source evidence without Cargo VCS metadata"

    $missingLicenseCache = Join-Path $temp "missing-apache-cache"
    New-Item -ItemType Directory -Path $missingLicenseCache -Force | Out-Null
    $missingLicenseArchive = New-VersionCheck095Archive (Join-Path $temp "missing-apache-src") $missingLicenseCache "MIT/Apache-2.0" $true $false $true
    $missingLicenseHash = Get-Sha256 $missingLicenseArchive
    $missingLicenseLockText = New-LockText $missingLicenseHash
    $missingLiveKitLock = Join-Path $temp "missing-unlicense-livekit-Cargo.lock"
    $missingSlintLock = Join-Path $temp "missing-unlicense-slint-Cargo.lock"
    Write-Utf8 $missingLiveKitLock $missingLicenseLockText
    Write-Utf8 $missingSlintLock $missingLicenseLockText
    Expect-Failure {
        & $exporter -CargoLockPath $missingLiveKitLock -AdditionalCargoLockPath $missingSlintLock -RegistryCacheRoot $missingLicenseCache -OutputDirectory (Join-Path $temp "missing-apache-out") -ExpectedChecksumForFixture @{"version_check" = $missingLicenseHash}
    } "missing package-local LICENSE-APACHE text"

    $missingMitCache = Join-Path $temp "missing-mit-cache"
    New-Item -ItemType Directory -Path $missingMitCache -Force | Out-Null
    $missingMitArchive = New-VersionCheck095Archive (Join-Path $temp "missing-mit-src") $missingMitCache "MIT/Apache-2.0" $true $true $false
    $missingMitHash = Get-Sha256 $missingMitArchive
    $missingMitLockText = New-LockText $missingMitHash
    $missingMitLiveKitLock = Join-Path $temp "missing-mit-livekit-Cargo.lock"
    $missingMitSlintLock = Join-Path $temp "missing-mit-slint-Cargo.lock"
    Write-Utf8 $missingMitLiveKitLock $missingMitLockText
    Write-Utf8 $missingMitSlintLock $missingMitLockText
    Expect-Failure {
        & $exporter -CargoLockPath $missingMitLiveKitLock -AdditionalCargoLockPath $missingMitSlintLock -RegistryCacheRoot $missingMitCache -OutputDirectory (Join-Path $temp "missing-mit-out") -ExpectedChecksumForFixture @{"version_check" = $missingMitHash}
    } "missing package-local LICENSE-MIT text"

    Write-Host "[PASS] version_check 0.9.5 archive fixture captures LICENSE-APACHE and LICENSE-MIT with pinned VCS metadata."
    Write-Host "[PASS] Both Windows PoC lockfiles must independently match the same exact crate archive."
    Write-Host "[PASS] Negative fixtures reject primary/secondary checksum drift, raw-license drift and missing license evidence."
    Write-Host "[PASS] Absent Cargo VCS metadata is recorded without inventing commit or path values."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

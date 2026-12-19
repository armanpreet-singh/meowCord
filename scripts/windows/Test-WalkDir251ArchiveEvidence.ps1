[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-WalkDir251ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for walkdir archive fixtures." }

function Write-Utf8([string]$Path, [string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path, $Text, ([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-WalkDir251Archive(
    [string]$Root,
    [string]$Output,
    [string]$License,
    [bool]$IncludeVcs = $true,
    [bool]$IncludeUnlicense = $true
) {
    $packageDirectory = Join-Path $Root "walkdir-2.5.1"
    $manifest = @(
        "[package]",
        'name = "walkdir"',
        'version = "2.5.1"',
        'repository = "https://github.com/BurntSushi/walkdir"',
        ('license = "' + $License + '"')
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $packageDirectory "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $packageDirectory "Cargo.toml.orig") $manifest
    Write-Utf8 (Join-Path $packageDirectory "COPYING") "Dual-licensed under Unlicense and MIT. You may use this code under either license."
    Write-Utf8 (Join-Path $packageDirectory "LICENSE-MIT") "MIT fixture text"
    if ($IncludeUnlicense) { Write-Utf8 (Join-Path $packageDirectory "UNLICENSE") "Unlicense fixture text" }
    Write-Utf8 (Join-Path $packageDirectory "README.md") "Dual-licensed under MIT or the UNLICENSE."
    Write-Utf8 (Join-Path $packageDirectory ".gitignore") "target/"
    Write-Utf8 (Join-Path $packageDirectory "src/lib.rs") "pub fn fixture() {}"
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = "c00aa730c3e58ebe9677052c5f123f80d53fc9ff" }; path_in_vcs = "" }
        Write-Utf8 (Join-Path $packageDirectory ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $archive = Join-Path $Output "walkdir-2.5.1.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "walkdir-2.5.1"
    if ($LASTEXITCODE -ne 0) { throw "walkdir fixture archive creation failed." }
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
name = "walkdir"
version = "2.5.1"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-walkdir251-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = New-WalkDir251Archive (Join-Path $temp "src") $cache "Unlicense/MIT"
    $archiveHash = Get-Sha256 $archive

    $liveKitLock = Join-Path $temp "livekit-Cargo.lock"
    $slintLock = Join-Path $temp "slint-Cargo.lock"
    $lockText = New-LockText $archiveHash
    Write-Utf8 $liveKitLock $lockText
    Write-Utf8 $slintLock $lockText

    $output = Join-Path $temp "out"
    & $exporter -CargoLockPath $liveKitLock -AdditionalCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output -ExpectedChecksumForFixture @{"walkdir" = $archiveHash}
    if ($LASTEXITCODE -ne 0) { throw "Positive walkdir 2.5.1 archive fixture failed." }

    $archiveRecord = @(Import-Csv (Join-Path $output "walkdir-crate-archive.csv"))
    $lockRecords = @(Import-Csv (Join-Path $output "walkdir-lock-verification.csv"))
    if ($archiveRecord.Count -ne 1 -or $archiveRecord[0].Package -cne "walkdir" -or
        $archiveRecord[0].Version -cne "2.5.1" -or
        $archiveRecord[0].LicenseExpressionOriginal -cne "Unlicense/MIT" -or
        $archiveRecord[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $archiveRecord[0].SourceRepository -cne "BurntSushi/walkdir" -or
        $archiveRecord[0].LicenseNoticeCandidateCount -ne "3" -or
        $archiveRecord[0].LicenseNoticeCandidatePaths -cne "COPYING;LICENSE-MIT;UNLICENSE" -or
        $archiveRecord[0].VcsCommit -cne "c00aa730c3e58ebe9677052c5f123f80d53fc9ff" -or
        -not [string]::IsNullOrWhiteSpace([string]$archiveRecord[0].VcsPathInRepository)) {
        throw "Positive walkdir fixture failed identity, repository, raw slash, license candidate or VCS assertions."
    }
    $projects = @($lockRecords | Select-Object -ExpandProperty Project | Sort-Object)
    if ($lockRecords.Count -ne 2 -or ($projects -join ";") -cne "livekit-windows;slint-tokio" -or
        @($lockRecords | Where-Object { $_.CargoLockSha256 -cne $archiveHash -or $_.ArchiveChecksumMatchesCargoLock -cne "True" }).Count -ne 0) {
        throw "Positive walkdir fixture did not verify both Windows PoC lockfiles against the shared archive."
    }

    $badPrimaryLock = Join-Path $temp "bad-livekit-Cargo.lock"
    Write-Utf8 $badPrimaryLock (New-LockText ("0" * 64))
    Expect-Failure {
        & $exporter -CargoLockPath $badPrimaryLock -AdditionalCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-primary") -ExpectedChecksumForFixture @{"walkdir" = $archiveHash}
    } "LiveKit Cargo.lock checksum mismatch"

    $badSecondaryLock = Join-Path $temp "bad-slint-Cargo.lock"
    Write-Utf8 $badSecondaryLock (New-LockText ("0" * 64))
    Expect-Failure {
        & $exporter -CargoLockPath $liveKitLock -AdditionalCargoLockPath $badSecondaryLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-secondary") -ExpectedChecksumForFixture @{"walkdir" = $archiveHash}
    } "Slint Cargo.lock checksum mismatch"

    $wrongCache = Join-Path $temp "wrong-cache"
    New-Item -ItemType Directory -Path $wrongCache -Force | Out-Null
    $wrongArchive = New-WalkDir251Archive (Join-Path $temp "wrong-src") $wrongCache "MIT OR Unlicense"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLockText = New-LockText $wrongHash
    $wrongLiveKitLock = Join-Path $temp "wrong-livekit-Cargo.lock"
    $wrongSlintLock = Join-Path $temp "wrong-slint-Cargo.lock"
    Write-Utf8 $wrongLiveKitLock $wrongLockText
    Write-Utf8 $wrongSlintLock $wrongLockText
    Expect-Failure {
        & $exporter -CargoLockPath $wrongLiveKitLock -AdditionalCargoLockPath $wrongSlintLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license") -ExpectedChecksumForFixture @{"walkdir" = $wrongHash}
    } "changed raw license expression"

    $noVcsCache = Join-Path $temp "no-vcs-cache"
    New-Item -ItemType Directory -Path $noVcsCache -Force | Out-Null
    $noVcsArchive = New-WalkDir251Archive (Join-Path $temp "no-vcs-src") $noVcsCache "Unlicense/MIT" $false
    $noVcsHash = Get-Sha256 $noVcsArchive
    $noVcsLockText = New-LockText $noVcsHash
    $noVcsLiveKitLock = Join-Path $temp "no-vcs-livekit-Cargo.lock"
    $noVcsSlintLock = Join-Path $temp "no-vcs-slint-Cargo.lock"
    Write-Utf8 $noVcsLiveKitLock $noVcsLockText
    Write-Utf8 $noVcsSlintLock $noVcsLockText
    $noVcsOutput = Join-Path $temp "no-vcs-out"
    & $exporter -CargoLockPath $noVcsLiveKitLock -AdditionalCargoLockPath $noVcsSlintLock -RegistryCacheRoot $noVcsCache -OutputDirectory $noVcsOutput -ExpectedChecksumForFixture @{"walkdir" = $noVcsHash}
    if ($LASTEXITCODE -ne 0) { throw "walkdir absent-VCS fixture did not complete." }
    $noVcsRecord = @(Import-Csv (Join-Path $noVcsOutput "walkdir-crate-archive.csv"))
    if ($noVcsRecord[0].CargoVcsMetadataPresent -cne "False" -or
        -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsCommit) -or
        -not [string]::IsNullOrWhiteSpace([string]$noVcsRecord[0].VcsPathInRepository)) {
        throw "walkdir absent-VCS fixture did not preserve empty VCS fields."
    }

    $missingLicenseCache = Join-Path $temp "missing-unlicense-cache"
    New-Item -ItemType Directory -Path $missingLicenseCache -Force | Out-Null
    $missingLicenseArchive = New-WalkDir251Archive (Join-Path $temp "missing-unlicense-src") $missingLicenseCache "Unlicense/MIT" $true $false
    $missingLicenseHash = Get-Sha256 $missingLicenseArchive
    $missingLicenseLockText = New-LockText $missingLicenseHash
    $missingLiveKitLock = Join-Path $temp "missing-unlicense-livekit-Cargo.lock"
    $missingSlintLock = Join-Path $temp "missing-unlicense-slint-Cargo.lock"
    Write-Utf8 $missingLiveKitLock $missingLicenseLockText
    Write-Utf8 $missingSlintLock $missingLicenseLockText
    Expect-Failure {
        & $exporter -CargoLockPath $missingLiveKitLock -AdditionalCargoLockPath $missingSlintLock -RegistryCacheRoot $missingLicenseCache -OutputDirectory (Join-Path $temp "missing-unlicense-out") -ExpectedChecksumForFixture @{"walkdir" = $missingLicenseHash}
    } "missing package-local UNLICENSE text"

    Write-Host "[PASS] walkdir 2.5.1 archive fixture captures COPYING, LICENSE-MIT and UNLICENSE with pinned VCS metadata."
    Write-Host "[PASS] Both Windows PoC lockfiles must independently match the same exact crate archive."
    Write-Host "[PASS] Negative fixtures reject primary/secondary checksum drift, raw-license drift and missing license evidence."
    Write-Host "[PASS] Absent Cargo VCS metadata is recorded without inventing commit or path values."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

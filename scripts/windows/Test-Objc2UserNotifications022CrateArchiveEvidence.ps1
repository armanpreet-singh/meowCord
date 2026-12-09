[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-Objc2UserNotifications022CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "objc2-user-notifications 0.2.2 archive exporter not found: $exporter"
}
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) {
    throw "tar.exe is required for the objc2-user-notifications 0.2.2 archive fixture."
}
function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-LockRecord {
    param([string]$Checksum)
    return @"
[[package]]
name = "objc2-user-notifications"
version = "0.2.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Invoke-ExpectedFailure {
    param([scriptblock]$Action, [string]$Description)
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-objc2-user-notifications-0.2.2-crate-test-" + [guid]::NewGuid().ToString("N"))
$cache = Join-Path $temp "registry-cache"
$sourceRoot = Join-Path $temp "source"
$output = Join-Path $temp "output"
$badLock = Join-Path $temp "slint-Cargo-negative.lock"
$slintLock = Join-Path $temp "slint-Cargo.lock"
$liveKitLock = Join-Path $temp "livekit-Cargo.lock"
New-Item -ItemType Directory -Path $cache -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null
try {
    $version = "0.2.2"
    $commit = "e282618be4c3a3b9542957e0c8540e9588472ce8"
    $packageRoot = "objc2-user-notifications-$version"
    $packageDir = Join-Path $sourceRoot $packageRoot
    New-Item -ItemType Directory -Path $packageDir -Force | Out-Null

    $manifest = @(
        "[package]",
        'name = "objc2-user-notifications"',
        'version = "0.2.2"',
        'license = "MIT"',
        'repository = "https://github.com/madsmtm/objc2"'
    ) -join [Environment]::NewLine
    Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)
    $vcs = [ordered]@{
        git = [ordered]@{ sha1 = $commit }
        path_in_vcs = "framework-crates/objc2-user-notifications"
    } | ConvertTo-Json -Depth 4
    Write-Utf8NoBom -Path (Join-Path $packageDir ".cargo_vcs_info.json") -Text ($vcs + [Environment]::NewLine)
    Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE.txt") -Text ("MIT License" + [Environment]::NewLine + "Permission is hereby granted, free of charge." + [Environment]::NewLine)
    $sourceDir = Join-Path $packageDir "src"
    $sourceTests = Join-Path $sourceDir "tests"
    New-Item -ItemType Directory -Path $sourceTests -Force | Out-Null
    Write-Utf8NoBom -Path (Join-Path $sourceDir "copying.rs") -Text "pub struct CopyingProtocol;`n"
    Write-Utf8NoBom -Path (Join-Path $sourceTests "copying.rs") -Text "fn copying_test() {}`n"

    $archivePath = Join-Path $cache "$packageRoot.crate"
    & $tarCommand.Source -czf $archivePath -C $sourceRoot $packageRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create objc2-user-notifications 0.2.2 archive fixture." }
    $checksum = Get-Sha256 -Path $archivePath
    $targetLockRecord = New-LockRecord -Checksum $checksum
    $excludedVersionLockRecord = @"
[[package]]
name = "objc2-link-presentation"
version = "0.2.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "a1a1ae721c5e35be65f01a03b6d2ac13a54cb4fa70d8a5da293d7b0020261398"

"@
    $liveKitLockRecord = @"
[[package]]
name = "objc2-user-notifications"
version = "0.3.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "9df9128cbbfef73cda168416ccf7f837b62737d748333bfe9ab71c245d76613e"

"@
    Write-Utf8NoBom -Path $slintLock -Text ($targetLockRecord + $excludedVersionLockRecord)
    Write-Utf8NoBom -Path $liveKitLock -Text $liveKitLockRecord
    & $exporter -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "objc2-user-notifications 0.2.2 archive exporter returned a non-zero exit code." }
    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "objc2-user-notifications-0.2.2-crate-archives.csv"))
    if ($archiveRows.Count -ne 1) { throw "Expected one unique objc2-user-notifications 0.2.2 archive row; found $($archiveRows.Count)." }
    $row = $archiveRows[0]
    if ($row.Package -cne "objc2-user-notifications" -or $row.Version -cne $version -or
        $row.Projects -cne "slint-tokio" -or $row.ProjectLockfileCount -ne "1" -or
        $row.CargoLockChecksumSha256 -cne $checksum -or $row.ArchiveSha256 -cne $checksum -or
        $row.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $row.NormalizedManifestLicense -cne "MIT" -or
        $row.ExpectedLicenseExpression -cne "MIT" -or
        $row.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED" -or
        $row.CandidateLicenseNoticeFileCount -ne "1" -or $row.CandidatePaths -cne "LICENSE.txt" -or
        $row.ManifestIdentityStatus -cne "MATCH" -or
        $row.SourceRepository -cne "madsmtm/objc2" -or
        $row.VcsCommit -cne $commit -or $row.VcsPathInRepository -cne "framework-crates/objc2-user-notifications") {
        throw "objc2-user-notifications 0.2.2 archive identity, license, VCS or single-lockfile mapping mismatch."
    }
    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "objc2-user-notifications-0.2.2-project-lock-crosswalk.csv"))
    if ($crosswalk.Count -ne 1 -or $crosswalk[0].Project -cne "slint-tokio" -or
        $crosswalk[0].Package -cne "objc2-user-notifications" -or $crosswalk[0].Version -cne $version -or
        $crosswalk[0].NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
        throw "objc2-user-notifications 0.2.2 crosswalk does not match the single expected Slint lockfile row."
    }
    if (@($crosswalk | Where-Object { $_.Package -eq "objc2-link-presentation" -and $_.Version -eq "0.2.2" }).Count -ne 0) {
        throw "P0.55 incorrectly included the unrelated objc2-link-presentation 0.2.2 lockfile row."
    }
    $liveKitLockLines = @(Get-Content -LiteralPath $liveKitLock)
    if (-not ($liveKitLockLines -contains 'name = "objc2-user-notifications"') -or
        -not ($liveKitLockLines -contains 'version = "0.3.2"') -or
        -not ($liveKitLockLines -contains 'checksum = "9df9128cbbfef73cda168416ccf7f837b62737d748333bfe9ab71c245d76613e"')) {
        throw "P0.55 LiveKit 0.3.2 negative fixture does not preserve its separate package identity/checksum."
    }
    if (@($crosswalk | Where-Object { $_.Package -eq "objc2-user-notifications" -and $_.Version -eq "0.3.2" }).Count -ne 0) {
        throw "P0.55 incorrectly included the separate LiveKit objc2-user-notifications 0.3.2 lockfile identity."
    }
    $evidence = @(Import-Csv -LiteralPath (Join-Path $output "objc2-user-notifications-0.2.2-crate-evidence-files.csv"))
    if (@($evidence | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "LICENSE_OR_NOTICE_FILE").Count -ne 1 -or
        @($evidence | Where-Object { $_.EvidenceType -eq "LICENSE_OR_NOTICE_FILE" -and [System.IO.Path]::GetExtension($_.RelativePath) -eq ".rs" }).Count -ne 0) {
        throw "Expected one archive/VCS evidence pair, one LICENSE.txt candidate, and no Rust source-code candidates."
    }
    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "objc2-user-notifications-0.2.2-crate-evidence-sha256.csv"))
    foreach ($item in $manifestRows) {
        $path = Join-Path $output $item.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $item.Sha256.ToLowerInvariant() -or
            (Get-Item -LiteralPath $path).Length -ne [int64]$item.SizeBytes) {
            throw "objc2-user-notifications 0.2.2 archive manifest hash/size mismatch: $path"
        }
    }
    Write-Utf8NoBom -Path $badLock -Text (New-LockRecord -Checksum ("0" * 64))
    Invoke-ExpectedFailure -Description "a lockfile checksum that differs from the exact crate archive" -Action {
        & $exporter -SlintCargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "negative-output")
    }
    Write-Host "[PASS] Captured the synthetic objc2-user-notifications 0.2.2 archive matching the Slint Cargo.lock row."
    Write-Host "[PASS] Preserved direct MIT SPDX, captured LICENSE.txt, and excluded Rust source files named copying.rs."
    Write-Host "[PASS] Retained archive-derived immutable commit and framework-crates/objc2-user-notifications source path."
    Write-Host "[PASS] Independently verified compact archive evidence sizes and SHA-256 hashes."
    Write-Host "[PASS] Rejected a lockfile checksum that differs from the archive."
    Write-Host "[PASS] Excluded the unrelated objc2-link-presentation 0.2.2 Cargo.lock record from the 0.2.2 evidence scope."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

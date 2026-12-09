[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-Objc2UserNotifications022CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "profiling 1.0.18 archive exporter not found: $exporter"
}
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) {
    throw "tar.exe is required for the profiling 1.0.18 archive fixture."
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
name = "profiling"
version = "1.0.18"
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

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-profiling-1.0.18-crate-test-" + [guid]::NewGuid().ToString("N"))
$cache = Join-Path $temp "registry-cache"
$sourceRoot = Join-Path $temp "source"
$output = Join-Path $temp "output"
$badLock = Join-Path $temp "slint-Cargo-negative.lock"
$slintLock = Join-Path $temp "slint-Cargo.lock"
New-Item -ItemType Directory -Path $cache -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null
try {
    $version = "1.0.18"
    $commit = "8271551172eb6fa4cba47369aedd93790c623df9"
    $packageRoot = "profiling-$version"
    $packageDir = Join-Path $sourceRoot $packageRoot
    New-Item -ItemType Directory -Path $packageDir -Force | Out-Null

    $manifest = @(
        "[package]",
        'name = "profiling"',
        'version = "1.0.18"',
        'license = "MIT OR Apache-2.0"',
        'repository = "https://github.com/aclysma/profiling"'
    ) -join [Environment]::NewLine
    Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)
    $vcs = [ordered]@{
        git = [ordered]@{ sha1 = $commit }
        path_in_vcs = "profiling"
    } | ConvertTo-Json -Depth 4
    Write-Utf8NoBom -Path (Join-Path $packageDir ".cargo_vcs_info.json") -Text ($vcs + [Environment]::NewLine)
    Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE-MIT") -Text ("MIT License" + [Environment]::NewLine + "Permission is hereby granted, free of charge." + [Environment]::NewLine)
    Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE-APACHE") -Text ("Apache License" + [Environment]::NewLine + "Version 2.0, January 2004" + [Environment]::NewLine + "http://www.apache.org/licenses/LICENSE-2.0" + [Environment]::NewLine)
    $sourceDir = Join-Path $packageDir "src"
    $sourceTests = Join-Path $sourceDir "tests"
    New-Item -ItemType Directory -Path $sourceTests -Force | Out-Null
    Write-Utf8NoBom -Path (Join-Path $sourceDir "copying.rs") -Text "pub struct CopyingProtocol;`n"
    Write-Utf8NoBom -Path (Join-Path $sourceTests "copying.rs") -Text "fn copying_test() {}`n"

    $archivePath = Join-Path $cache "$packageRoot.crate"
    & $tarCommand.Source -czf $archivePath -C $sourceRoot $packageRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create profiling 1.0.18 archive fixture." }
    $checksum = Get-Sha256 -Path $archivePath
    $targetLockRecord = New-LockRecord -Checksum $checksum
    $excludedVersionLockRecord = @"
[[package]]
name = "objc2-user-notifications"
version = "0.2.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "a1a1ae721c5e35be65f01a03b6d2ac13a54cb4fa70d8a5da293d7b0020261398"

"@
    Write-Utf8NoBom -Path $slintLock -Text ($targetLockRecord + $excludedVersionLockRecord)
    & $exporter -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "profiling 1.0.18 archive exporter returned a non-zero exit code." }
    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "profiling-1.0.18-crate-archives.csv"))
    if ($archiveRows.Count -ne 1) { throw "Expected one unique profiling 1.0.18 archive row; found $($archiveRows.Count)." }
    $row = $archiveRows[0]
    if ($row.Package -cne "profiling" -or $row.Version -cne $version -or
        $row.Projects -cne "slint-tokio" -or $row.ProjectLockfileCount -ne "1" -or
        $row.CargoLockChecksumSha256 -cne $checksum -or $row.ArchiveSha256 -cne $checksum -or
        $row.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $row.NormalizedManifestLicense -cne "MIT OR Apache-2.0" -or
        $row.ExpectedLicenseExpression -cne "MIT OR Apache-2.0" -or
        $row.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED" -or
        $row.CandidateLicenseNoticeFileCount -ne "2" -or $row.CandidatePaths -cne "LICENSE-APACHE; LICENSE-MIT" -or
        $row.ManifestIdentityStatus -cne "MATCH" -or
        $row.SourceRepository -cne "aclysma/profiling" -or
        $row.VcsCommit -cne $commit -or $row.VcsPathInRepository -cne "framework-crates/profiling") {
        throw "profiling 1.0.18 archive identity, license, VCS or single-lockfile mapping mismatch."
    }
    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "profiling-1.0.18-project-lock-crosswalk.csv"))
    if ($crosswalk.Count -ne 1 -or $crosswalk[0].Project -cne "slint-tokio" -or
        $crosswalk[0].Package -cne "profiling" -or $crosswalk[0].Version -cne $version -or
        $crosswalk[0].NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
        throw "profiling 1.0.18 crosswalk does not match the single expected Slint lockfile row."
    }
    if (@($crosswalk | Where-Object { $_.Package -eq "objc2-user-notifications" -and $_.Version -eq "0.2.2" }).Count -ne 0) {
        throw "P0.56 incorrectly included the unrelated objc2-user-notifications 1.0.18 lockfile row."
    }
    $evidence = @(Import-Csv -LiteralPath (Join-Path $output "profiling-1.0.18-crate-evidence-files.csv"))
    if (@($evidence | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "LICENSE_OR_NOTICE_FILE").Count -ne 2 -or
        @($evidence | Where-Object { $_.EvidenceType -eq "LICENSE_OR_NOTICE_FILE" -and [System.IO.Path]::GetExtension($_.RelativePath) -eq ".rs" }).Count -ne 0) {
        throw "Expected one archive/VCS evidence pair, two LICENSE-MIT/LICENSE-APACHE candidates, and no Rust source-code candidates."
    }
    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "profiling-1.0.18-crate-evidence-sha256.csv"))
    foreach ($item in $manifestRows) {
        $path = Join-Path $output $item.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $item.Sha256.ToLowerInvariant() -or
            (Get-Item -LiteralPath $path).Length -ne [int64]$item.SizeBytes) {
            throw "profiling 1.0.18 archive manifest hash/size mismatch: $path"
        }
    }
    Write-Utf8NoBom -Path $badLock -Text (New-LockRecord -Checksum ("0" * 64))
    Invoke-ExpectedFailure -Description "a lockfile checksum that differs from the exact crate archive" -Action {
        & $exporter -SlintCargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "negative-output")
    }
    Write-Host "[PASS] Captured the synthetic profiling 1.0.18 archive matching the Slint Cargo.lock row."
    Write-Host "[PASS] Preserved MIT OR Apache-2.0 SPDX, captured both license files, and excluded Rust source files named copying.rs."
    Write-Host "[PASS] Retained archive-derived immutable release commit and profiling source path."
    Write-Host "[PASS] Independently verified compact archive evidence sizes and SHA-256 hashes."
    Write-Host "[PASS] Rejected a lockfile checksum that differs from the archive."
    Write-Host "[PASS] Excluded the unrelated objc2-user-notifications 0.2.2 Cargo.lock record from the profiling evidence scope."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

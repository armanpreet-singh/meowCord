[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-Objc2FrameworkCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "objc2-app-kit 0.3.2 archive exporter not found: $exporter"
}
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) {
    throw "tar.exe is required for the objc2-app-kit 0.3.2 archive fixture."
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
name = "objc2-app-kit"
version = "0.3.2"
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

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-objc2-app-kit-0.3.2-crate-test-" + [guid]::NewGuid().ToString("N"))
$cache = Join-Path $temp "registry-cache"
$sourceRoot = Join-Path $temp "source"
$output = Join-Path $temp "output"
$badLock = Join-Path $temp "slint-Cargo-negative.lock"
$slintLock = Join-Path $temp "slint-Cargo.lock"
New-Item -ItemType Directory -Path $cache -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null
try {
    $version = "0.3.2"
    $commit = "7b1abfd750a2cacaea71d6a56ecfb83cb7de560b"
    $packageRoot = "objc2-app-kit-$version"
    $packageDir = Join-Path $sourceRoot $packageRoot
    New-Item -ItemType Directory -Path $packageDir -Force | Out-Null

    $manifest = @(
        "[package]",
        'name = "objc2-app-kit"',
        'version = "0.3.2"',
        'license = "Zlib OR Apache-2.0 OR MIT"',
        'license-file = "LICENSE.md"',
        'repository = "https://github.com/madsmtm/objc2"'
    ) -join [Environment]::NewLine
    Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)
    $vcs = [ordered]@{
        git = [ordered]@{ sha1 = $commit }
        path_in_vcs = "framework-crates/objc2-app-kit"
    } | ConvertTo-Json -Depth 4
    Write-Utf8NoBom -Path (Join-Path $packageDir ".cargo_vcs_info.json") -Text ($vcs + [Environment]::NewLine)
    Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE.md") -Text ("# License" + [Environment]::NewLine + "All other crates are trio-licensed under the [Zlib], [Apache-2.0] or [MIT] license, at your option." + [Environment]::NewLine + "These crates are derived from Apple SDKs; it is unclear whether distributing derived works is allowed under the Xcode license." + [Environment]::NewLine)

    $archivePath = Join-Path $cache "$packageRoot.crate"
    & $tarCommand.Source -czf $archivePath -C $sourceRoot $packageRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create objc2-app-kit 0.3.2 archive fixture." }
    $checksum = Get-Sha256 -Path $archivePath
    Write-Utf8NoBom -Path $slintLock -Text (New-LockRecord -Checksum $checksum)

    & $exporter -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "objc2-app-kit 0.3.2 archive exporter returned a non-zero exit code." }
    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "objc2-app-kit-0.3.2-crate-archives.csv"))
    if ($archiveRows.Count -ne 1) { throw "Expected one unique objc2-app-kit 0.3.2 archive row; found $($archiveRows.Count)." }
    $row = $archiveRows[0]
    if ($row.Package -cne "objc2-app-kit" -or $row.Version -cne $version -or
        $row.Projects -cne "slint-tokio" -or $row.ProjectLockfileCount -ne "1" -or
        $row.CargoLockChecksumSha256 -cne $checksum -or $row.ArchiveSha256 -cne $checksum -or
        $row.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $row.NormalizedManifestLicense -cne "MIT" -or
        $row.ExpectedLicenseExpression -cne "Zlib OR Apache-2.0 OR MIT" -or
        $row.NormalizedManifestLicenseFile -cne "LICENSE.md" -or
        [int]$row.CandidateLicenseNoticeFileCount -lt 1 -or
        $row.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED" -or
        $row.ManifestIdentityStatus -cne "MATCH" -or
        $row.SourceRepository -cne "madsmtm/objc2" -or
        $row.VcsCommit -cne $commit -or $row.VcsPathInRepository -cne "framework-crates/objc2-app-kit") {
        throw "objc2-app-kit 0.3.2 archive identity, license, VCS or single-lockfile mapping mismatch."
    }
    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "objc2-app-kit-0.3.2-project-lock-crosswalk.csv"))
    if ($crosswalk.Count -ne 1 -or $crosswalk[0].Project -cne "slint-tokio" -or
        $crosswalk[0].Package -cne "objc2-app-kit" -or $crosswalk[0].Version -cne $version -or
        $crosswalk[0].NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
        throw "objc2-app-kit 0.3.2 crosswalk does not match the single expected Slint lockfile row."
    }
    $evidence = @(Import-Csv -LiteralPath (Join-Path $output "objc2-app-kit-0.3.2-crate-evidence-files.csv"))
    if (@($evidence | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 1) {
        throw "Expected one retained objc2-app-kit 0.3.2 archive and one Cargo VCS provenance record."
    }
    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "objc2-app-kit-0.3.2-crate-evidence-sha256.csv"))
    foreach ($item in $manifestRows) {
        $path = Join-Path $output $item.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $item.Sha256.ToLowerInvariant() -or
            (Get-Item -LiteralPath $path).Length -ne [int64]$item.SizeBytes) {
            throw "objc2-app-kit 0.3.2 archive manifest hash/size mismatch: $path"
        }
    }
    Write-Utf8NoBom -Path $badLock -Text (New-LockRecord -Checksum ("0" * 64))
    Invoke-ExpectedFailure -Description "a lockfile checksum that differs from the exact crate archive" -Action {
        & $exporter -SlintCargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "negative-output")
    }
    Write-Host "[PASS] Captured the synthetic objc2-app-kit 0.3.2 archive matching the Slint Cargo.lock row."
    Write-Host "[PASS] Preserved the complete Zlib OR Apache-2.0 OR MIT SPDX expression, LICENSE.md and native-signal absence."
    Write-Host "[PASS] Retained archive-derived immutable commit and framework-crates/objc2-app-kit source path."
    Write-Host "[PASS] Independently verified compact archive evidence sizes and SHA-256 hashes."
    Write-Host "[PASS] Rejected a lockfile checksum that differs from the archive."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

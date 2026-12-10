[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-ClipboardWin550CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "clipboard-win 5.5.0 archive exporter not found." }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required for the clipboard-win 5.5.0 archive fixture." }

function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function New-LockRecord {
    param([string]$Checksum, [string]$Version = "5.5.0")
    return @"
[[package]]
name = "clipboard-win"
version = "$Version"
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

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-clipboard-win-5.5.0-crate-test-" + [guid]::NewGuid().ToString("N"))
$cache = Join-Path $temp "registry-cache"
$sourceRoot = Join-Path $temp "source"
$output = Join-Path $temp "output"
$liveLock = Join-Path $temp "livekit-Cargo.lock"
$slintLock = Join-Path $temp "slint-Cargo.lock"
$badSlintLock = Join-Path $temp "slint-Cargo-negative.lock"
New-Item -ItemType Directory -Path $cache -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

try {
    $version = "5.5.0"
    $commit = "a71229f8eab05000491982a0e6b4b3e66b3e0c6c"
    $packageRoot = "clipboard-win-$version"
    $packageDir = Join-Path $sourceRoot $packageRoot
    New-Item -ItemType Directory -Path $packageDir -Force | Out-Null

    $manifest = @(
        "[package]",
        'name = "clipboard-win"',
        'version = "5.5.0"',
        'license = "BSL-1.0"',
        'repository = "https://github.com/DoumanAsh/clipboard-win"',
        "include = [",
        '    "**/*.rs",',
        '    "Cargo.toml",',
        '    "README.md",',
        "]"
    ) -join [Environment]::NewLine
    Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)
    $vcs = [ordered]@{
        git = [ordered]@{ sha1 = $commit }
        path_in_vcs = ""
    } | ConvertTo-Json -Depth 4
    Write-Utf8NoBom -Path (Join-Path $packageDir ".cargo_vcs_info.json") -Text ($vcs + [Environment]::NewLine)

    $sourceDir = Join-Path $packageDir "src"
    $testSourceDir = Join-Path $sourceDir "tests"
    New-Item -ItemType Directory -Path $testSourceDir -Force | Out-Null
    Write-Utf8NoBom -Path (Join-Path $sourceDir "copying.rs") -Text ("pub fn copy_fixture() {}" + [Environment]::NewLine)
    Write-Utf8NoBom -Path (Join-Path $testSourceDir "copying.rs") -Text ("#[test]" + [Environment]::NewLine + "fn copy_fixture() {}" + [Environment]::NewLine)
    Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE") -Text ("Boost Software License - Version 1.0" + [Environment]::NewLine + "Permission is hereby granted, free of charge." + [Environment]::NewLine)

    $archivePath = Join-Path $cache "$packageRoot.crate"
    & $tarCommand.Source -czf $archivePath -C $sourceRoot $packageRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create clipboard-win 5.5.0 archive fixture." }
    $checksum = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    Write-Utf8NoBom -Path $liveLock -Text "# No clipboard-win 5.5.0 row exists in livekit-windows."
    Write-Utf8NoBom -Path $slintLock -Text (New-LockRecord -Checksum $checksum -Version "5.5.0")

    & $exporter -LiveKitCargoLockPath $liveLock -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "clipboard-win 5.5.0 archive exporter returned a non-zero exit code." }

    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "clipboard-win-5.5.0-crate-archives.csv"))
    if ($archiveRows.Count -ne 1) { throw "Expected one unique clipboard-win 5.5.0 archive row; found $($archiveRows.Count)." }
    $row = $archiveRows[0]
    if ($row.Package -cne "clipboard-win" -or $row.Version -cne $version -or
        $row.Projects -cne "slint-tokio" -or $row.ProjectLockfileCount -ne "1" -or
        $row.CargoLockChecksumSha256 -cne $checksum -or $row.ArchiveSha256 -cne $checksum -or
        $row.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $row.NormalizedManifestLicense -cne "BSL-1.0" -or $row.ExpectedLicenseExpression -cne "BSL-1.0" -or
        $row.CandidateLicenseNoticeFileCount -ne "1" -or $row.CandidatePaths -cne "LICENSE" -or
        $row.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED" -or
        $row.ManifestIdentityStatus -cne "MATCH" -or
        $row.SourceRepository -cne "DoumanAsh/clipboard-win" -or
        $row.VcsCommit -cne $commit -or $row.VcsPathInRepository -cne "") {
        throw "clipboard-win 5.5.0 archive identity, direct BSL-1.0 license and package include allowlist, VCS or single-project mapping mismatch."
    }

    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "clipboard-win-5.5.0-project-lock-crosswalk.csv"))
    $projects = @($crosswalk | Select-Object -ExpandProperty Project -Unique | Sort-Object)
    if ($crosswalk.Count -ne 1 -or ($projects -join ";") -ne "slint-tokio" -or
        @($crosswalk | Where-Object { $_.Package -ne "clipboard-win" -or $_.Version -ne $version -or
            $_.CargoLockChecksumSha256 -ne $checksum -or $_.LicenseExpression -ne "BSL-1.0" }).Count -ne 0) {
        throw "clipboard-win 5.5.0 crosswalk does not reconcile the single Slint package row."
    }

    $evidence = @(Import-Csv -LiteralPath (Join-Path $output "clipboard-win-5.5.0-crate-evidence-files.csv"))
    if (@($evidence | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "LICENSE_OR_NOTICE_FILE").Count -ne 1 -or
        @($evidence | Where-Object { $_.EvidenceType -eq "LICENSE_OR_NOTICE_FILE" -and $_.RelativePath -eq "LICENSE" }).Count -ne 1 -or
        @($evidence | Where-Object { $_.RelativePath -match '(^|/)copying\.rs$' }).Count -ne 0) {
        throw "Expected one synthetic LICENSE candidate and no false-positive Rust copying.rs source candidates."
    }

    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "clipboard-win-5.5.0-crate-evidence-sha256.csv"))
    foreach ($item in $manifestRows) {
        $path = Join-Path $output $item.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $item.Sha256.ToLowerInvariant() -or
            (Get-Item -LiteralPath $path).Length -ne [int64]$item.SizeBytes) {
            throw "clipboard-win 5.5.0 archive manifest hash/size mismatch: $path"
        }
    }

    Write-Utf8NoBom -Path $badSlintLock -Text (New-LockRecord -Checksum ("0" * 64) -Version "5.5.0")
    Invoke-ExpectedFailure -Description "a mismatched Slint checksum while the LiveKit lockfile has no clipboard-win 5.5.0 row" -Action {
        & $exporter -LiveKitCargoLockPath $liveLock -SlintCargoLockPath $badSlintLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "negative-output")
    }
    Write-Host "[PASS] One exact clipboard-win 5.5.0 archive matches the slint-tokio Cargo.lock row."
    Write-Host "[PASS] The single Slint project crosswalk row matches the archive SHA-256 and inherited trio SPDX expression."
    Write-Host "[PASS] LICENSE is detected while src/copying.rs implementation/test files are not false positives."
    Write-Host "[PASS] Compact archive manifest sizes and SHA-256 hashes match."
    Write-Host "[PASS] Negative fixture rejects a mismatched Slint checksum and ignores the LiveKit lockfile with no 5.5.0 row."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

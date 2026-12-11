[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-DrmFourcc220CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "drm-fourcc 2.2.0 archive exporter not found." }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required for the drm-fourcc 2.2.0 archive fixture." }

function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function New-LockRecord {
    param([string]$Checksum, [string]$Version = "2.2.0")
    return @"
[[package]]
name = "drm-fourcc"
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

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-drm-fourcc-2.2.0-crate-test-" + [guid]::NewGuid().ToString("N"))
$cache = Join-Path $temp "registry-cache"
$sourceRoot = Join-Path $temp "source"
$output = Join-Path $temp "output"
$liveLock = Join-Path $temp "livekit-Cargo.lock"
$slintLock = Join-Path $temp "slint-Cargo.lock"
$badSlintLock = Join-Path $temp "slint-Cargo-negative.lock"
New-Item -ItemType Directory -Path $cache -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

try {
    $version = "2.2.0"
    $commit = "7b9f80060ffd4b35cd236437e65a17fb517d163c"
    $packageRoot = "drm-fourcc-$version"
    $packageDir = Join-Path $sourceRoot $packageRoot
    New-Item -ItemType Directory -Path $packageDir -Force | Out-Null

    $manifest = @(
        "[package]",
        'name = "drm-fourcc"',
        'version = "2.2.0"',
        'license = "MIT"',
        'repository = "https://github.com/danielzfranklin/drm-fourcc-rs"',
        'readme = "README.md"'
    ) -join [Environment]::NewLine
    Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)
    $fixtureBuildScript = @'
#[cfg(not(feature = "build_bindings"))]
fn main() {
    println!("cargo:rerun-if-changed=build.rs");
}
#[cfg(feature = "build_bindings")]
fn main() {
    generate::generate().unwrap();
}
'@
    Write-Utf8NoBom -Path (Join-Path $packageDir "build.rs") -Text ($fixtureBuildScript + [Environment]::NewLine)
    $vcs = [ordered]@{
        git = [ordered]@{ sha1 = $commit }
    } | ConvertTo-Json -Depth 4
    Write-Utf8NoBom -Path (Join-Path $packageDir ".cargo_vcs_info.json") -Text ($vcs + [Environment]::NewLine)

    $sourceDir = Join-Path $packageDir "src"
    $testSourceDir = Join-Path $sourceDir "tests"
    New-Item -ItemType Directory -Path $testSourceDir -Force | Out-Null
    Write-Utf8NoBom -Path (Join-Path $sourceDir "copying.rs") -Text ("pub fn copy_fixture() {}" + [Environment]::NewLine)
    Write-Utf8NoBom -Path (Join-Path $testSourceDir "copying.rs") -Text ("#[test]" + [Environment]::NewLine + "fn copy_fixture() {}" + [Environment]::NewLine)
    Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE-MIT") -Text ("MIT License" + [Environment]::NewLine + "Permission is hereby granted, free of charge." + [Environment]::NewLine)

    $archivePath = Join-Path $cache "$packageRoot.crate"
    & $tarCommand.Source -czf $archivePath -C $sourceRoot $packageRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create drm-fourcc 2.2.0 archive fixture." }
    $checksum = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    Write-Utf8NoBom -Path $liveLock -Text "# No drm-fourcc 2.2.0 row exists in livekit-windows."
    Write-Utf8NoBom -Path $slintLock -Text (New-LockRecord -Checksum $checksum -Version "2.2.0")

    & $exporter -LiveKitCargoLockPath $liveLock -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "drm-fourcc 2.2.0 archive exporter returned a non-zero exit code." }

    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "drm-fourcc-2.2.0-crate-archives.csv"))
    if ($archiveRows.Count -ne 1) { throw "Expected one unique drm-fourcc 2.2.0 archive row; found $($archiveRows.Count)." }
    $row = $archiveRows[0]
    if ($row.Package -cne "drm-fourcc" -or $row.Version -cne $version -or
        $row.Projects -cne "slint-tokio" -or $row.ProjectLockfileCount -ne "1" -or
        $row.CargoLockChecksumSha256 -cne $checksum -or $row.ArchiveSha256 -cne $checksum -or
        $row.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $row.NormalizedManifestLicense -cne "MIT" -or $row.ExpectedLicenseExpression -cne "MIT" -or
        $row.CandidateLicenseNoticeFileCount -ne "1" -or $row.CandidatePaths -cne "LICENSE-MIT" -or
        $row.NativeBuildSignal -cne "YES_P0_17_SIGNAL_RECORDED" -or
        $row.BuildScriptPresent -cne "True" -or
        $row.ManifestIdentityStatus -cne "MATCH" -or
        $row.SourceRepository -cne "dzfranklin/drm-fourcc-rs" -or
        $row.VcsCommit -cne $commit -or $row.VcsPathInRepository -cne "") {
        throw "drm-fourcc 2.2.0 archive identity, direct MIT license and package include allowlist, VCS or single-project mapping mismatch."
    }

    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "drm-fourcc-2.2.0-project-lock-crosswalk.csv"))
    $projects = @($crosswalk | Select-Object -ExpandProperty Project -Unique | Sort-Object)
    if ($crosswalk.Count -ne 1 -or ($projects -join ";") -ne "slint-tokio" -or
        @($crosswalk | Where-Object { $_.Package -ne "drm-fourcc" -or $_.Version -ne $version -or
            $_.CargoLockChecksumSha256 -ne $checksum -or $_.LicenseExpression -ne "MIT" }).Count -ne 0) {
        throw "drm-fourcc 2.2.0 crosswalk does not reconcile the single Slint package row."
    }

    $evidence = @(Import-Csv -LiteralPath (Join-Path $output "drm-fourcc-2.2.0-crate-evidence-files.csv"))
    if (@($evidence | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "BUILD_SCRIPT_IN_PUBLISHED_ARCHIVE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "LICENSE_OR_NOTICE_FILE").Count -ne 1 -or
        @($evidence | Where-Object { $_.EvidenceType -eq "LICENSE_OR_NOTICE_FILE" -and $_.RelativePath -eq "LICENSE-MIT" }).Count -ne 1 -or
        @($evidence | Where-Object { $_.RelativePath -match '(^|/)copying\.rs$' }).Count -ne 0) {
        throw "Expected one synthetic LICENSE candidate and no false-positive Rust copying.rs source candidates."
    }

    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "drm-fourcc-2.2.0-crate-evidence-sha256.csv"))
    foreach ($item in $manifestRows) {
        $path = Join-Path $output $item.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $item.Sha256.ToLowerInvariant() -or
            (Get-Item -LiteralPath $path).Length -ne [int64]$item.SizeBytes) {
            throw "drm-fourcc 2.2.0 archive manifest hash/size mismatch: $path"
        }
    }

    Write-Utf8NoBom -Path $badSlintLock -Text (New-LockRecord -Checksum ("0" * 64) -Version "2.2.0")
    Invoke-ExpectedFailure -Description "a mismatched Slint checksum while the LiveKit lockfile has no drm-fourcc 2.2.0 row" -Action {
        & $exporter -LiveKitCargoLockPath $liveLock -SlintCargoLockPath $badSlintLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "negative-output")
    }
    Write-Host "[PASS] One exact drm-fourcc 2.2.0 archive matches the slint-tokio Cargo.lock row."
    Write-Host "[PASS] The single Slint project crosswalk row matches the archive SHA-256 and direct MIT declaration."
    Write-Host "[PASS] Synthetic LICENSE-MIT is detected while src/copying.rs implementation/test files are not false positives."
    Write-Host "[PASS] Native-build signal remains YES and the synthetic crate carries build.rs."
    Write-Host "[PASS] Compact archive manifest sizes and SHA-256 hashes match."
    Write-Host "[PASS] Negative fixture rejects a mismatched Slint checksum and ignores the LiveKit lockfile with no 2.2.0 row."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

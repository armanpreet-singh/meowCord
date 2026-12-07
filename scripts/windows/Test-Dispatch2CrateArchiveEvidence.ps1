[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-Dispatch2CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "dispatch2 archive exporter not found: $exporter"
}
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) {
    throw "tar.exe is required for the dispatch2 archive fixture."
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
name = "dispatch2"
version = "0.3.1"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}

function Invoke-ExpectedFailure {
    param([scriptblock]$Action, [string]$Description)
    $failed = $false
    try {
        & $Action
    }
    catch {
        $failed = $true
    }
    if (-not $failed) {
        throw "Negative fixture did not reject $Description."
    }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-dispatch2-crate-test-" + [guid]::NewGuid().ToString("N"))
$cache = Join-Path $temp "registry-cache"
$sourceRoot = Join-Path $temp "source"
$output = Join-Path $temp "output"
$negativeOutput = Join-Path $temp "negative-output"
$liveKitLock = Join-Path $temp "livekit-Cargo.lock"
$slintLock = Join-Path $temp "slint-Cargo.lock"
$badSlintLock = Join-Path $temp "slint-Cargo-negative.lock"
New-Item -ItemType Directory -Path $cache -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

try {
    $version = "0.3.1"
    $commit = "8852b424193ca41602281b3d7540d7c8ed51e49a"
    $packageRoot = "dispatch2-$version"
    $packageDir = Join-Path $sourceRoot $packageRoot
    New-Item -ItemType Directory -Path $packageDir -Force | Out-Null

    $manifest = @(
        "[package]",
        'name = "dispatch2"',
        'version = "0.3.1"',
        'license = "Zlib OR Apache-2.0 OR MIT"',
        'repository = "https://github.com/madsmtm/objc2"'
    ) -join [Environment]::NewLine
    Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)

    $vcs = [ordered]@{
        git = [ordered]@{ sha1 = $commit }
        path_in_vcs = "crates/dispatch2"
    } | ConvertTo-Json -Depth 4
    Write-Utf8NoBom -Path (Join-Path $packageDir ".cargo_vcs_info.json") -Text ($vcs + [Environment]::NewLine)

    $archivePath = Join-Path $cache "$packageRoot.crate"
    & $tarCommand.Source -czf $archivePath -C $sourceRoot $packageRoot | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Could not create dispatch2 archive fixture."
    }
    $checksum = Get-Sha256 -Path $archivePath

    Write-Utf8NoBom -Path $liveKitLock -Text (New-LockRecord -Checksum $checksum)
    Write-Utf8NoBom -Path $slintLock -Text (New-LockRecord -Checksum $checksum)

    & $exporter -LiveKitCargoLockPath $liveKitLock -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) {
        throw "dispatch2 archive exporter returned a non-zero exit code."
    }

    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "dispatch2-crate-archives.csv"))
    if ($archiveRows.Count -ne 1) {
        throw "Expected one unique dispatch2 archive row; found $($archiveRows.Count)."
    }
    $row = $archiveRows[0]
    if ($row.Package -cne "dispatch2" -or $row.Version -cne $version -or
        $row.Projects -cne "livekit-windows;slint-tokio" -or $row.ProjectLockfileCount -ne "2" -or
        $row.CargoLockChecksumSha256 -cne $checksum -or $row.ArchiveSha256 -cne $checksum -or
        $row.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $row.NormalizedManifestLicense -cne "Zlib OR Apache-2.0 OR MIT" -or
        $row.ExpectedLicenseExpression -cne "Zlib OR Apache-2.0 OR MIT" -or
        $row.ManifestIdentityStatus -cne "MATCH" -or
        $row.SourceRepository -cne "madsmtm/objc2" -or
        $row.VcsCommit -cne $commit -or $row.VcsPathInRepository -cne "crates/dispatch2") {
        throw "dispatch2 0.3.1 archive identity, license, VCS or shared lockfile mapping mismatch."
    }

    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "dispatch2-project-lock-crosswalk.csv"))
    if ($crosswalk.Count -ne 2) {
        throw "Expected two dispatch2 project/package lockfile crosswalk rows."
    }
    if (@($crosswalk | Where-Object { $_.Package -ne "dispatch2" -or $_.Version -ne "0.3.1" -or $_.CargoLockChecksumSha256 -ne $checksum }).Count -gt 0) {
        throw "dispatch2 crosswalk contains an unexpected package, version or checksum."
    }
    $projects = @($crosswalk | ForEach-Object Project | Sort-Object)
    if (($projects -join ";") -cne "livekit-windows;slint-tokio") {
        throw "dispatch2 project rows do not cover both PoCs."
    }

    $evidence = @(Import-Csv -LiteralPath (Join-Path $output "dispatch2-crate-evidence-files.csv"))
    if (@($evidence | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 1) {
        throw "Expected one retained dispatch2 archive and one Cargo VCS provenance record."
    }

    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "dispatch2-crate-evidence-sha256.csv"))
    foreach ($item in $manifestRows) {
        $path = Join-Path $output $item.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $item.Sha256.ToLowerInvariant() -or
            (Get-Item -LiteralPath $path).Length -ne [int64]$item.SizeBytes) {
            throw "dispatch2 archive manifest hash/size mismatch: $path"
        }
    }

    $badChecksum = "0" * 64
    Write-Utf8NoBom -Path $badSlintLock -Text (New-LockRecord -Checksum $badChecksum)
    Invoke-ExpectedFailure -Description "different dispatch2 0.3.1 checksums across the two Cargo.lock files" -Action {
        & $exporter -LiveKitCargoLockPath $liveKitLock -SlintCargoLockPath $badSlintLock -RegistryCacheRoot $cache -OutputDirectory $negativeOutput
    }

    Write-Host "[PASS] Captured the synthetic dispatch2 0.3.1 archive matching both Cargo.lock rows."
    Write-Host "[PASS] Reconciled the single archive against both PoC lockfiles."
    Write-Host "[PASS] Preserved the complete Zlib OR Apache-2.0 OR MIT expression."
    Write-Host "[PASS] Retained archive-derived commit and crates/dispatch2 source path."
    Write-Host "[PASS] Rejected an inconsistent duplicate-version Cargo.lock checksum."
}
finally {
    if (Test-Path -LiteralPath $temp) {
        Remove-Item -LiteralPath $temp -Recurse -Force
    }
}

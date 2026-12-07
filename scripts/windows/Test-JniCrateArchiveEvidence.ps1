[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-JniCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "JNI crate archive exporter not found: $exporter" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required for the JNI archive fixture." }

$packages = @(
    [pscustomobject]@{ Name="jni"; Version="0.22.4" },
    [pscustomobject]@{ Name="jni-macros"; Version="0.22.4" },
    [pscustomobject]@{ Name="jni-sys-macros"; Version="0.4.1" }
)
function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-LockRecord {
    param([string]$Name, [string]$Version, [string]$Checksum)
    return @"
[[package]]
name = "$Name"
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

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-jni-crate-test-" + [guid]::NewGuid().ToString("N"))
$cache = Join-Path $temp "registry-cache"
$sourceRoot = Join-Path $temp "source"
$output = Join-Path $temp "output"
$negativeOutput = Join-Path $temp "negative-output"
$livekitLock = Join-Path $temp "livekit-Cargo.lock"
$slintLock = Join-Path $temp "slint-Cargo.lock"
$badLivekitLock = Join-Path $temp "livekit-negative-Cargo.lock"
New-Item -ItemType Directory -Path $cache -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

try {
    $checksums = @{}
    foreach ($package in $packages) {
        $root = "$($package.Name)-$($package.Version)"
        $packageDir = Join-Path $sourceRoot $root
        New-Item -ItemType Directory -Path $packageDir -Force | Out-Null
        $manifest = @(
            "[package]",
            ('name = "{0}"' -f $package.Name),
            ('version = "{0}"' -f $package.Version),
            'license = "MIT OR Apache-2.0"'
        ) -join [Environment]::NewLine
        Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)
        Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml.orig") -Text ($manifest + [Environment]::NewLine)
        if ($package.Name -eq "jni") {
            Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE-MIT") -Text ("fixture license candidate" + [Environment]::NewLine)
        }
        $archivePath = Join-Path $cache "$root.crate"
        & $tarCommand.Source -czf $archivePath -C $sourceRoot $root | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Could not create fixture archive for $root." }
        $checksums[$package.Name] = Get-Sha256 -Path $archivePath
    }

    $slintText = (New-LockRecord -Name "jni" -Version "0.22.4" -Checksum $checksums["jni"]) +
        (New-LockRecord -Name "jni-macros" -Version "0.22.4" -Checksum $checksums["jni-macros"]) +
        (New-LockRecord -Name "jni-sys-macros" -Version "0.4.1" -Checksum $checksums["jni-sys-macros"])
    $livekitText = New-LockRecord -Name "jni-sys-macros" -Version "0.4.1" -Checksum $checksums["jni-sys-macros"]
    Write-Utf8NoBom -Path $slintLock -Text $slintText
    Write-Utf8NoBom -Path $livekitLock -Text $livekitText

    & $exporter -LiveKitCargoLockPath $livekitLock -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "JNI archive exporter returned non-zero exit code." }

    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "jni-crate-archives.csv"))
    if ($archiveRows.Count -ne 3) { throw "Expected three unique JNI archive rows; found $($archiveRows.Count)." }
    foreach ($row in $archiveRows) {
        if ($row.ArchiveChecksumMatchesCargoLock -ne "True" -or $row.ManifestIdentityStatus -ne "MATCH" -or $row.NormalizedManifestLicense -ne "MIT OR Apache-2.0") {
            throw "JNI archive identity/checksum/license mismatch for $($row.Package) $($row.Version)."
        }
    }
    $lockRows = @(Import-Csv -LiteralPath (Join-Path $output "jni-crate-lockfile-records.csv"))
    if ($lockRows.Count -ne 4) { throw "Expected four project/package lock records including the repeated JNI sys macros row; found $($lockRows.Count)." }
    $shared = @($lockRows | Where-Object { $_.Package -eq "jni-sys-macros" })
    if ($shared.Count -ne 2 -or $shared[0].CargoLockChecksumSha256 -ne $shared[1].CargoLockChecksumSha256) {
        throw "The repeated jni-sys-macros lock records were not reconciled to the same checksum."
    }
    $evidenceRows = @(Import-Csv -LiteralPath (Join-Path $output "jni-crate-evidence-files.csv"))
    if (@($evidenceRows | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 3) {
        throw "Expected three retained original .crate archive files."
    }
    if (@($evidenceRows | Where-Object { $_.Package -eq "jni" -and $_.EvidenceType -eq "LICENSE_OR_NOTICE_FILE" }).Count -ne 1) {
        throw "The positive license-candidate fixture was not retained."
    }
    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "jni-crate-evidence-sha256.csv"))
    if ($manifestRows.Count -lt $evidenceRows.Count) { throw "JNI compact hash manifest is missing captured evidence files." }
    foreach ($row in $manifestRows) {
        $file = Join-Path $output $row.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "JNI manifest path does not exist: $file" }
        if ((Get-Item -LiteralPath $file).Length -ne [int64]$row.SizeBytes -or (Get-Sha256 -Path $file) -ne $row.Sha256) {
            throw "JNI fixture manifest hash/size mismatch: $file"
        }
    }

    $badLivekitText = New-LockRecord -Name "jni-sys-macros" -Version "0.4.1" -Checksum ("0" * 64)
    Write-Utf8NoBom -Path $badLivekitLock -Text $badLivekitText
    Invoke-ExpectedFailure -Description "disagreeing Cargo.lock checksums for the shared jni-sys-macros crate" -Action {
        & $exporter -LiveKitCargoLockPath $badLivekitLock -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $negativeOutput
    }

    Write-Host "[PASS] Captured three synthetic JNI archives and verified all four project/package lock records."
    Write-Host "[PASS] Verified the shared JNI sys macros checksum, archive hashes, normalized manifests and candidate-file capture."
    Write-Host "[PASS] Rejected conflicting lockfile checksums for the same package/version."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

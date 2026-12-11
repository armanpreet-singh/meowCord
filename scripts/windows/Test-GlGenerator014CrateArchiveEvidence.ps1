[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-GlGenerator014CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "gl_generator archive exporter is missing." }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required for the gl_generator archive fixture." }

function Write-Utf8NoBom([string]$Path, [string]$Text) {
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function New-LockRecord([string]$Checksum, [string]$Project = "slint-tokio", [string]$Version = "0.14.0") {
    return @"
[[package]]
name = "gl_generator"
version = "$Version"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Invoke-ExpectedFailure([scriptblock]$Action, [string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-gl-generator-0.14.0-crate-test-" + [guid]::NewGuid().ToString("N"))
$cache = Join-Path $temp "registry-cache"
$sourceRoot = Join-Path $temp "source"
$output = Join-Path $temp "output"
$liveLock = Join-Path $temp "livekit-Cargo.lock"
$slintLock = Join-Path $temp "slint-Cargo.lock"
$badLock = Join-Path $temp "slint-negative-Cargo.lock"
New-Item -ItemType Directory -Path $cache -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

try {
    $packageRoot = "gl_generator-0.14.0"
    $packageDir = Join-Path $sourceRoot $packageRoot
    New-Item -ItemType Directory -Path $packageDir -Force | Out-Null
    $manifest = @(
        "[package]",
        'name = "gl_generator"',
        'version = "0.14.0"',
        'license = "Apache-2.0"',
        'repository = "https://github.com/brendanzab/gl-rs/"',
        'readme = "README.md"'
    ) -join [Environment]::NewLine
    Write-Utf8NoBom (Join-Path $packageDir "Cargo.toml") ($manifest + [Environment]::NewLine)
    Write-Utf8NoBom (Join-Path $packageDir "README.md") "# gl_generator fixture"
    Write-Utf8NoBom (Join-Path $packageDir "lib.rs") "// fixture"
    Write-Utf8NoBom (Join-Path $packageDir "LICENSE-APACHE") "Apache License Version 2.0"
    $vcs = [ordered]@{
        git = [ordered]@{ sha1 = "ea503e8d5fb6d73c6030e6191ce738cd3bf3433e" }
    } | ConvertTo-Json -Depth 4
    Write-Utf8NoBom (Join-Path $packageDir ".cargo_vcs_info.json") ($vcs + [Environment]::NewLine)

    $archivePath = Join-Path $cache "$packageRoot.crate"
    & $tarCommand.Source -czf $archivePath -C $sourceRoot $packageRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create gl_generator 0.14.0 fixture archive." }
    $checksum = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    Write-Utf8NoBom $liveLock "# No gl_generator 0.14.0 row exists in LiveKit."
    Write-Utf8NoBom $slintLock (New-LockRecord $checksum)

    & $exporter -LiveKitCargoLockPath $liveLock -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "gl_generator archive exporter returned a non-zero exit code." }

    $archiveRows = @(Import-Csv (Join-Path $output "gl-generator-0.14.0-crate-archives.csv"))
    if ($archiveRows.Count -ne 1) { throw "Expected one gl_generator archive row." }
    $row = $archiveRows[0]
    if ($row.Package -cne "gl_generator" -or $row.Version -cne "0.14.0" -or
        $row.Project -cne "slint-tokio" -or $row.CargoLockChecksumSha256 -cne $checksum -or
        $row.ArchiveSha256 -cne $checksum -or $row.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $row.NormalizedManifestLicense -cne "Apache-2.0" -or
        $row.SourceRepository -cne "rust-windowing/gl-rs" -or
        $row.VcsCommit -cne "ea503e8d5fb6d73c6030e6191ce738cd3bf3433e" -or
        $row.VcsPathInRepository -cne "" -or $row.VcsPathMetadataStatus -cne "NOT_RECORDED" -or
        $row.UpstreamPackagePath -cne "gl_generator" -or
        $row.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED" -or
        $row.BuildScriptPresent -cne "False" -or $row.CandidateLicenseNoticeFileCount -ne "1" -or
        $row.CandidatePaths -cne "LICENSE-APACHE") {
        throw "gl_generator archive identity, VCS subdirectory, Apache metadata, no-build signal or license scan mismatch."
    }
    $crosswalk = @(Import-Csv (Join-Path $output "gl-generator-0.14.0-project-lock-crosswalk.csv"))
    if ($crosswalk.Count -ne 1 -or $crosswalk[0].Project -cne "slint-tokio" -or
        $crosswalk[0].Package -cne "gl_generator" -or $crosswalk[0].VcsPathInRepository -cne "" -or
        $crosswalk[0].VcsPathMetadataStatus -cne "NOT_RECORDED" -or $crosswalk[0].UpstreamPackagePath -cne "gl_generator") {
        throw "gl_generator project/lockfile crosswalk mismatch."
    }
    $evidence = @(Import-Csv (Join-Path $output "gl-generator-0.14.0-crate-evidence-files.csv"))
    if (@($evidence | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 1 -or
        @($evidence | Where-Object { $_.EvidenceType -eq "PACKAGE_VCS_PROVENANCE" -and $_.RelativePath -eq "gl_generator-0.14.0/vcs-provenance/cargo-vcs-info.json" }).Count -ne 1 -or
        @($evidence | Where-Object EvidenceType -eq "LICENSE_OR_NOTICE_FILE").Count -ne 1) {
        throw "Expected one archive, visible VCS provenance record and synthetic Apache license candidate."
    }
    $manifestRows = @(Import-Csv (Join-Path $output "gl-generator-0.14.0-crate-evidence-sha256.csv"))
    foreach ($item in $manifestRows) {
        $path = Join-Path $output $item.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -cne $item.Sha256.ToLowerInvariant() -or
            (Get-Item -LiteralPath $path).Length -ne [int64]$item.SizeBytes) {
            throw "gl_generator archive manifest size/hash mismatch: $path"
        }
    }

    $emptyVcs = [ordered]@{
        git = [ordered]@{ sha1 = "ea503e8d5fb6d73c6030e6191ce738cd3bf3433e" }
        path_in_vcs = ""
    } | ConvertTo-Json -Depth 4
    Write-Utf8NoBom (Join-Path $packageDir ".cargo_vcs_info.json") ($emptyVcs + [Environment]::NewLine)
    $emptyCache = Join-Path $temp "empty-path-cache"
    New-Item -ItemType Directory -Path $emptyCache -Force | Out-Null
    $emptyArchive = Join-Path $emptyCache "$packageRoot.crate"
    & $tarCommand.Source -czf $emptyArchive -C $sourceRoot $packageRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create empty-path VCS metadata fixture." }
    $emptyChecksum = (Get-FileHash -LiteralPath $emptyArchive -Algorithm SHA256).Hash.ToLowerInvariant()
    $emptyLock = Join-Path $temp "empty-path.lock"
    Write-Utf8NoBom $emptyLock (New-LockRecord $emptyChecksum)
    $emptyOutput = Join-Path $temp "empty-path-output"
    & $exporter -LiveKitCargoLockPath $liveLock -SlintCargoLockPath $emptyLock -RegistryCacheRoot $emptyCache -OutputDirectory $emptyOutput
    if ($LASTEXITCODE -ne 0) { throw "gl_generator exporter should accept an empty path_in_vcs value." }
    $emptyRow = @(Import-Csv (Join-Path $emptyOutput "gl-generator-0.14.0-crate-archives.csv"))[0]
    if ($emptyRow.VcsPathInRepository -cne "" -or $emptyRow.VcsPathMetadataStatus -cne "EMPTY" -or $emptyRow.UpstreamPackagePath -cne "gl_generator") {
        throw "Empty path_in_vcs metadata was not preserved distinctly from an omitted property."
    }

    $wrongVcs = [ordered]@{
        git = [ordered]@{ sha1 = "ea503e8d5fb6d73c6030e6191ce738cd3bf3433e" }
        path_in_vcs = "unexpected_subdirectory"
    } | ConvertTo-Json -Depth 4
    Write-Utf8NoBom (Join-Path $packageDir ".cargo_vcs_info.json") ($wrongVcs + [Environment]::NewLine)
    $wrongCache = Join-Path $temp "wrong-path-cache"
    New-Item -ItemType Directory -Path $wrongCache -Force | Out-Null
    $wrongArchive = Join-Path $wrongCache "$packageRoot.crate"
    & $tarCommand.Source -czf $wrongArchive -C $sourceRoot $packageRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create wrong-path VCS metadata fixture." }
    $wrongPathChecksum = (Get-FileHash -LiteralPath $wrongArchive -Algorithm SHA256).Hash.ToLowerInvariant()
    $wrongPathLock = Join-Path $temp "wrong-path.lock"
    Write-Utf8NoBom $wrongPathLock (New-LockRecord $wrongPathChecksum)
    Invoke-ExpectedFailure -Description "a non-empty path_in_vcs value that conflicts with the pinned upstream package path" -Action {
        & $exporter -LiveKitCargoLockPath $liveLock -SlintCargoLockPath $wrongPathLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-path-output")
    }

    Write-Utf8NoBom $badLock (New-LockRecord ("0" * 64))
    Invoke-ExpectedFailure -Description "a Cargo.lock checksum mismatch" -Action {
        & $exporter -LiveKitCargoLockPath $liveLock -SlintCargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "negative-output")
    }
    $wrongVersionLock = Join-Path $temp "wrong-version.lock"
    Write-Utf8NoBom $wrongVersionLock (New-LockRecord $checksum "slint-tokio" "0.13.0")
    Invoke-ExpectedFailure -Description "a version other than 0.14.0" -Action {
        & $exporter -LiveKitCargoLockPath $liveLock -SlintCargoLockPath $wrongVersionLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "wrong-version-output")
    }

    Write-Host "[PASS] Exact gl_generator 0.14.0 fixture archive matches the single Slint lock row."
    Write-Host "[PASS] Cargo VCS commit is verified when path_in_vcs is omitted or explicitly empty."
    Write-Host "[PASS] A non-empty conflicting path_in_vcs value is rejected."
    Write-Host "[PASS] The gl_generator workspace subdirectory is carried as an independently pinned upstream source path."
    Write-Host "[PASS] Apache-2.0 metadata and synthetic LICENSE-APACHE candidate are detected."
    Write-Host "[PASS] No build.rs preserves the P0.17 NO native-build signal."
    Write-Host "[PASS] Negative fixtures reject checksum and version mismatches."
    Write-Host "[PASS] Compact archive evidence manifest size and SHA-256 values match."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

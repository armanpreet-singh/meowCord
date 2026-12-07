[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-RefiCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "r-efi archive exporter not found: $exporter" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required for the r-efi archive fixture." }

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

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-r-efi-crate-test-" + [guid]::NewGuid().ToString("N"))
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
    $versions = @(
        [pscustomobject]@{ Version="5.3.0"; Commit=("5" * 40); AuthorsMarker="v5 release fixture" },
        [pscustomobject]@{ Version="6.0.0"; Commit=("6" * 40); AuthorsMarker="v6 release fixture" }
    )
    $checksums = @{}
    foreach ($version in $versions) {
        $root = "r-efi-$($version.Version)"
        $packageDir = Join-Path $sourceRoot $root
        New-Item -ItemType Directory -Path $packageDir -Force | Out-Null
        $manifest = @(
            "[package]",
            'name = "r-efi"',
            ('version = "{0}"' -f $version.Version),
            'license = "MIT OR Apache-2.0 OR LGPL-2.1-or-later"',
            'repository = "https://github.com/r-efi/r-efi"'
        ) -join [Environment]::NewLine
        Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)
        $vcs = [ordered]@{ git=[ordered]@{sha1=$version.Commit}; path_in_vcs="" } | ConvertTo-Json -Depth 4
        Write-Utf8NoBom -Path (Join-Path $packageDir ".cargo_vcs_info.json") -Text ($vcs + [Environment]::NewLine)
        $authors = @(
            "LICENSE:",
            "This project is triple-licensed under the MIT License, the Apache License, Version 2.0, and the GNU Lesser General Public License, Version 2.1+.",
            "",
            "AUTHORS-MIT:",
            "MIT permission text fixture",
            "",
            "AUTHORS-ASL:",
            "Apache license text fixture",
            "",
            "AUTHORS-LGPL:",
            "GNU Lesser General Public License, Version 2.1+ text fixture",
            "",
            $version.AuthorsMarker
        ) -join [Environment]::NewLine
        Write-Utf8NoBom -Path (Join-Path $packageDir "AUTHORS") -Text ($authors + [Environment]::NewLine)

        $archivePath = Join-Path $cache "$root.crate"
        & $tarCommand.Source -czf $archivePath -C $sourceRoot $root | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Could not create fixture archive for $root." }
        $checksums[$version.Version] = Get-Sha256 -Path $archivePath
    }

    $liveKitText = (New-LockRecord -Name "r-efi" -Version "5.3.0" -Checksum $checksums["5.3.0"]) +
        (New-LockRecord -Name "r-efi" -Version "6.0.0" -Checksum $checksums["6.0.0"])
    $slintText = New-LockRecord -Name "r-efi" -Version "6.0.0" -Checksum $checksums["6.0.0"]
    Write-Utf8NoBom -Path $liveKitLock -Text $liveKitText
    Write-Utf8NoBom -Path $slintLock -Text $slintText

    & $exporter -LiveKitCargoLockPath $liveKitLock -SlintCargoLockPath $slintLock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "r-efi archive exporter returned non-zero exit code." }

    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "r-efi-crate-archives.csv"))
    if ($archiveRows.Count -ne 2) { throw "Expected two unique r-efi archive rows; found $($archiveRows.Count)." }
    $five = @($archiveRows | Where-Object Version -eq "5.3.0")
    $six = @($archiveRows | Where-Object Version -eq "6.0.0")
    if ($five.Count -ne 1 -or $five[0].Projects -ne "livekit-windows") { throw "r-efi 5.3.0 project mapping is incorrect." }
    if ($six.Count -ne 1 -or $six[0].Projects -ne "livekit-windows;slint-tokio" -or $six[0].ProjectLockfileCount -ne "2") {
        throw "Shared r-efi 6.0.0 project mapping is incorrect."
    }
    foreach ($row in $archiveRows) {
        if ($row.ArchiveChecksumMatchesCargoLock -ne "True" -or $row.ManifestIdentityStatus -ne "MATCH" -or $row.NormalizedManifestLicense -ne "MIT OR Apache-2.0 OR LGPL-2.1-or-later") {
            throw "r-efi archive identity/checksum/full-license mismatch for version $($row.Version)."
        }
        if ($row.SourceRepository -ne "r-efi/r-efi" -or $row.VcsCommit -notmatch '^[0-9a-f]{40}$') {
            throw "r-efi repository or VCS provenance mismatch for version $($row.Version)."
        }
    }
    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "r-efi-project-lock-crosswalk.csv"))
    if ($crosswalk.Count -ne 3) { throw "Expected three project/package lockfile crosswalk rows." }
    $evidence = @(Import-Csv -LiteralPath (Join-Path $output "r-efi-crate-evidence-files.csv"))
    if (@($evidence | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 2) { throw "Expected two original r-efi crate archives." }
    if (@($evidence | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 2) { throw "Expected two retained Cargo VCS records." }
    if (@($evidence | Where-Object EvidenceType -eq "LICENSE_OR_NOTICE_FILE").Count -ne 2) { throw "Expected the two published AUTHORS license evidence files." }

    $manifest = @(Import-Csv -LiteralPath (Join-Path $output "r-efi-crate-evidence-sha256.csv"))
    foreach ($item in $manifest) {
        $path = Join-Path $output $item.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -ne $item.Sha256.ToLowerInvariant() -or (Get-Item -LiteralPath $path).Length -ne [int64]$item.SizeBytes) {
            throw "r-efi compact archive manifest mismatch: $path"
        }
    }

    $badSlintText = New-LockRecord -Name "r-efi" -Version "6.0.0" -Checksum ("0" * 64)
    Write-Utf8NoBom -Path $badSlintLock -Text $badSlintText
    Invoke-ExpectedFailure -Description "different checksums for the same r-efi 6.0.0 crate across Cargo.lock files" -Action {
        & $exporter -LiveKitCargoLockPath $liveKitLock -SlintCargoLockPath $badSlintLock -RegistryCacheRoot $cache -OutputDirectory $negativeOutput
    }

    Write-Host "[PASS] Captured two synthetic r-efi archives matching the exact Cargo.lock checksums."
    Write-Host "[PASS] Reconciled three lockfile rows into two unique package/version archives."
    Write-Host "[PASS] Preserved the complete MIT OR Apache-2.0 OR LGPL-2.1-or-later expression."
    Write-Host "[PASS] Rejected inconsistent duplicate-version lockfile checksums."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

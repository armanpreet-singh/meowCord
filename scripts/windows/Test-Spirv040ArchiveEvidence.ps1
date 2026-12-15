[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-Spirv040ArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "spirv archive exporter is missing." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for the spirv archive fixture." }

function Write-Utf8([string]$Path, [string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "spirv"
version = "0.4.0+sdk-1.4.341.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Invoke-ExpectedFailure([scriptblock]$Action, [string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-spirv-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $source = Join-Path $temp "source"
    $cache = Join-Path $temp "cache"
    $output = Join-Path $temp "output"
    $lock = Join-Path $temp "Cargo.lock"
    $badLock = Join-Path $temp "bad-Cargo.lock"
    $root = Join-Path $source "spirv-0.4.0+sdk-1.4.341.0"
    $manifest = @(
        "[package]",
        'name = "spirv"',
        'version = "0.4.0+sdk-1.4.341.0"',
        'repository = "https://github.com/gfx-rs/rspirv"',
        'license = "Apache-2.0"',
        'readme = "README.md"',
        "",
        "[lib]",
        'path = "lib.rs"',
        "",
        "[dependencies]",
        'bitflags = "2.0"',
        ""
    ) -join [Environment]::NewLine
    Write-Utf8 (Join-Path $root "Cargo.toml") ($manifest + [Environment]::NewLine)
    Write-Utf8 (Join-Path $root "Cargo.toml.orig") ($manifest + [Environment]::NewLine)
    Write-Utf8 (Join-Path $root ".cargo_vcs_info.json") ((@{ git = @{ sha1 = "8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4" }; path_in_vcs = "spirv" } | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    Write-Utf8 (Join-Path $root "lib.rs") ("#![no_std]" + [Environment]::NewLine + "pub fn fixture() {}")
    Write-Utf8 (Join-Path $root "autogen_spirv.rs") "// generated fixture"
    Write-Utf8 (Join-Path $root "README.md") "SPIR-V header definitions fixture"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $archive = Join-Path $cache "spirv-0.4.0+sdk-1.4.341.0.crate"
    & $tar.Source -czf $archive -C $source "spirv-0.4.0+sdk-1.4.341.0" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create spirv archive fixture." }
    $checksum = Get-Sha256 $archive
    Write-Utf8 $lock (New-Lock $checksum)
    & $exporter -SlintCargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output -ExpectedArchiveChecksumForFixture $checksum
    if ($LASTEXITCODE -ne 0) { throw "Positive spirv archive capture fixture failed." }
    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "spirv-0.4.0-crate-archives.csv"))
    $packageRows = @(Import-Csv -LiteralPath (Join-Path $output "spirv-0.4.0-package-files.csv"))
    if ($archiveRows.Count -ne 1 -or $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
        $archiveRows[0].VcsCommit -cne "8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4" -or
        $archiveRows[0].VcsPathInRepository -cne "spirv" -or
        @($packageRows | Where-Object ArchiveRelativePath -ceq "autogen_spirv.rs").Count -ne 1) {
        throw "Positive spirv archive fixture did not preserve checksum, VCS and generated-source evidence."
    }
    Write-Utf8 $badLock (New-Lock ("0" * 64))
    Invoke-ExpectedFailure {
        & $exporter -SlintCargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-output") -ExpectedArchiveChecksumForFixture $checksum
    } "a Cargo.lock checksum mismatch"
    Write-Host "[PASS] spirv positive archive capture preserves package, checksum, VCS and generated-source identity."
    Write-Host "[PASS] spirv negative fixture rejects a mismatched Cargo.lock checksum."
}
finally {
    if (Test-Path -LiteralPath $temp -PathType Container) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-ObjcSysCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "objc-sys 0.3.5 archive exporter is missing." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for the objc-sys archive fixture." }
function Write-Utf8([string]$Path, [string]$Text) {
    $parent = Split-Path -Parent $Path
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function New-Lock([string]$Checksum) {
    return @"
[[package]]
name = "objc-sys"
version = "0.3.5"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Invoke-ExpectedFailure([scriptblock]$Action, [string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-objc-sys-0.3.5-archive-test-" + [guid]::NewGuid().ToString("N"))
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$liveKitLock = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock"
if (-not (Test-Path -LiteralPath $liveKitLock -PathType Leaf)) { throw "LiveKit Cargo.lock is required for project crosswalk validation." }
$cache = Join-Path $temp "registry-cache"
$source = Join-Path $temp "source"
$output = Join-Path $temp "output"
$lock = Join-Path $temp "slint-Cargo.lock"
$badLock = Join-Path $temp "bad-Cargo.lock"
try {
    $root = Join-Path $source "objc-sys-0.3.5"
    $commit = "4fc083f1c6d6784577e38b0ee8dbd344481e2fd2"
    $manifest = @(
        "[package]",
        'name = "objc-sys"',
        'version = "0.3.5"',
        'license = "MIT"',
        'repository = "https://github.com/madsmtm/objc2"',
        'links = "objc_0_3"',
        'build = "build.rs"',
        "",
        "[features]",
        'unstable-exception = ["cc"]',
        "",
        "[build-dependencies]",
        'cc = { version = "1.0.80", optional = true }'
    ) -join [Environment]::NewLine
    Write-Utf8 (Join-Path $root "Cargo.toml") ($manifest + [Environment]::NewLine)
    Write-Utf8 (Join-Path $root "Cargo.toml.orig") ($manifest + [Environment]::NewLine)
    Write-Utf8 (Join-Path $root ".cargo_vcs_info.json") ((@{git=@{sha1=$commit};path_in_vcs="crates/objc-sys"} | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    Write-Utf8 (Join-Path $root "build.rs") @'
fn main() {
    println!("cargo:rustc-link-lib=dylib=objc");
    println!("cargo:rustc-link-lib=dylib=objfw-rt");
    let mut builder = cc::Build::new();
    builder.file("extern/exception.m");
}
'@
    Write-Utf8 (Join-Path $root "src\lib.rs") "pub fn fixture() {}"
    Write-Utf8 (Join-Path $root "extern\exception.m") "void fixture(void) {}"
    Write-Utf8 (Join-Path $root "README.md") "# objc-sys fixture"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    & $tar.Source -czf (Join-Path $cache "objc-sys-0.3.5.crate") -C $source "objc-sys-0.3.5" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create objc-sys archive fixture." }
    $checksum = Get-Sha256 (Join-Path $cache "objc-sys-0.3.5.crate")
    Write-Utf8 $lock (New-Lock $checksum)
    & $exporter -LiveKitCargoLockPath $liveKitLock -SlintCargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output -ExpectedArchiveChecksumForFixture $checksum
    if ($LASTEXITCODE -ne 0) { throw "Archive exporter returned a non-zero exit code." }
    $rows = @(Import-Csv -LiteralPath (Join-Path $output "objc-sys-0.3.5-crate-archives.csv"))
    if ($rows.Count -ne 1) { throw "Expected one archive output row." }
    $row = $rows[0]
    if ($row.Package -cne "objc-sys" -or $row.Version -cne "0.3.5" -or
        $row.CargoLockChecksumSha256 -cne $checksum -or $row.ArchiveSha256 -cne $checksum -or $row.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $row.LicenseExpression -cne "MIT" -or $row.Links -cne "objc_0_3" -or $row.Build -cne "build.rs" -or
        $row.BuildScriptPresent -cne "True" -or $row.NativeBuildSignalPresent -cne "True" -or
        $row.EmitsObjcDynamicLink -cne "True" -or $row.EmitsObjfwDynamicLink -cne "True" -or
        $row.OptionalCcBuildDependency -cne "True" -or $row.CompilesObjectiveCExceptionSource -cne "True" -or
        $row.CandidateLicenseNoticeFileCount -ne "0" -or $row.VcsCommit -cne $commit -or
        $row.VcsPathInRepository -cne "crates/objc-sys") {
        throw "Positive fixture produced incorrect objc-sys archive, license, VCS or native-build results."
    }
    $files = @(Import-Csv -LiteralPath (Join-Path $output "objc-sys-0.3.5-package-files.csv"))
    if (@($files | Where-Object ArchiveRelativePath -ceq "build.rs").Count -ne 1 -or
        @($files | Where-Object ArchiveRelativePath -ceq "extern/exception.m").Count -ne 1) {
        throw "Positive fixture failed to retain build.rs or extern/exception.m."
    }
    Write-Utf8 $badLock (New-Lock ("0" * 64))
    Invoke-ExpectedFailure -Description "a Cargo.lock checksum that differs from the published archive" -Action {
        & $exporter -LiveKitCargoLockPath $liveKitLock -SlintCargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-output") -ExpectedArchiveChecksumForFixture $checksum
    }
    Write-Host "[PASS] Synthetic objc-sys 0.3.5 archive matches a unique Slint Cargo.lock row."
    Write-Host "[PASS] MIT, links=objc_0_3, build.rs and optional Objective-C compilation facts are retained."
    Write-Host "[PASS] Package-local license/notice candidate count is measured from archive members."
    Write-Host "[PASS] A mismatched Cargo.lock checksum is rejected."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

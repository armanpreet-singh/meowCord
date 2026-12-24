[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-Filetime0230ArchiveEvidence.ps1"
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for filetime fixtures." }
function Write-Utf8([string]$Path,[string]$Text) {
    $parent = Split-Path -Parent $Path
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,[System.Text.UTF8Encoding]::new($false))
}
function Get-Sha256([string]$Path) { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function New-FiletimeArchive([string]$Root,[string]$Cache,[string]$License,[bool]$IncludeApache=$true,[bool]$IncludeMit=$true,[string]$VcsCommit="13bf4e976d2488444a9c0245fe05bf177126cb28",[string]$BuildScriptMode="expected") {
    $package = Join-Path $Root "filetime-0.2.30"
    $manifest = @"
[package]
name = "filetime"
version = "0.2.30"
license = "$License"
repository = "https://github.com/alexcrichton/filetime"
"@
    Write-Utf8 (Join-Path $package "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $package "Cargo.toml.orig") $manifest
    $vcs = @{ git = @{ sha1 = $VcsCommit }; path_in_vcs = "" }
    Write-Utf8 (Join-Path $package ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    if ($IncludeApache) { Write-Utf8 (Join-Path $package "LICENSE-APACHE") "Apache license fixture" }
    if ($IncludeMit) { Write-Utf8 (Join-Path $package "LICENSE-MIT") "MIT license fixture" }
    Write-Utf8 (Join-Path $package "README.md") "filetime fixture readme"
    if ($BuildScriptMode -ceq "expected") {
        $build = @'
use std::env;
use std::process::Command;
fn main() {
    println!("cargo:rerun-if-changed=build.rs");
    if rustc_minor_version().map_or(false, |minor| minor >= 99) {
        println!("cargo:rustc-cfg=rust_199");
    }
}
fn rustc_minor_version() -> Option<u32> {
    let rustc = env::var_os("RUSTC")?;
    let output = Command::new(rustc).arg("--version").output().ok()?;
    let version = String::from_utf8(output.stdout).ok()?;
    let mut pieces = version.split_whitespace().nth(1)?.split('.');
    if pieces.next()? != "1" { return None; }
    pieces.next()?.parse().ok()
}
'@
    } else { $build = 'fn main() { println!("cargo:rustc-link-lib=unsafe_native"); }' }
    Write-Utf8 (Join-Path $package "build.rs") $build
    Write-Utf8 (Join-Path $package "src/lib.rs") "pub fn fixture() {}"
    New-Item -ItemType Directory -Path $Cache -Force | Out-Null
    $archive = Join-Path $Cache "filetime-0.2.30.crate"
    & $tar.Source -czf $archive -C $Root "filetime-0.2.30"
    if ($LASTEXITCODE -ne 0) { throw "filetime fixture archive creation failed." }
    return $archive
}
function New-LockText([string]$Checksum) {
    return @"
[[package]]
name = "filetime"
version = "0.2.30"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Name) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Name." }
}
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-filetime0230-test-" + [guid]::NewGuid().ToString("N"))
try {
    $cache = Join-Path $temp "cache"
    $archive = New-FiletimeArchive (Join-Path $temp "src") $cache "MIT/Apache-2.0"
    $hash = Get-Sha256 $archive
    $lock = Join-Path $temp "Cargo.lock"
    Write-Utf8 $lock (New-LockText $hash)
    $output = Join-Path $temp "out"
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output -ExpectedChecksumForFixture $hash
    if ($LASTEXITCODE -ne 0) { throw "Positive filetime archive fixture failed." }
    $archiveRecord = @(Import-Csv (Join-Path $output "filetime-crate-archive.csv"))
    $lockRecord = @(Import-Csv (Join-Path $output "filetime-lock-verification.csv"))
    $files = @(Import-Csv (Join-Path $output "filetime-package-files.csv"))
    $analysis = @(Import-Csv (Join-Path $output "filetime-build-script-analysis.csv"))
    if ($archiveRecord.Count -ne 1 -or $archiveRecord[0].Package -cne "filetime" -or $archiveRecord[0].Version -cne "0.2.30" -or
        $archiveRecord[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or $archiveRecord[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
        $archiveRecord[0].VcsCommit -cne "13bf4e976d2488444a9c0245fe05bf177126cb28" -or
        $archiveRecord[0].LicenseNoticeCandidateCount -cne "2" -or $archiveRecord[0].LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
        $archiveRecord[0].BuildScriptNativeLinkDirectiveObserved -cne "False" -or
        $lockRecord.Count -ne 1 -or $lockRecord[0].Project -cne "slint-tokio" -or $files.Count -lt 6 -or
        $analysis.Count -ne 1 -or $analysis[0].RustcVersionProbe -cne "True" -or $analysis[0].EmitsCfgRust199 -cne "True") {
        throw "Positive filetime fixture failed package identity, checksum, raw license, VCS, candidate or build-script assertions."
    }
    $badLock = Join-Path $temp "bad-Cargo.lock"
    Write-Utf8 $badLock (New-LockText ("0" * 64))
    Expect-Failure { & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-lock") -ExpectedChecksumForFixture $hash } "Cargo.lock checksum mismatch"
    $wrongCache = Join-Path $temp "wrong-license-cache"
    $wrongArchive = New-FiletimeArchive (Join-Path $temp "wrong-license-src") $wrongCache "MIT OR Apache-2.0"
    $wrongHash = Get-Sha256 $wrongArchive
    $wrongLock = Join-Path $temp "wrong-license-Cargo.lock"
    Write-Utf8 $wrongLock (New-LockText $wrongHash)
    Expect-Failure { & $exporter -CargoLockPath $wrongLock -RegistryCacheRoot $wrongCache -OutputDirectory (Join-Path $temp "wrong-license-out") -ExpectedChecksumForFixture $wrongHash } "rewritten SPDX license expression"
    $missingCache = Join-Path $temp "missing-license-cache"
    $missingArchive = New-FiletimeArchive (Join-Path $temp "missing-license-src") $missingCache "MIT/Apache-2.0" $true $false
    $missingHash = Get-Sha256 $missingArchive
    $missingLock = Join-Path $temp "missing-license-Cargo.lock"
    Write-Utf8 $missingLock (New-LockText $missingHash)
    Expect-Failure { & $exporter -CargoLockPath $missingLock -RegistryCacheRoot $missingCache -OutputDirectory (Join-Path $temp "missing-license-out") -ExpectedChecksumForFixture $missingHash } "missing LICENSE-MIT text"
    $badVcsCache = Join-Path $temp "bad-vcs-cache"
    $badVcsArchive = New-FiletimeArchive (Join-Path $temp "bad-vcs-src") $badVcsCache "MIT/Apache-2.0" $true $true ("0" * 40)
    $badVcsHash = Get-Sha256 $badVcsArchive
    $badVcsLock = Join-Path $temp "bad-vcs-Cargo.lock"
    Write-Utf8 $badVcsLock (New-LockText $badVcsHash)
    Expect-Failure { & $exporter -CargoLockPath $badVcsLock -RegistryCacheRoot $badVcsCache -OutputDirectory (Join-Path $temp "bad-vcs-out") -ExpectedChecksumForFixture $badVcsHash } "Cargo VCS commit drift"
    $nativeCache = Join-Path $temp "native-build-cache"
    $nativeArchive = New-FiletimeArchive (Join-Path $temp "native-build-src") $nativeCache "MIT/Apache-2.0" $true $true "13bf4e976d2488444a9c0245fe05bf177126cb28" "native"
    $nativeHash = Get-Sha256 $nativeArchive
    $nativeLock = Join-Path $temp "native-build-Cargo.lock"
    Write-Utf8 $nativeLock (New-LockText $nativeHash)
    Expect-Failure { & $exporter -CargoLockPath $nativeLock -RegistryCacheRoot $nativeCache -OutputDirectory (Join-Path $temp "native-build-out") -ExpectedChecksumForFixture $nativeHash } "unexpected native link directive in build.rs"
    Write-Host "[PASS] filetime 0.2.30 positive archive fixture captures both LICENSE files, VCS provenance and build.rs."
    Write-Host "[PASS] Negative fixtures reject lock checksum drift, SPDX rewriting, missing license text, VCS drift and native-link directives."
}
finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force } }

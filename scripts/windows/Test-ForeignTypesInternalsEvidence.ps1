[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$archiveExporter = Join-Path $PSScriptRoot "Export-ForeignTypesInternalsArchiveEvidence.ps1"
$sourceExporter = Join-Path $PSScriptRoot "Export-ForeignTypesInternalsSourceEvidence.ps1"
$git = Get-Command git.exe -ErrorAction SilentlyContinue
if ($null -eq $git) { $git = Get-Command git -ErrorAction SilentlyContinue }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $git) { throw "Git is required for P0.104 source fixtures." }
if ($null -eq $tar) { throw "tar.exe is required for P0.104 archive fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-SourceRepository([string]$Root) {
    New-Item -ItemType Directory -Path $Root -Force | Out-Null
    & $git.Source -C $Root init --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize P0.104 source fixture repository." }
    & $git.Source -C $Root config core.autocrlf false
    if ($LASTEXITCODE -ne 0) { throw "Could not disable Git line-ending conversion for P0.104 fixture." }
    & $git.Source -C $Root config user.email "fixture@example.invalid"
    & $git.Source -C $Root config user.name "foreign-types internal fixture"

    Write-Utf8 (Join-Path $Root "Cargo.toml") @"
[workspace]
members = ["foreign-types-macros", "foreign-types-shared"]
resolver = "2"
"@
    Write-Utf8 (Join-Path $Root "LICENSE-APACHE") ("Root Apache license fixture text." + [Environment]::NewLine)
    Write-Utf8 (Join-Path $Root "LICENSE-MIT") ("Root MIT license fixture text." + [Environment]::NewLine)
    Write-Utf8 (Join-Path $Root "README.md") ("# foreign-types workspace fixture" + [Environment]::NewLine)

    $macroRoot = Join-Path $Root "foreign-types-macros"
    New-Item -ItemType Directory -Path (Join-Path $macroRoot "src") -Force | Out-Null
    Write-Utf8 (Join-Path $macroRoot "Cargo.toml") @"
[package]
name = "foreign-types-macros"
version = "0.2.4"
edition = "2018"
license = "MIT/Apache-2.0"
repository = "https://github.com/sfackler/foreign-types"

[lib]
proc-macro = true

[dependencies]
syn = { version = "3.0", features = ["full"] }
quote = "1.0"
proc-macro2 = "1.0"
"@
    Write-Utf8 (Join-Path $macroRoot "src\build.rs") ("pub fn fixture_build() {}" + [Environment]::NewLine)
    Write-Utf8 (Join-Path $macroRoot "src\lib.rs") ("pub fn macro_fixture() {}" + [Environment]::NewLine)
    Write-Utf8 (Join-Path $macroRoot "src\parse.rs") ("pub fn parse_fixture() {}" + [Environment]::NewLine)
    Write-Utf8 (Join-Path $macroRoot "LICENSE-APACHE") ("Root Apache license fixture text." + [Environment]::NewLine)
    Write-Utf8 (Join-Path $macroRoot "LICENSE-MIT") ("Root MIT license fixture text." + [Environment]::NewLine)

    $sharedRoot = Join-Path $Root "foreign-types-shared"
    New-Item -ItemType Directory -Path (Join-Path $sharedRoot "src") -Force | Out-Null
    Write-Utf8 (Join-Path $sharedRoot "Cargo.toml") @"
[package]
name = "foreign-types-shared"
version = "0.3.1"
edition = "2018"
license = "MIT/Apache-2.0"
repository = "https://github.com/sfackler/foreign-types"
"@
    Write-Utf8 (Join-Path $sharedRoot "src\lib.rs") ("pub fn shared_fixture() {}" + [Environment]::NewLine)
    Write-Utf8 (Join-Path $sharedRoot "LICENSE-APACHE") ("Root Apache license fixture text." + [Environment]::NewLine)
    Write-Utf8 (Join-Path $sharedRoot "LICENSE-MIT") ("Root MIT license fixture text." + [Environment]::NewLine)

    & $git.Source -C $Root add .
    if ($LASTEXITCODE -ne 0) { throw "Could not stage P0.104 source fixture files." }
    foreach ($packageName in @("foreign-types-macros","foreign-types-shared")) {
        foreach ($licenseName in @("LICENSE-APACHE","LICENSE-MIT")) {
            $relative = "$packageName/$licenseName"
            $targetFile = Join-Path $Root ("symlink-" + $packageName + "-" + $licenseName + ".txt")
            Write-Utf8 $targetFile ("../" + $licenseName)
            $blob = (& $git.Source -C $Root hash-object -w -- $targetFile | Out-String).Trim().ToLowerInvariant()
            if ($LASTEXITCODE -ne 0 -or $blob -notmatch '^[0-9a-f]{40}$') {
                throw "Could not create Git symlink blob for $relative."
            }
            Remove-Item -LiteralPath $targetFile -Force
            & $git.Source -C $Root update-index --force-remove -- $relative
            if ($LASTEXITCODE -ne 0) { throw "Could not replace staged regular file with Git symlink for $relative." }
            & $git.Source -C $Root update-index --add --cacheinfo ("120000," + $blob + "," + $relative)
            if ($LASTEXITCODE -ne 0) { throw "Could not stage Git symlink for $relative." }
        }
    }
    & $git.Source -C $Root commit -m "P0.104 internal crate source fixture" --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not commit P0.104 source fixture." }
    $commit = (& $git.Source -C $Root rev-parse HEAD | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0 -or $commit -notmatch '^[0-9a-f]{40}$') { throw "Could not resolve P0.104 fixture commit." }
    return $commit
}
function New-PackageArchive([string]$SourceRoot,[string]$CacheRoot,[string]$PackageName,[string]$Version,[string]$Commit,[bool]$IncludePath) {
    $packageRoot = "$PackageName-$Version"
    $packageDirectory = Join-Path $CacheRoot $packageRoot
    New-Item -ItemType Directory -Path $packageDirectory -Force | Out-Null
    $workspacePackage = Join-Path $SourceRoot $PackageName
    Copy-Item -LiteralPath (Join-Path $workspacePackage "Cargo.toml") -Destination (Join-Path $packageDirectory "Cargo.toml.orig") -Force
    Copy-Item -LiteralPath (Join-Path $workspacePackage "Cargo.toml") -Destination (Join-Path $packageDirectory "Cargo.toml") -Force
    Copy-Item -LiteralPath (Join-Path $SourceRoot "LICENSE-APACHE") -Destination (Join-Path $packageDirectory "LICENSE-APACHE") -Force
    Copy-Item -LiteralPath (Join-Path $SourceRoot "LICENSE-MIT") -Destination (Join-Path $packageDirectory "LICENSE-MIT") -Force
    Copy-Item -LiteralPath (Join-Path $workspacePackage "src") -Destination (Join-Path $packageDirectory "src") -Recurse -Force
    $vcs = @{ git = @{ sha1 = $Commit } }
    if ($IncludePath) { $vcs["path_in_vcs"] = $PackageName }
    Write-Utf8 (Join-Path $packageDirectory ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    $archive = Join-Path $CacheRoot "$PackageName-$Version.crate"
    & $tar.Source -czf $archive -C $CacheRoot $packageRoot
    if ($LASTEXITCODE -ne 0) { throw "Could not create fixture archive $PackageName-$Version." }
    return $archive
}
function New-Lock([string]$MacroChecksum,[string]$SharedChecksum) {
    return @"
[[package]]
name = "foreign-types-macros"
version = "0.2.4"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$MacroChecksum"

[[package]]
name = "foreign-types-shared"
version = "0.3.1"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$SharedChecksum"

"@
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative P0.104 fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-p0-104-fixture-" + [guid]::NewGuid().ToString("N"))
try {
    $sourceRoot = Join-Path $temp "upstream"
    $cache = Join-Path $temp "cargo-cache"
    $lock = Join-Path $temp "Cargo.lock"
    $commit = New-SourceRepository $sourceRoot
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $macroArchive = New-PackageArchive $sourceRoot $cache "foreign-types-macros" "0.2.4" $commit $false
    $sharedArchive = New-PackageArchive $sourceRoot $cache "foreign-types-shared" "0.3.1" $commit $true
    $macroHash = Get-Sha256 $macroArchive
    $sharedHash = Get-Sha256 $sharedArchive
    Write-Utf8 $lock (New-Lock $macroHash $sharedHash)
    $archiveOutput = Join-Path $temp "archive-output"
    $expected = @{ "foreign-types-macros"=$macroHash; "foreign-types-shared"=$sharedHash }
    & $archiveExporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $archiveOutput -ExpectedChecksumsForFixture $expected
    if ($LASTEXITCODE -ne 0) { throw "Positive P0.104 archive fixture failed." }

    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveOutput "foreign-types-internal-crate-archives.csv"))
    if ($archiveRows.Count -ne 2 -or @($archiveRows | Where-Object ArchiveChecksumMatchesCargoLock -cne "True").Count -ne 0 -or
        @($archiveRows | Where-Object LicenseExpressionOriginal -cne "MIT/Apache-2.0").Count -ne 0 -or
        @($archiveRows | Where-Object LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH").Count -ne 0 -or
        @($archiveRows | Where-Object LicenseNoticeCandidateCount -ne "2").Count -ne 0 -or @($archiveRows | Where-Object LicenseNoticeCandidatePaths -ne "LICENSE-APACHE;LICENSE-MIT").Count -ne 0) {
        throw "P0.104 positive archive fixture failed package/checksum/license/candidate assertions."
    }
    foreach ($name in @("foreign-types-macros","foreign-types-shared")) {
        foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT")) {
            if (-not (Test-Path -LiteralPath (Join-Path (Join-Path $archiveOutput $name) ("license-files\" + $candidate)) -PathType Leaf)) {
                throw "P0.104 fixture failed to preserve $name/$candidate."
            }
        }
    }

    $sourceOutput = Join-Path $temp "source-output"
    & $sourceExporter -ArchiveEvidenceDirectory $archiveOutput -OutputDirectory $sourceOutput -GitRemoteUrl $sourceRoot -ExpectedChecksumsForFixture $expected
    if ($LASTEXITCODE -ne 0) { throw "Positive P0.104 source fixture failed." }
    $identities = @(Import-Csv -LiteralPath (Join-Path $sourceOutput "foreign-types-internal-source-identities.csv"))
    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOutput "foreign-types-internal-source-crosswalk.csv"))
    if ($identities.Count -ne 2 -or @($identities | Where-Object { $_.Commit -cne $commit }).Count -ne 0 -or
        @($identities | Where-Object WorkspacePath -notin @("foreign-types-macros","foreign-types-shared")).Count -ne 0) {
        throw "P0.104 positive source fixture did not preserve both package identities and workspace paths."
    }
    foreach ($name in @("foreign-types-macros","foreign-types-shared")) {
        foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT")) {
            $match = @($crosswalk | Where-Object {
                $_.Package -ceq $name -and $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" -and
                $_.UpstreamEntryMode -ceq "120000" -and $_.ResolvedSourcePath -ceq $candidate -and
                -not [string]::IsNullOrWhiteSpace($_.SymlinkGitBlobSha1)
            })
            if ($match.Count -ne 1) { throw "P0.104 source fixture did not preserve the symlink and target evidence for $name/$candidate." }
        }
    }
    if (@($crosswalk | Where-Object Result -ceq "True").Count -ne @($crosswalk | Where-Object Result -ne "GENERATED_PACKAGE_METADATA").Count) {
        throw "P0.104 source fixture contains an incomplete source crosswalk."
    }

    $badLock = Join-Path $temp "bad.lock"
    Write-Utf8 $badLock (New-Lock ("0" * 64) $sharedHash)
    Expect-Failure {
        & $archiveExporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-lock-output")
    } "a Cargo.lock checksum mismatch"

    $badVcsRoot = Join-Path $temp "bad-vcs-output"
    Copy-Item -LiteralPath $archiveOutput -Destination $badVcsRoot -Recurse -Force
    $macroArchiveCsv = Join-Path (Join-Path $badVcsRoot "foreign-types-macros") "crate-archive.csv"
    $macroRow = @(Import-Csv -LiteralPath $macroArchiveCsv)
    $macroRow[0].VcsPathInRepository = "wrong-workspace-member"
    $macroRow | Export-Csv -LiteralPath $macroArchiveCsv -NoTypeInformation -Encoding UTF8
    Expect-Failure {
        & $sourceExporter -ArchiveEvidenceDirectory $badVcsRoot -OutputDirectory (Join-Path $temp "bad-vcs-source") -GitRemoteUrl $sourceRoot
    } "a conflicting non-empty Cargo VCS workspace path"

    $mutatedRoot = Join-Path $temp "mutated-output"
    Copy-Item -LiteralPath $archiveOutput -Destination $mutatedRoot -Recurse -Force
    $mutatedFile = Join-Path $mutatedRoot "foreign-types-macros\package-tree\foreign-types-macros-0.2.4\src\lib.rs"
    Write-Utf8 $mutatedFile ("mutated published package source bytes." + [Environment]::NewLine)
    Expect-Failure {
        & $sourceExporter -ArchiveEvidenceDirectory $mutatedRoot -OutputDirectory (Join-Path $temp "mutated-source") -GitRemoteUrl $sourceRoot
    } "a published source file whose bytes differ from the pinned Git blob"

    Write-Host "[PASS] Both internal crate archives match their fixture Cargo.lock checksums and retain two license candidates each."
    Write-Host "[PASS] Pathless Cargo VCS metadata resolves only to the configured foreign-types-macros workspace member."
    Write-Host "[PASS] Both package source crosswalks preserve license symlink blobs and resolved root-file hashes."
    Write-Host "[PASS] Negative fixtures reject a checksum mismatch, conflicting workspace path and mutated source file."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

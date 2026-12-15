[CmdletBinding()]
param(
    [string]$LiveKitCargoLockPath,
    [string]$SlintCargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory,
    [string]$ExpectedArchiveChecksumForFixture
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($LiveKitCargoLockPath)) { $LiveKitCargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) { $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-objc-sys-0.3.5-crate-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$LiveKitCargoLockPath = [System.IO.Path]::GetFullPath($LiveKitCargoLockPath)
$SlintCargoLockPath = [System.IO.Path]::GetFullPath($SlintCargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
foreach ($path in @($LiveKitCargoLockPath, $SlintCargoLockPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Cargo.lock not found: $path" }
}
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found: $RegistryCacheRoot" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect the published objc-sys Cargo archive." }

$expected = [pscustomobject]@{
    Project = "slint-tokio"
    Name = "objc-sys"
    Version = "0.3.5"
    Checksum = if ([string]::IsNullOrWhiteSpace($ExpectedArchiveChecksumForFixture)) { "cdb91bdd390c7ce1a8607f35f3ca7151b65afc0ff5ff3b34fa350f7d7c7e4310" } else { $ExpectedArchiveChecksumForFixture.ToLowerInvariant() }
    License = "MIT"
    RepositoryUrl = "https://github.com/madsmtm/objc2"
    SourceRepository = "madsmtm/objc2"
    SourceCommit = "4fc083f1c6d6784577e38b0ee8dbd344481e2fd2"
    PackagePath = "crates/objc-sys"
    PackageRoot = "objc-sys-0.3.5"
}
if ($expected.Checksum -notmatch '^[0-9a-f]{64}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $pattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<value>[^"]*)"\s*(?:#.*)?$'
    $match = [regex]::Match($Text, $pattern)
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}
function Get-LockRows([string]$Path, [string]$Project) {
    $lockText = Get-Content -LiteralPath $Path -Raw
    $blocks = [regex]::Matches($lockText, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
        $v = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
        $source = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
        $checksum = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
        if ($n.Success -and $v.Success) {
            $rows.Add([pscustomobject]@{
                Project = $Project
                Name = [string]$n.Groups["v"].Value
                Version = [string]$v.Groups["v"].Value
                Source = if ($source.Success) { [string]$source.Groups["v"].Value } else { "" }
                Checksum = if ($checksum.Success) { [string]$checksum.Groups["v"].Value.ToLowerInvariant() } else { "" }
            })
        }
    }
    return $rows.ToArray()
}
function Assert-SafeArchiveEntry([string]$Entry, [string]$Root) {
    $normalized = $Entry.Replace("\", "/")
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe path in Cargo archive: '$Entry'."
    }
    $trimmed = $normalized.TrimEnd("/")
    if ($trimmed -ne $Root -and -not $trimmed.StartsWith("$Root/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry escapes package root '$Root': '$Entry'."
    }
}
function Add-FileRecord(
    [System.Collections.Generic.List[object]]$Rows,
    [string]$RelativePath,
    [string]$EvidenceType,
    [string]$Path
) {
    $item = Get-Item -LiteralPath $Path
    $Rows.Add([pscustomobject]@{
        Project = $expected.Project
        Package = $expected.Name
        Version = $expected.Version
        EvidenceType = $EvidenceType
        RelativePath = $RelativePath
        ArtifactPath = [System.IO.Path]::GetFullPath($Path)
        SizeBytes = [int64]$item.Length
        Sha256 = Get-Sha256 $Path
    })
}

$liveKitRows = @(Get-LockRows -Path $LiveKitCargoLockPath -Project "livekit-windows")
$slintRows = @(Get-LockRows -Path $SlintCargoLockPath -Project "slint-tokio")
$liveKitMatches = @($liveKitRows | Where-Object {
    $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version
})
if ($liveKitMatches.Count -ne 0) {
    throw "objc-sys 0.3.5 unexpectedly appears in the LiveKit Cargo.lock: $($liveKitMatches.Count) row(s)."
}
$slintPackageRows = @($slintRows | Where-Object {
    $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version
})
if ($slintPackageRows.Count -ne 1) {
    throw "Expected one slint-tokio objc-sys 0.3.5 Cargo.lock row; found $($slintPackageRows.Count)."
}
$matching = @($slintPackageRows | Where-Object {
    $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
})
if ($matching.Count -ne 1) {
    throw "objc-sys 0.3.5 Slint lock row is not a crates.io registry package; source='$($slintPackageRows[0].Source)'."
}
$lockRow = $matching[0]
if ($lockRow.Project -cne "slint-tokio" -or $lockRow.Checksum -cne $expected.Checksum) {
    throw "objc-sys 0.3.5 Slint lock crosswalk mismatch: project='$($lockRow.Project)', checksum='$($lockRow.Checksum)', expectedProject='slint-tokio', expectedChecksum='$($expected.Checksum)'."
}

$archiveName = "$($expected.Name)-$($expected.Version).crate"
$cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
if ($cached.Count -eq 0) { throw "Missing Cargo registry archive $archiveName. Run cargo fetch --locked first." }
$archiveFile = $null
foreach ($candidate in $cached) {
    if ((Get-Sha256 $candidate.FullName) -ceq $expected.Checksum) { $archiveFile = $candidate; break }
}
if ($null -eq $archiveFile) { throw "No cached $archiveName matches Cargo.lock SHA-256 $($expected.Checksum)." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$treeRoot = Join-Path $OutputDirectory "package-tree"
New-Item -ItemType Directory -Path $treeRoot -Force | Out-Null
$listing = @(& $tarCommand.Source -tzf $archiveFile.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName archive entries." }
foreach ($entry in $listing) { Assert-SafeArchiveEntry -Entry ([string]$entry) -Root $expected.PackageRoot }
$verbose = @(& $tarCommand.Source -tvzf $archiveFile.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect $archiveName archive entry types." }
foreach ($entry in $verbose) {
    if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) {
        throw "Non-regular archive member in ${archiveName}: $entry"
    }
}
& $tarCommand.Source -xzf $archiveFile.FullName -C $treeRoot | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not extract $archiveName." }
$packageDirectory = Join-Path $treeRoot $expected.PackageRoot
if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected package root '$($expected.PackageRoot)' is missing." }
if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object {
    ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
}).Count -gt 0) {
    throw "$archiveName contains extracted reparse-point entries."
}

$manifestPath = Join-Path $packageDirectory "Cargo.toml"
$originalManifestPath = Join-Path $packageDirectory "Cargo.toml.orig"
$vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
$buildPath = Join-Path $packageDirectory "build.rs"
foreach ($required in @($manifestPath, $originalManifestPath, $vcsPath, $buildPath)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required published package file is missing: $required" }
}
$manifest = Get-Content -LiteralPath $manifestPath -Raw
$originalManifest = Get-Content -LiteralPath $originalManifestPath -Raw
foreach ($candidateManifest in @($manifest, $originalManifest)) {
    if ((Get-TomlString $candidateManifest "name") -cne $expected.Name -or
        (Get-TomlString $candidateManifest "version") -cne $expected.Version -or
        (Get-TomlString $candidateManifest "license") -cne $expected.License -or
        (Get-TomlString $candidateManifest "repository") -cne $expected.RepositoryUrl -or
        (Get-TomlString $candidateManifest "links") -cne "objc_0_3" -or
        (Get-TomlString $candidateManifest "build") -cne "build.rs") {
        throw "Published $archiveName identity, MIT expression, repository or native Cargo metadata mismatch."
    }
}
$vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPathValue = ([string]$vcs.path_in_vcs).Replace("\", "/").Trim("/")
if ($vcsCommit -cne $expected.SourceCommit -or $vcsPathValue -cne $expected.PackagePath) {
    throw "Published Cargo VCS identity mismatch. Expected $($expected.SourceCommit) / $($expected.PackagePath), found $vcsCommit / $vcsPathValue."
}

$buildText = Get-Content -LiteralPath $buildPath -Raw
$ccOptional = $originalManifest -match '(?ms)\[build-dependencies\].*?cc\s*=\s*\{[^}]*optional\s*=\s*true'
$exceptionFeature = $originalManifest -match '(?m)^\s*unstable-exception\s*=\s*\["cc"\]'
$emitObjc = $buildText -match 'cargo:rustc-link-lib=dylib=objc'
$emitObjfw = $buildText -match 'cargo:rustc-link-lib=dylib=objfw-rt'
$ccCompile = $buildText -match 'cc::Build::new' -and $buildText -match 'builder\.file\("extern/exception\.m"\)'
$exceptionSource = Test-Path -LiteralPath (Join-Path $packageDirectory "extern\exception.m") -PathType Leaf
if (-not $ccOptional -or -not $exceptionFeature -or -not $emitObjc -or -not $emitObjfw -or -not $ccCompile -or -not $exceptionSource) {
    throw "The published objc-sys archive did not preserve the expected optional Objective-C build/link signals."
}
if ((Get-TomlString $originalManifest "license") -cne "MIT") { throw "objc-sys package manifest must directly declare MIT." }

$packageFiles = [System.Collections.Generic.List[object]]::new()
$candidatePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?|MIT|Apache[-_.]2(?:\.0)?|BSD(?:[-_.].*)?|MPL(?:[-_.].*)?|GPL(?:[-_.].*)?|LGPL(?:[-_.].*)?)(?i:\.(?:txt|md|rst|html|spdx))?$'
$candidates = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Where-Object {
    $_.FullName.Substring($packageDirectory.Length).Replace("\", "/") -match '(?i)(^|/)LICENSES?/' -or $_.Name -match $candidatePattern
} | Sort-Object FullName)
foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $role = if ($relative -eq "Cargo.toml") { "CARGO_MANIFEST_NORMALIZED" }
        elseif ($relative -eq "Cargo.toml.orig") { "ORIGINAL_PACKAGE_MANIFEST" }
        elseif ($relative -eq ".cargo_vcs_info.json") { "CARGO_VCS_METADATA" }
        elseif ($relative -eq "Cargo.lock") { "PACKAGE_GENERATED_LOCKFILE_CONTEXT" }
        elseif ($relative -match '(?i)(^|/)LICENSES?/' -or $file.Name -match $candidatePattern) { "PACKAGE_LICENSE_NOTICE_TEXT" }
        else { "UPSTREAM_SOURCE_FILE" }
    $packageFiles.Add([pscustomobject]@{
        Project = $expected.Project
        Package = $expected.Name
        Version = $expected.Version
        ArchiveRelativePath = $relative
        Role = $role
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 $file.FullName
    })
}
if ($candidates.Count -ne 0) {
    throw "The current P0.17 record says objc-sys 0.3.5 has no package-local license/notice candidates, but the archive contains $($candidates.Count). Reconcile before continuing."
}
if (-not ($packageFiles | Where-Object ArchiveRelativePath -ceq "build.rs")) { throw "Published build.rs is missing from package file inventory." }
if (-not ($packageFiles | Where-Object ArchiveRelativePath -ceq "extern/exception.m")) { throw "Published extern/exception.m is missing from package file inventory." }

$archiveCopy = Join-Path (Join-Path $OutputDirectory "crate-archives") $archiveName
New-Item -ItemType Directory -Path (Split-Path -Parent $archiveCopy) -Force | Out-Null
Copy-Item -LiteralPath $archiveFile.FullName -Destination $archiveCopy -Force
$metaCopy = Join-Path (Join-Path $OutputDirectory "vcs-provenance") "$($expected.Name)-$($expected.Version)-cargo-vcs-info.json"
New-Item -ItemType Directory -Path (Split-Path -Parent $metaCopy) -Force | Out-Null
Copy-Item -LiteralPath $vcsPath -Destination $metaCopy -Force

$archiveRows = @([pscustomobject]@{
    Project = $expected.Project
    Package = $expected.Name
    Version = $expected.Version
    PackageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
    CargoLockChecksumSha256 = $expected.Checksum
    ArchiveSha256 = Get-Sha256 $archiveFile.FullName
    ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archiveFile.FullName).Length
    ArchiveChecksumMatchesCargoLock = "True"
    LicenseExpression = Get-TomlString $manifest "license"
    RepositoryUrl = Get-TomlString $manifest "repository"
    SourceRepository = $expected.SourceRepository
    VcsCommit = $vcsCommit
    VcsPathInRepository = $vcsPathValue
    CandidateLicenseNoticeFileCount = $candidates.Count
    CandidatePaths = ""
    BuildScriptPresent = "True"
    Links = Get-TomlString $manifest "links"
    Build = Get-TomlString $manifest "build"
    OptionalCcBuildDependency = [string]$ccOptional
    UnstableExceptionEnablesCc = [string]$exceptionFeature
    EmitsObjcDynamicLink = [string]$emitObjc
    EmitsObjfwDynamicLink = [string]$emitObjfw
    CompilesObjectiveCExceptionSource = [string]$ccCompile
    ObjectiveCExceptionSourcePresent = [string]$exceptionSource
    NativeBuildSignalPresent = "True"
    NativeSignals = "CARGO_LINKS_OBJC_0_3;CUSTOM_BUILD_RS;RUSTC_LINK_LIB_OBJC;RUSTC_LINK_LIB_OBJFW_RT;OPTIONAL_CC_OBJECTIVE_C_EXCEPTION_SOURCE"
    PackageFileCount = $packageFiles.Count
    ArchiveEntryCount = $listing.Count
})
$crosswalk = @([pscustomobject]@{
    Project = $expected.Project
    Package = $expected.Name
    Version = $expected.Version
    CargoLockChecksumSha256 = $expected.Checksum
    LicenseExpression = $expected.License
    SourceRepository = $expected.SourceRepository
    VcsCommit = $vcsCommit
    VcsPathInRepository = $vcsPathValue
    ExpectedPackagePath = $expected.PackagePath
    ArchivePath = $expected.PackageRoot
})
$evidenceFiles = [System.Collections.Generic.List[object]]::new()
Add-FileRecord $evidenceFiles "crate-archives/$archiveName" "PUBLISHED_CRATE_ARCHIVE" $archiveCopy
Add-FileRecord $evidenceFiles "vcs-provenance/$($expected.Name)-$($expected.Version)-cargo-vcs-info.json" "PUBLISHED_CARGO_VCS_PROVENANCE" $metaCopy
foreach ($file in @(
    [pscustomobject]@{ Path = $manifestPath; Relative = "Cargo.toml"; Type = "NORMALIZED_PACKAGE_MANIFEST" },
    [pscustomobject]@{ Path = $originalManifestPath; Relative = "Cargo.toml.orig"; Type = "ORIGINAL_PACKAGE_MANIFEST" },
    [pscustomobject]@{ Path = $buildPath; Relative = "build.rs"; Type = "CUSTOM_BUILD_SCRIPT" }
)) {
    Add-FileRecord $evidenceFiles $file.Relative $file.Type $file.Path
}
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$packageFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-package-files.csv") -NoTypeInformation -Encoding UTF8
$evidenceFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.80 objc-sys 0.3.5 Published Crate Archive Evidence",
    "",
    "- Exact Slint Cargo.lock SHA-256: $($expected.Checksum)",
    "- Archive SHA-256: $(Get-Sha256 $archiveFile.FullName)",
    "- Source repository / commit / package path: $($expected.SourceRepository) / $vcsCommit / $vcsPathValue",
    "- SPDX expression: MIT (direct package declaration)",
    "- Package-local license/notice candidates: $($candidates.Count)",
    "- Native Cargo metadata: links=$((Get-TomlString $manifest 'links')); build=$((Get-TomlString $manifest 'build'))",
    "- Native build signals: $($archiveRows[0].NativeSignals)",
    "- P0.17 remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN; root LICENSE.txt is captured separately as repository context."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-crate-archive-summary.md") -Value $summary -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "objc-sys-0.3.5-crate-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$global:LASTEXITCODE = 0
Write-Host "[PASS] Exact objc-sys 0.3.5 archive matches the unique Slint Cargo.lock checksum."
Write-Host "[PASS] Cargo VCS metadata matches madsmtm/objc2@4fc083f1c6d6784577e38b0ee8dbd344481e2fd2 at crates/objc-sys."
Write-Host "[PASS] MIT expression, links=objc_0_3, build.rs, dynamic link directives and optional Objective-C exception source are captured."
Write-Host "[PASS] Published archive contains zero package-local license/notice candidates; root LICENSE.txt remains separate context."
Write-Host "[PASS] P0.17 objc-sys 0.3.5 row remains OPEN."
) { throw "Expected archive checksum must be a 64-character SHA-256 value." }

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $pattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<value>[^"]*)"\s*(?:#.*)?$'
    $match = [regex]::Match($Text, $pattern)
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}
function Get-LockRows([string]$Path, [string]$Project) {
    $lockText = Get-Content -LiteralPath $Path -Raw
    $blocks = [regex]::Matches($lockText, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
        $v = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
        $source = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
        $checksum = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
        if ($n.Success -and $v.Success) {
            $rows.Add([pscustomobject]@{
                Project = $Project
                Name = [string]$n.Groups["v"].Value
                Version = [string]$v.Groups["v"].Value
                Source = if ($source.Success) { [string]$source.Groups["v"].Value } else { "" }
                Checksum = if ($checksum.Success) { [string]$checksum.Groups["v"].Value.ToLowerInvariant() } else { "" }
            })
        }
    }
    return $rows.ToArray()
}
function Assert-SafeArchiveEntry([string]$Entry, [string]$Root) {
    $normalized = $Entry.Replace("\", "/")
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe path in Cargo archive: '$Entry'."
    }
    $trimmed = $normalized.TrimEnd("/")
    if ($trimmed -ne $Root -and -not $trimmed.StartsWith("$Root/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry escapes package root '$Root': '$Entry'."
    }
}
function Add-FileRecord(
    [System.Collections.Generic.List[object]]$Rows,
    [string]$RelativePath,
    [string]$EvidenceType,
    [string]$Path
) {
    $item = Get-Item -LiteralPath $Path
    $Rows.Add([pscustomobject]@{
        Project = $expected.Project
        Package = $expected.Name
        Version = $expected.Version
        EvidenceType = $EvidenceType
        RelativePath = $RelativePath
        ArtifactPath = [System.IO.Path]::GetFullPath($Path)
        SizeBytes = [int64]$item.Length
        Sha256 = Get-Sha256 $Path
    })
}

$liveKitRows = @(Get-LockRows -Path $LiveKitCargoLockPath -Project "livekit-windows")
$slintRows = @(Get-LockRows -Path $SlintCargoLockPath -Project "slint-tokio")
$liveKitMatches = @($liveKitRows | Where-Object {
    $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version
})
if ($liveKitMatches.Count -ne 0) {
    throw "objc-sys 0.3.5 unexpectedly appears in the LiveKit Cargo.lock: $($liveKitMatches.Count) row(s)."
}
$slintPackageRows = @($slintRows | Where-Object {
    $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version
})
if ($slintPackageRows.Count -ne 1) {
    throw "Expected one slint-tokio objc-sys 0.3.5 Cargo.lock row; found $($slintPackageRows.Count)."
}
$matching = @($slintPackageRows | Where-Object {
    $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
})
if ($matching.Count -ne 1) {
    throw "objc-sys 0.3.5 Slint lock row is not a crates.io registry package; source='$($slintPackageRows[0].Source)'."
}
$lockRow = $matching[0]
if ($lockRow.Project -cne "slint-tokio" -or $lockRow.Checksum -cne $expected.Checksum) {
    throw "objc-sys 0.3.5 Slint lock crosswalk mismatch: project='$($lockRow.Project)', checksum='$($lockRow.Checksum)', expectedProject='slint-tokio', expectedChecksum='$($expected.Checksum)'."
}

$archiveName = "$($expected.Name)-$($expected.Version).crate"
$cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
if ($cached.Count -eq 0) { throw "Missing Cargo registry archive $archiveName. Run cargo fetch --locked first." }
$archiveFile = $null
foreach ($candidate in $cached) {
    if ((Get-Sha256 $candidate.FullName) -ceq $expected.Checksum) { $archiveFile = $candidate; break }
}
if ($null -eq $archiveFile) { throw "No cached $archiveName matches Cargo.lock SHA-256 $($expected.Checksum)." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$treeRoot = Join-Path $OutputDirectory "package-tree"
New-Item -ItemType Directory -Path $treeRoot -Force | Out-Null
$listing = @(& $tarCommand.Source -tzf $archiveFile.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName archive entries." }
foreach ($entry in $listing) { Assert-SafeArchiveEntry -Entry ([string]$entry) -Root $expected.PackageRoot }
$verbose = @(& $tarCommand.Source -tvzf $archiveFile.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect $archiveName archive entry types." }
foreach ($entry in $verbose) {
    if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) {
        throw "Non-regular archive member in ${archiveName}: $entry"
    }
}
& $tarCommand.Source -xzf $archiveFile.FullName -C $treeRoot | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not extract $archiveName." }
$packageDirectory = Join-Path $treeRoot $expected.PackageRoot
if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected package root '$($expected.PackageRoot)' is missing." }
if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object {
    ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
}).Count -gt 0) {
    throw "$archiveName contains extracted reparse-point entries."
}

$manifestPath = Join-Path $packageDirectory "Cargo.toml"
$originalManifestPath = Join-Path $packageDirectory "Cargo.toml.orig"
$vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
$buildPath = Join-Path $packageDirectory "build.rs"
foreach ($required in @($manifestPath, $originalManifestPath, $vcsPath, $buildPath)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required published package file is missing: $required" }
}
$manifest = Get-Content -LiteralPath $manifestPath -Raw
$originalManifest = Get-Content -LiteralPath $originalManifestPath -Raw
foreach ($candidateManifest in @($manifest, $originalManifest)) {
    if ((Get-TomlString $candidateManifest "name") -cne $expected.Name -or
        (Get-TomlString $candidateManifest "version") -cne $expected.Version -or
        (Get-TomlString $candidateManifest "license") -cne $expected.License -or
        (Get-TomlString $candidateManifest "repository") -cne $expected.RepositoryUrl -or
        (Get-TomlString $candidateManifest "links") -cne "objc_0_3" -or
        (Get-TomlString $candidateManifest "build") -cne "build.rs") {
        throw "Published $archiveName identity, MIT expression, repository or native Cargo metadata mismatch."
    }
}
$vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPathValue = ([string]$vcs.path_in_vcs).Replace("\", "/").Trim("/")
if ($vcsCommit -cne $expected.SourceCommit -or $vcsPathValue -cne $expected.PackagePath) {
    throw "Published Cargo VCS identity mismatch. Expected $($expected.SourceCommit) / $($expected.PackagePath), found $vcsCommit / $vcsPathValue."
}

$buildText = Get-Content -LiteralPath $buildPath -Raw
$ccOptional = $originalManifest -match '(?ms)\[build-dependencies\].*?cc\s*=\s*\{[^}]*optional\s*=\s*true'
$exceptionFeature = $originalManifest -match '(?m)^\s*unstable-exception\s*=\s*\["cc"\]'
$emitObjc = $buildText -match 'cargo:rustc-link-lib=dylib=objc'
$emitObjfw = $buildText -match 'cargo:rustc-link-lib=dylib=objfw-rt'
$ccCompile = $buildText -match 'cc::Build::new' -and $buildText -match 'builder\.file\("extern/exception\.m"\)'
$exceptionSource = Test-Path -LiteralPath (Join-Path $packageDirectory "extern\exception.m") -PathType Leaf
if (-not $ccOptional -or -not $exceptionFeature -or -not $emitObjc -or -not $emitObjfw -or -not $ccCompile -or -not $exceptionSource) {
    throw "The published objc-sys archive did not preserve the expected optional Objective-C build/link signals."
}
if ((Get-TomlString $originalManifest "license") -cne "MIT") { throw "objc-sys package manifest must directly declare MIT." }

$packageFiles = [System.Collections.Generic.List[object]]::new()
$candidatePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?|MIT|Apache[-_.]2(?:\.0)?|BSD(?:[-_.].*)?|MPL(?:[-_.].*)?|GPL(?:[-_.].*)?|LGPL(?:[-_.].*)?)(?i:\.(?:txt|md|rst|html|spdx))?$'
$candidates = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Where-Object {
    $_.FullName.Substring($packageDirectory.Length).Replace("\", "/") -match '(?i)(^|/)LICENSES?/' -or $_.Name -match $candidatePattern
} | Sort-Object FullName)
foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $role = if ($relative -eq "Cargo.toml") { "CARGO_MANIFEST_NORMALIZED" }
        elseif ($relative -eq "Cargo.toml.orig") { "ORIGINAL_PACKAGE_MANIFEST" }
        elseif ($relative -eq ".cargo_vcs_info.json") { "CARGO_VCS_METADATA" }
        elseif ($relative -eq "Cargo.lock") { "PACKAGE_GENERATED_LOCKFILE_CONTEXT" }
        elseif ($relative -match '(?i)(^|/)LICENSES?/' -or $file.Name -match $candidatePattern) { "PACKAGE_LICENSE_NOTICE_TEXT" }
        else { "UPSTREAM_SOURCE_FILE" }
    $packageFiles.Add([pscustomobject]@{
        Project = $expected.Project
        Package = $expected.Name
        Version = $expected.Version
        ArchiveRelativePath = $relative
        Role = $role
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 $file.FullName
    })
}
if ($candidates.Count -ne 0) {
    throw "The current P0.17 record says objc-sys 0.3.5 has no package-local license/notice candidates, but the archive contains $($candidates.Count). Reconcile before continuing."
}
if (-not ($packageFiles | Where-Object ArchiveRelativePath -ceq "build.rs")) { throw "Published build.rs is missing from package file inventory." }
if (-not ($packageFiles | Where-Object ArchiveRelativePath -ceq "extern/exception.m")) { throw "Published extern/exception.m is missing from package file inventory." }

$archiveCopy = Join-Path (Join-Path $OutputDirectory "crate-archives") $archiveName
New-Item -ItemType Directory -Path (Split-Path -Parent $archiveCopy) -Force | Out-Null
Copy-Item -LiteralPath $archiveFile.FullName -Destination $archiveCopy -Force
$metaCopy = Join-Path (Join-Path $OutputDirectory "vcs-provenance") "$($expected.Name)-$($expected.Version)-cargo-vcs-info.json"
New-Item -ItemType Directory -Path (Split-Path -Parent $metaCopy) -Force | Out-Null
Copy-Item -LiteralPath $vcsPath -Destination $metaCopy -Force

$archiveRows = @([pscustomobject]@{
    Project = $expected.Project
    Package = $expected.Name
    Version = $expected.Version
    PackageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
    CargoLockChecksumSha256 = $expected.Checksum
    ArchiveSha256 = Get-Sha256 $archiveFile.FullName
    ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archiveFile.FullName).Length
    ArchiveChecksumMatchesCargoLock = "True"
    LicenseExpression = Get-TomlString $manifest "license"
    RepositoryUrl = Get-TomlString $manifest "repository"
    SourceRepository = $expected.SourceRepository
    VcsCommit = $vcsCommit
    VcsPathInRepository = $vcsPathValue
    CandidateLicenseNoticeFileCount = $candidates.Count
    CandidatePaths = ""
    BuildScriptPresent = "True"
    Links = Get-TomlString $manifest "links"
    Build = Get-TomlString $manifest "build"
    OptionalCcBuildDependency = [string]$ccOptional
    UnstableExceptionEnablesCc = [string]$exceptionFeature
    EmitsObjcDynamicLink = [string]$emitObjc
    EmitsObjfwDynamicLink = [string]$emitObjfw
    CompilesObjectiveCExceptionSource = [string]$ccCompile
    ObjectiveCExceptionSourcePresent = [string]$exceptionSource
    NativeBuildSignalPresent = "True"
    NativeSignals = "CARGO_LINKS_OBJC_0_3;CUSTOM_BUILD_RS;RUSTC_LINK_LIB_OBJC;RUSTC_LINK_LIB_OBJFW_RT;OPTIONAL_CC_OBJECTIVE_C_EXCEPTION_SOURCE"
    PackageFileCount = $packageFiles.Count
    ArchiveEntryCount = $listing.Count
})
$crosswalk = @([pscustomobject]@{
    Project = $expected.Project
    Package = $expected.Name
    Version = $expected.Version
    CargoLockChecksumSha256 = $expected.Checksum
    LicenseExpression = $expected.License
    SourceRepository = $expected.SourceRepository
    VcsCommit = $vcsCommit
    VcsPathInRepository = $vcsPathValue
    ExpectedPackagePath = $expected.PackagePath
    ArchivePath = $expected.PackageRoot
})
$evidenceFiles = [System.Collections.Generic.List[object]]::new()
Add-FileRecord $evidenceFiles "crate-archives/$archiveName" "PUBLISHED_CRATE_ARCHIVE" $archiveCopy
Add-FileRecord $evidenceFiles "vcs-provenance/$($expected.Name)-$($expected.Version)-cargo-vcs-info.json" "PUBLISHED_CARGO_VCS_PROVENANCE" $metaCopy
foreach ($file in @(
    [pscustomobject]@{ Path = $manifestPath; Relative = "Cargo.toml"; Type = "NORMALIZED_PACKAGE_MANIFEST" },
    [pscustomobject]@{ Path = $originalManifestPath; Relative = "Cargo.toml.orig"; Type = "ORIGINAL_PACKAGE_MANIFEST" },
    [pscustomobject]@{ Path = $buildPath; Relative = "build.rs"; Type = "CUSTOM_BUILD_SCRIPT" }
)) {
    Add-FileRecord $evidenceFiles $file.Relative $file.Type $file.Path
}
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$packageFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-package-files.csv") -NoTypeInformation -Encoding UTF8
$evidenceFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.80 objc-sys 0.3.5 Published Crate Archive Evidence",
    "",
    "- Exact Slint Cargo.lock SHA-256: $($expected.Checksum)",
    "- Archive SHA-256: $(Get-Sha256 $archiveFile.FullName)",
    "- Source repository / commit / package path: $($expected.SourceRepository) / $vcsCommit / $vcsPathValue",
    "- SPDX expression: MIT (direct package declaration)",
    "- Package-local license/notice candidates: $($candidates.Count)",
    "- Native Cargo metadata: links=$((Get-TomlString $manifest 'links')); build=$((Get-TomlString $manifest 'build'))",
    "- Native build signals: $($archiveRows[0].NativeSignals)",
    "- P0.17 remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN; root LICENSE.txt is captured separately as repository context."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-crate-archive-summary.md") -Value $summary -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "objc-sys-0.3.5-crate-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$global:LASTEXITCODE = 0
Write-Host "[PASS] Exact objc-sys 0.3.5 archive matches the unique Slint Cargo.lock checksum."
Write-Host "[PASS] Cargo VCS metadata matches madsmtm/objc2@4fc083f1c6d6784577e38b0ee8dbd344481e2fd2 at crates/objc-sys."
Write-Host "[PASS] MIT expression, links=objc_0_3, build.rs, dynamic link directives and optional Objective-C exception source are captured."
Write-Host "[PASS] Published archive contains zero package-local license/notice candidates; root LICENSE.txt remains separate context."
Write-Host "[PASS] P0.17 objc-sys 0.3.5 row remains OPEN."

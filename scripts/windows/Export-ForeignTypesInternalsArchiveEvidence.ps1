[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory,
    [hashtable]$ExpectedChecksumsForFixture
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repository = "https://github.com/sfackler/foreign-types"
$sourceRepository = "sfackler/foreign-types"
$license = "MIT/Apache-2.0"
$packages = @(
    [pscustomobject]@{
        Name = "foreign-types-macros"
        Version = "0.2.4"
        Checksum = "ea5190182e6915eb873ddbc16e23b711b6eb1f9c00a0d0a3a91b5f6228475225"
        WorkspacePath = "foreign-types-macros"
        ReleaseTag = "foreign-types-macros-v0.2.4"
    },
    [pscustomobject]@{
        Name = "foreign-types-shared"
        Version = "0.3.1"
        Checksum = "aa9a19cbb55df58761df49b23516a86d432839add4af60fc256da840f66ed35b"
        WorkspacePath = "foreign-types-shared"
        ReleaseTag = "foreign-types-shared-v0.3.1"
    }
)

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) {
    $CargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-foreign-types-internals-0.2.4-0.3.1-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$CargoLockPath = [System.IO.Path]::GetFullPath($CargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "Slint/Tokio Cargo.lock not found." }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required to inspect Cargo crate archives." }

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $pattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<v>[^"]*)"\s*(?:#.*)?$'
    $match = [regex]::Match($Text, $pattern)
    if ($match.Success) { return [string]$match.Groups["v"].Value }
    return ""
}
function Assert-SafeArchiveEntry([string]$Entry, [string]$Root) {
    $normalized = $Entry.Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or
        $normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe Cargo archive entry: '$Entry'."
    }
    $trimmed = $normalized.TrimEnd("/")
    if ($trimmed -cne $Root -and -not $trimmed.StartsWith("$Root/",[System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry escapes package root '$Root': '$Entry'."
    }
}
function Get-LockPackageRows([string]$Path) {
    $text = Get-Content -LiteralPath $Path -Raw
    $blocks = [regex]::Matches($text,'(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body,'(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
        $v = [regex]::Match($body,'(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
        $s = [regex]::Match($body,'(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
        $c = [regex]::Match($body,'(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
        if ($n.Success -and $v.Success) {
            $rows.Add([pscustomobject]@{
                Name = [string]$n.Groups["v"].Value
                Version = [string]$v.Groups["v"].Value
                Source = if ($s.Success) { [string]$s.Groups["v"].Value } else { "" }
                Checksum = if ($c.Success) { [string]$c.Groups["v"].Value.ToLowerInvariant() } else { "" }
            })
        }
    }
    return $rows.ToArray()
}
function Test-ManifestDependency([string]$Text, [string]$Section, [string]$Dependency) {
    $tableName = [regex]::Escape("$Section.$Dependency")
    if ([regex]::IsMatch($Text,'(?m)^\s*\[' + $tableName + '\]\s*(?:#.*)?$')) { return $true }
    $sectionName = [regex]::Escape($Section)
    $sectionMatch = [regex]::Match($Text,'(?ms)^\s*\[' + $sectionName + '\]\s*(?<body>.*?)(?=^\s*\[|\z)')
    if (-not $sectionMatch.Success) { return $false }
    $keyName = [regex]::Escape($Dependency)
    return [regex]::IsMatch($sectionMatch.Groups["body"].Value,'(?m)^\s*' + $keyName + '\s*=')
}

$lockRows = @(Get-LockPackageRows -Path $CargoLockPath)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveRows = [System.Collections.Generic.List[object]]::new()
$packageFileRows = [System.Collections.Generic.List[object]]::new()
$lockRowsOut = [System.Collections.Generic.List[object]]::new()

foreach ($package in $packages) {
    $lockMatches = @($lockRows | Where-Object {
        $_.Name -ceq $package.Name -and
        $_.Version -ceq $package.Version -and
        $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
    })
    if ($lockMatches.Count -ne 1 -or $lockMatches[0].Checksum -notmatch '^[0-9a-f]{64}$') {
        throw "Expected exactly one locked crates.io row for $($package.Name) $($package.Version); found $($lockMatches.Count)."
    }
    $expectedChecksum = [string]$package.Checksum
    if ($null -ne $ExpectedChecksumsForFixture -and $ExpectedChecksumsForFixture.ContainsKey($package.Name)) {
        $expectedChecksum = ([string]$ExpectedChecksumsForFixture[$package.Name]).ToLowerInvariant()
    }
    if ($expectedChecksum -notmatch '^[0-9a-f]{64}$' -or $lockMatches[0].Checksum -cne $expectedChecksum) {
        throw "Cargo.lock SHA-256 mismatch for $($package.Name). Expected $expectedChecksum; found $($lockMatches[0].Checksum)."
    }

    $archiveName = "$($package.Name)-$($package.Version).crate"
    $cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
    if ($cached.Count -eq 0) { throw "Missing $archiveName. Run cargo fetch --locked first." }
    $sourceArchive = $null
    foreach ($candidate in $cached) {
        if ((Get-Sha256 $candidate.FullName) -ceq $expectedChecksum) { $sourceArchive = $candidate; break }
    }
    if ($null -eq $sourceArchive) { throw "No cached $archiveName matches Cargo.lock SHA-256." }

    $packageOutput = Join-Path $OutputDirectory $package.Name
    $archiveDirectory = Join-Path $packageOutput "crate-archives"
    $treeRoot = Join-Path $packageOutput "package-tree"
    $licenseRoot = Join-Path $packageOutput "license-files"
    New-Item -ItemType Directory -Path $archiveDirectory,$treeRoot,$licenseRoot -Force | Out-Null
    $savedArchive = Join-Path $archiveDirectory $archiveName
    Copy-Item -LiteralPath $sourceArchive.FullName -Destination $savedArchive -Force
    $packageRoot = "$($package.Name)-$($package.Version)"

    $listing = @(& $tar.Source -tzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName." }
    $duplicates = @($listing | Group-Object { $_.Replace("\","/").TrimEnd("/") } | Where-Object Count -gt 1)
    if ($duplicates.Count -gt 0) { throw "$archiveName contains duplicate archive member paths." }
    foreach ($entry in $listing) { Assert-SafeArchiveEntry -Entry ([string]$entry) -Root $packageRoot }
    $verbose = @(& $tar.Source -tvzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect $archiveName member types." }
    foreach ($entry in $verbose) {
        if ($entry.Length -gt 0 -and $entry[0] -notin @("-","d")) { throw "Non-regular $archiveName archive member: $entry" }
    }
    & $tar.Source -xzf $savedArchive -C $treeRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not extract $archiveName." }
    $packageDirectory = Join-Path $treeRoot $packageRoot
    if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected package root is missing for $archiveName." }
    $reparse = @(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object {
        ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
    })
    if ($reparse.Count -gt 0) { throw "$archiveName contains extracted reparse-point entries." }

    $manifestPath = Join-Path $packageDirectory "Cargo.toml"
    $originalManifestPath = Join-Path $packageDirectory "Cargo.toml.orig"
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Published Cargo.toml missing for $archiveName." }
    if (-not (Test-Path -LiteralPath $originalManifestPath -PathType Leaf)) { throw "Published Cargo.toml.orig missing for $archiveName." }
    $manifestText = Get-Content -LiteralPath $manifestPath -Raw
    $originalManifestText = Get-Content -LiteralPath $originalManifestPath -Raw
    foreach ($manifest in @($manifestText,$originalManifestText)) {
        if ((Get-TomlString $manifest "name") -cne $package.Name -or
            (Get-TomlString $manifest "version") -cne $package.Version -or
            (Get-TomlString $manifest "license") -cne $license -or
            (Get-TomlString $manifest "repository") -cne $repository) {
            throw "Published manifest identity, raw license or repository mismatch for $archiveName."
        }
    }

    $vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
    $vcsPresent = Test-Path -LiteralPath $vcsPath -PathType Leaf
    $vcsCommit = ""
    $vcsPackagePath = ""
    if ($vcsPresent) {
        $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
        $vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
        if ($vcsCommit -notmatch '^[0-9a-f]{40}$') { throw "Published Cargo VCS commit is invalid for $archiveName." }
        if ($null -ne $vcs.PSObject.Properties["path_in_vcs"]) {
            $vcsPackagePath = ([string]$vcs.PSObject.Properties["path_in_vcs"].Value).Replace("\","/").Trim("/")
        }
        if (-not [string]::IsNullOrWhiteSpace($vcsPackagePath) -and $vcsPackagePath -cne $package.WorkspacePath) {
            throw "Published Cargo VCS path '$vcsPackagePath' does not match verified workspace member '$($package.WorkspacePath)' for $archiveName."
        }
        if ($vcsPackagePath -match '(^|/)\.\.?(/|$)' -or $vcsPackagePath.StartsWith("/") -or $vcsPackagePath.Contains(":")) {
            throw "Published Cargo VCS path is unsafe for $archiveName."
        }
    }

    foreach ($required in @("LICENSE-APACHE","LICENSE-MIT")) {
        if (-not (Test-Path -LiteralPath (Join-Path $packageDirectory $required) -PathType Leaf)) {
            throw "Required package candidate $required missing from $archiveName."
        }
    }
    $candidatePaths = [System.Collections.Generic.List[string]]::new()
    $localRows = [System.Collections.Generic.List[object]]::new()
    foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Sort-Object FullName)) {
        $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
        $leaf = [System.IO.Path]::GetFileName($relative)
        $role = "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT"
        if ($relative -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")) { $role = "GENERATED_CARGO_PACKAGE_METADATA" }
        elseif ($relative -ceq "Cargo.toml.orig") { $role = "ORIGINAL_PUBLISHED_MANIFEST" }
        if ($leaf -match '^(?i:LICENSE|COPYING|NOTICE|COPYRIGHT|AUTHORS)([-_.].*)?$') {
            $candidatePaths.Add($relative)
            $licensePath = Join-Path $licenseRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
            New-Item -ItemType Directory -Path (Split-Path -Parent $licensePath) -Force | Out-Null
            Copy-Item -LiteralPath $file.FullName -Destination $licensePath -Force
            if ($leaf -ceq "COPYING") { $role = "PACKAGE_LICENSE_AND_THIRD_PARTY_NOTICE_CONTEXT" }
            else { $role = "PACKAGE_LICENSE_TEXT_CANDIDATE" }
        }
        $row = [pscustomobject]@{
            Project = "slint-tokio"
            Package = $package.Name
            Version = $package.Version
            RelativePath = $relative
            Role = $role
            SizeBytes = [int64]$file.Length
            Sha256 = Get-Sha256 $file.FullName
        }
        $localRows.Add($row)
        $packageFileRows.Add($row)
    }
    $sortedCandidates = @($candidatePaths | Sort-Object)
    if ($sortedCandidates.Count -ne 2 -or ($sortedCandidates -join ";") -cne "LICENSE-APACHE;LICENSE-MIT") {
        throw "Expected separate LICENSE-APACHE and LICENSE-MIT candidates in $archiveName; found $($sortedCandidates -join ', ')."
    }
    $localRows | Export-Csv -LiteralPath (Join-Path $packageOutput "package-files.csv") -NoTypeInformation -Encoding UTF8

    $generatedCount = @($localRows | Where-Object Role -ceq "GENERATED_CARGO_PACKAGE_METADATA").Count
    $record = [pscustomobject]@{
        Project = "slint-tokio"
        Package = $package.Name
        Version = $package.Version
        RegistryArchive = $archiveName
        CargoLockSha256 = $expectedChecksum
        ArchiveSha256 = Get-Sha256 $savedArchive
        ArchiveSizeBytes = [int64](Get-Item -LiteralPath $savedArchive).Length
        ArchiveChecksumMatchesCargoLock = "True"
        LicenseExpressionOriginal = $license
        LicenseExpressionInterpretation = "UNRESOLVED_LEGACY_SLASH"
        Repository = $repository
        SourceRepository = $sourceRepository
        WorkspacePathExpected = $package.WorkspacePath
        CargoVcsMetadataPresent = $vcsPresent.ToString()
        VcsCommit = $vcsCommit
        VcsPathInRepository = $vcsPackagePath
        ReleaseTagFallback = $package.ReleaseTag
        ArchiveMemberCount = $localRows.Count
        OriginalPublishedFileCount = $localRows.Count - $generatedCount
        GeneratedMetadataCount = $generatedCount
        LicenseNoticeCandidateCount = $sortedCandidates.Count
        LicenseNoticeCandidatePaths = ($sortedCandidates -join ";")
        LicenseNoticeCandidatePaths = ($sortedCandidates -join ";")
        BuildScriptPresent = (Test-Path -LiteralPath (Join-Path $packageDirectory "build.rs") -PathType Leaf).ToString()
        NativeBuildSignal = "False"
    }
    $record | Export-Csv -LiteralPath (Join-Path $packageOutput "crate-archive.csv") -NoTypeInformation -Encoding UTF8
    $archiveRows.Add($record)
    $lockRowsOut.Add([pscustomobject]@{
        Project = "slint-tokio"
        Package = $package.Name
        Version = $package.Version
        CargoLockPath = $CargoLockPath
        CargoLockSha256 = $expectedChecksum
        ArchiveSha256 = $record.ArchiveSha256
        ArchiveChecksumMatchesCargoLock = "True"
    })

    $summary = @(
        "# $($package.Name) $($package.Version) Archive Evidence", "",
        "- Cargo.lock checksum: $expectedChecksum",
        "- Archive SHA-256: $($record.ArchiveSha256)",
        "- Archive size: $($record.ArchiveSizeBytes) bytes",
        "- Original license expression preserved: $license",
        "- Interpretation: unresolved legacy slash; no SPDX operator inferred",
        "- Upstream repository: $repository",
        "- Expected workspace member: $($package.WorkspacePath)",
        "- Cargo VCS commit captured: $($vcsCommit)",
        "- Package files: $($record.ArchiveMemberCount); original files: $($record.OriginalPublishedFileCount); generated metadata: $generatedCount",
        "- License candidates retained separately: LICENSE-APACHE and LICENSE-MIT",
        "- Build script present: $($record.BuildScriptPresent)"
    )
    Set-Content -LiteralPath (Join-Path $packageOutput "crate-archive-summary.md") -Value $summary -Encoding UTF8
}

$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "foreign-types-internal-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$packageFileRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "foreign-types-internal-package-files.csv") -NoTypeInformation -Encoding UTF8
$lockRowsOut | Export-Csv -LiteralPath (Join-Path $OutputDirectory "foreign-types-internal-lock-verification.csv") -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Both foreign-types internal crate archives match their exact Slint/Tokio Cargo.lock checksums."
Write-Host "[PASS] Both package manifests preserve MIT/Apache-2.0 and separate LICENSE-APACHE/LICENSE-MIT candidates."

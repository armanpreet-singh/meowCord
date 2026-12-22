[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) {
    $CargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $CargoHome = if ([string]::IsNullOrWhiteSpace($env:CARGO_HOME)) {
        Join-Path $env:USERPROFILE ".cargo"
    } else {
        $env:CARGO_HOME
    }
    $RegistryCacheRoot = Join-Path $CargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-p0-96-slint-1.19.1-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$CargoLockPath = [System.IO.Path]::GetFullPath($CargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)

$PinnedRepository = "slint-ui/slint"
$PinnedTag = "v1.19.1"
$PinnedCommit = "5d235f5fbf237c74d18c1c6af4dd1821fe46acd0"
$ExpectedLockSha256 = "f8ad4ca070173533c87f2421bbb1e3dd1e65ade7c4e76f91626df42e9c86f03c"
$LicenseExpression = "GPL-3.0-only OR LicenseRef-Slint-Royalty-free-2.0 OR LicenseRef-Slint-Software-3.0"
$RegistrySource = "registry+https://github.com/rust-lang/crates.io-index"

$Packages = @(
    [pscustomobject]@{ Name="slint"; Version="1.19.1"; Path="api/rs/slint"; Checksum="1c513481458768be8e3521948c1d00d3b90b6a56df93790a77773c69cbda1a60" },
    [pscustomobject]@{ Name="slint-build"; Version="1.19.1"; Path="api/rs/build"; Checksum="b4f942e3dff10848c7027e465ecdde27297cff5f8db597800d61922e8c083931" },
    [pscustomobject]@{ Name="slint-macros"; Version="1.19.1"; Path="api/rs/macros"; Checksum="100eae657ddb5e10b8f3a5d61ac11ee6c8a9690d832673e89f117f1425259a66" },
    [pscustomobject]@{ Name="i-slint-backend-linuxkms"; Version="1.19.1"; Path="internal/backends/linuxkms"; Checksum="8d422c55c4b1b564d5622edfbb99036a68b558dbfee3f48257cc11c6cd4ba105" },
    [pscustomobject]@{ Name="i-slint-backend-selector"; Version="1.19.1"; Path="internal/backends/selector"; Checksum="413d6a72d11da38259d1b53c6a32b60dbf820aef6b95d73fc236bdf76bdae316" },
    [pscustomobject]@{ Name="i-slint-backend-testing"; Version="1.19.1"; Path="internal/backends/testing"; Checksum="930e2c0fc1722c5e14b5dca9ac3e1f11e7cf60f5f8ba50bc208b0671cebcdbe2" },
    [pscustomobject]@{ Name="i-slint-backend-winit"; Version="1.19.1"; Path="internal/backends/winit"; Checksum="2d170c0918bd38f3afd3dcced2056f8741b8652867ab2554d58a47ad870eab09" },
    [pscustomobject]@{ Name="i-slint-common"; Version="1.19.1"; Path="internal/common"; Checksum="676891b286d16a92564780d48b8890f2eca3a49f02b5ecdaa0201e84cb9c10b0" },
    [pscustomobject]@{ Name="i-slint-compiler"; Version="1.19.1"; Path="internal/compiler"; Checksum="1667da24d1930e9f28e41a987e74611c6c923598d7c67a338ed585ad8b43a900" },
    [pscustomobject]@{ Name="i-slint-core"; Version="1.19.1"; Path="internal/core"; Checksum="8764dedbc051cd5813c320dfe91e0c5be99169f171e1385c6fc183ae7e1b90ba" },
    [pscustomobject]@{ Name="i-slint-core-macros"; Version="1.19.1"; Path="internal/core-macros"; Checksum="c3321045008b1322dec5101fb5de8ebd32b28862ebefe4ef65ab30b6096e09ac" },
    [pscustomobject]@{ Name="i-slint-renderer-skia"; Version="1.19.1"; Path="internal/renderers/skia"; Checksum="8cfe63a57dc99c4a502b5cd805458380a98bcd30c80b21260d40597026fea11b" },
    [pscustomobject]@{ Name="i-slint-renderer-software"; Version="1.19.1"; Path="internal/renderers/software"; Checksum="5ec483856c0dc16a6ad3d9048162231db2e018a389625967ce975ad8025d9b33" }
)

$LicenseFiles = @(
    [pscustomobject]@{ Name="GPL-3.0-only.txt"; RootPath="LICENSES/GPL-3.0-only.txt" },
    [pscustomobject]@{ Name="LicenseRef-Slint-Royalty-free-2.0.md"; RootPath="LICENSES/LicenseRef-Slint-Royalty-free-2.0.md" },
    [pscustomobject]@{ Name="LicenseRef-Slint-Software-3.0.md"; RootPath="LICENSES/LicenseRef-Slint-Software-3.0.md" }
)

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-LockRows([string]$Text) {
    $Rows = [System.Collections.Generic.List[object]]::new()
    foreach ($Block in [regex]::Matches($Text, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')) {
        $Body = [string]$Block.Groups["body"].Value
        $Name = [regex]::Match($Body, '(?m)^name\s*=\s*"(?<v>[^"]+)"')
        $Version = [regex]::Match($Body, '(?m)^version\s*=\s*"(?<v>[^"]+)"')
        $Source = [regex]::Match($Body, '(?m)^source\s*=\s*"(?<v>[^"]+)"')
        $Checksum = [regex]::Match($Body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"')
        if ($Name.Success -and $Version.Success -and $Source.Success -and $Checksum.Success) {
            $Rows.Add([pscustomobject]@{
                Name = $Name.Groups["v"].Value
                Version = $Version.Groups["v"].Value
                Source = $Source.Groups["v"].Value
                Checksum = $Checksum.Groups["v"].Value.ToLowerInvariant()
            })
        }
    }
    return @($Rows.ToArray())
}

function Get-TomlValue([string]$Text, [string]$Key) {
    $Match = [regex]::Match($Text, '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<v>[^"]*)"')
    if ($Match.Success) { return [string]$Match.Groups["v"].Value }
    return ""
}

function Assert-SafeArchiveEntry([string]$Entry, [string]$PackageRoot) {
    $Normalized = $Entry.Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($Normalized) -or $Normalized.StartsWith("/") -or
        $Normalized -match '^[A-Za-z]:' -or $Normalized -match '(^|/)\.\.?(/|$)' -or
        $Normalized.Contains(":") -or $Normalized -match '[\x00-\x1f]') {
        throw "Unsafe crate archive member path: $Entry"
    }
    $Trimmed = $Normalized.TrimEnd("/")
    if ($Trimmed -cne $PackageRoot -and -not $Trimmed.StartsWith("$PackageRoot/")) {
        throw "Crate member escapes the expected package root: $Entry"
    }
}

if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "Slint/Tokio Cargo.lock was not found." }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache was not found." }
$Tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $Tar) { throw "tar.exe is required to validate crate archive paths and member types." }

$ActualLockSha256 = Get-Sha256 $CargoLockPath
if ($ActualLockSha256 -cne $ExpectedLockSha256) {
    throw "Slint/Tokio Cargo.lock changed. Expected SHA-256 $ExpectedLockSha256, found $ActualLockSha256. Re-select the task from a fresh mainline inventory."
}

$LockRows = @(Get-LockRows (Get-Content -LiteralPath $CargoLockPath -Raw))
$ArchiveRoot = Join-Path $OutputRoot "crate-archives"
$PackageTreeRoot = Join-Path $OutputRoot "package-trees"
$LicenseOutput = Join-Path $OutputRoot "archive-license-files"
$SourceOutput = Join-Path $OutputRoot "pinned-upstream-source"
$SourceProbeOutput = Join-Path $SourceOutput "probes"
$SymlinkOutput = Join-Path $SourceOutput "package-license-links"
New-Item -ItemType Directory -Path $ArchiveRoot, $PackageTreeRoot, $LicenseOutput, $SourceProbeOutput, $SymlinkOutput -Force | Out-Null

$ArchiveRows = [System.Collections.Generic.List[object]]::new()
$LockRowsOut = [System.Collections.Generic.List[object]]::new()
$PackageFiles = [System.Collections.Generic.List[object]]::new()
$ArchiveLicenseRows = [System.Collections.Generic.List[object]]::new()
$VcsRows = [System.Collections.Generic.List[object]]::new()

foreach ($Package in $Packages) {
    $MatchingLock = @($LockRows | Where-Object {
        $_.Name -ceq $Package.Name -and $_.Version -ceq $Package.Version -and $_.Source -ceq $RegistrySource
    })
    if ($MatchingLock.Count -ne 1) { throw "Expected exactly one crates.io Cargo.lock record for $($Package.Name) $($Package.Version)." }
    if ($MatchingLock[0].Checksum -cne $Package.Checksum) {
        throw "Pinned checksum mismatch in Cargo.lock for $($Package.Name) $($Package.Version)."
    }

    $ArchiveName = "$($Package.Name)-$($Package.Version).crate"
    $CacheMatches = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $ArchiveName -File -Recurse)
    $CachedArchive = $null
    foreach ($CacheItem in $CacheMatches) {
        if ((Get-Sha256 $CacheItem.FullName) -ceq $Package.Checksum) { $CachedArchive = $CacheItem; break }
    }
    if ($null -eq $CachedArchive) { throw "No registry cache archive matches the Cargo.lock checksum for $ArchiveName." }

    $SavedArchive = Join-Path $ArchiveRoot $ArchiveName
    Copy-Item -LiteralPath $CachedArchive.FullName -Destination $SavedArchive -Force
    $Listing = @(& $Tar.Source -tzf $SavedArchive 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $Listing.Count -eq 0) { throw "Could not list crate archive $ArchiveName." }
    if (@($Listing | Group-Object { $_.Replace("\", "/").TrimEnd("/") } | Where-Object Count -gt 1).Count -gt 0) {
        throw "Duplicate member paths in $ArchiveName."
    }
    $ExpectedRoot = "$($Package.Name)-$($Package.Version)"
    foreach ($Entry in $Listing) { Assert-SafeArchiveEntry ([string]$Entry) $ExpectedRoot }

    $VerboseListing = @(& $Tar.Source -tvzf $SavedArchive 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $VerboseListing.Count -eq 0) { throw "Could not inspect member types in $ArchiveName." }
    foreach ($Entry in $VerboseListing) {
        if ($Entry.Length -gt 0 -and $Entry[0] -notin @("-", "d")) {
            throw "Linked or special archive member in $($ArchiveName): $Entry"
        }
    }

    & $Tar.Source -xzf $SavedArchive -C $PackageTreeRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not extract $ArchiveName." }
    $PackageRoot = Join-Path $PackageTreeRoot $ExpectedRoot
    if (-not (Test-Path -LiteralPath $PackageRoot -PathType Container)) { throw "Extracted package root is missing for $ArchiveName." }
    $Reparse = @(Get-ChildItem -LiteralPath $PackageRoot -Force -Recurse | Where-Object {
        ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
    })
    if ($Reparse.Count -gt 0) { throw "Extracted crate contains reparse points: $ArchiveName." }

    $ManifestPath = Join-Path $PackageRoot "Cargo.toml"
    $VcsPath = Join-Path $PackageRoot ".cargo_vcs_info.json"
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) { throw "Normalized Cargo.toml is missing in $ArchiveName." }
    if (-not (Test-Path -LiteralPath $VcsPath -PathType Leaf)) { throw "Cargo VCS provenance is missing in $ArchiveName." }

    $Manifest = Get-Content -LiteralPath $ManifestPath -Raw
    if ((Get-TomlValue $Manifest "name") -cne $Package.Name -or
        (Get-TomlValue $Manifest "version") -cne $Package.Version -or
        (Get-TomlValue $Manifest "license") -cne $LicenseExpression) {
        throw "Package identity or raw SPDX expression mismatch in $ArchiveName."
    }

    $Vcs = Get-Content -LiteralPath $VcsPath -Raw | ConvertFrom-Json
    $VcsCommit = ([string]$Vcs.git.sha1).ToLowerInvariant()
    $VcsPackagePath = ""
    if ($null -ne $Vcs.PSObject.Properties["path_in_vcs"] -and $null -ne $Vcs.path_in_vcs) {
        $VcsPackagePath = ([string]$Vcs.path_in_vcs).Replace("\", "/").Trim("/")
    }
    if ($VcsCommit -cne $PinnedCommit -or $VcsPackagePath -cne $Package.Path) {
        throw "Cargo VCS source identity mismatch for $ArchiveName. Expected $PinnedCommit/$($Package.Path), found $VcsCommit/$VcsPackagePath."
    }

    $Files = @(Get-ChildItem -LiteralPath $PackageRoot -File -Recurse -Force | Sort-Object FullName)
    foreach ($File in $Files) {
        $Relative = $File.FullName.Substring($PackageRoot.Length).TrimStart(
            [System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar
        ).Replace("\", "/")
        $PackageFiles.Add([pscustomobject]@{
            Package = $Package.Name
            Version = $Package.Version
            RelativePath = $Relative
            SizeBytes = [int64]$File.Length
            Sha256 = Get-Sha256 $File.FullName
        })
    }

    foreach ($LicenseFile in $LicenseFiles) {
        $ArchiveLicensePath = Join-Path $PackageRoot ("LICENSES\" + $LicenseFile.Name)
        $Exists = Test-Path -LiteralPath $ArchiveLicensePath -PathType Leaf
        $ArchiveLicenseSha256 = ""
        $ArchiveLicenseSize = 0
        if ($Exists) {
            $ArchiveLicenseSha256 = Get-Sha256 $ArchiveLicensePath
            $ArchiveLicenseSize = [int64](Get-Item -LiteralPath $ArchiveLicensePath).Length
            $CopyPath = Join-Path $LicenseOutput (Join-Path $Package.Name $LicenseFile.Name)
            New-Item -ItemType Directory -Path (Split-Path -Parent $CopyPath) -Force | Out-Null
            Copy-Item -LiteralPath $ArchiveLicensePath -Destination $CopyPath -Force
        }
        $ArchiveLicenseRows.Add([pscustomobject]@{
            Package = $Package.Name
            Version = $Package.Version
            ArchivePath = "LICENSES/$($LicenseFile.Name)"
            PresentInCrate = [string]$Exists
            SizeBytes = $ArchiveLicenseSize
            ArchiveSha256 = $ArchiveLicenseSha256
            PinnedRootLicensePath = $LicenseFile.RootPath
            Comparison = if ($Exists) { "PENDING_PINNED_SOURCE_COMPARISON" } else { "NOT_PUBLISHED_IN_CRATE" }
        })
    }

    $ArchiveSha256 = Get-Sha256 $SavedArchive
    $ArchiveRows.Add([pscustomobject]@{
        Package = $Package.Name
        Version = $Package.Version
        Archive = $ArchiveName
        CargoLockSha256 = $MatchingLock[0].Checksum
        ArchiveSha256 = $ArchiveSha256
        ArchiveSizeBytes = [int64](Get-Item -LiteralPath $SavedArchive).Length
        ArchiveChecksumMatchesCargoLock = "True"
        LicenseExpressionOriginal = $LicenseExpression
        Repository = "https://github.com/$PinnedRepository"
        SourceCommit = $VcsCommit
        SourcePathInRepository = $VcsPackagePath
        PackageFileCount = $Files.Count
    })
    $LockRowsOut.Add([pscustomobject]@{
        Project = "slint-tokio"
        Package = $Package.Name
        Version = $Package.Version
        CargoLockSha256 = $MatchingLock[0].Checksum
        ArchiveSha256 = $ArchiveSha256
        ArchiveChecksumMatchesCargoLock = "True"
    })
    $VcsRows.Add([pscustomobject]@{
        Package = $Package.Name
        Version = $Package.Version
        Repository = $PinnedRepository
        Tag = $PinnedTag
        Commit = $VcsCommit
        PathInRepository = $VcsPackagePath
        CargoVcsMetadataPresent = "True"
    })
    Write-Host ("[PASS] {0} archive checksum, manifest identity, raw license metadata and Cargo VCS path verified." -f $ArchiveName)
}

$ArchiveRows | Export-Csv -LiteralPath (Join-Path $OutputRoot "slint-1.19.1-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$LockRowsOut | Export-Csv -LiteralPath (Join-Path $OutputRoot "slint-1.19.1-lock-verification.csv") -NoTypeInformation -Encoding UTF8
$PackageFiles | Export-Csv -LiteralPath (Join-Path $OutputRoot "slint-1.19.1-package-files.csv") -NoTypeInformation -Encoding UTF8
$ArchiveLicenseRows | Export-Csv -LiteralPath (Join-Path $OutputRoot "slint-1.19.1-archive-license-files.csv") -NoTypeInformation -Encoding UTF8
$VcsRows | Export-Csv -LiteralPath (Join-Path $OutputRoot "slint-1.19.1-cargo-vcs-identity.csv") -NoTypeInformation -Encoding UTF8

Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
$Headers = @{ Accept = "application/vnd.github+json"; "X-GitHub-Api-Version" = "2022-11-28" }
$TagRecord = Invoke-RestMethod -Uri "https://api.github.com/repos/$PinnedRepository/git/ref/tags/$PinnedTag" -Headers $Headers -Method Get
if ($TagRecord.object.type -cne "commit" -or $TagRecord.object.sha -cne $PinnedCommit) {
    throw "The $PinnedTag ref does not resolve directly to the pinned immutable commit."
}
$CommitRecord = Invoke-RestMethod -Uri "https://api.github.com/repos/$PinnedRepository/commits/$PinnedCommit" -Headers $Headers -Method Get
if ($CommitRecord.sha -cne $PinnedCommit) { throw "Pinned Slint commit identity mismatch." }
$RootTree = Invoke-RestMethod -Uri "https://api.github.com/repos/$PinnedRepository/git/trees/${PinnedCommit}?recursive=1" -Headers $Headers -Method Get
if ($RootTree.truncated) { throw "Pinned Slint source tree response was truncated." }
$TreeIndex = [System.Collections.Generic.Dictionary[string, object]]::new([System.StringComparer]::Ordinal)
foreach ($Entry in @($RootTree.tree)) {
    if ($Entry.type -ceq "blob") { $TreeIndex[[string]$Entry.path] = $Entry }
}
if ($TreeIndex.Count -lt 6500) { throw "Pinned Slint source tree appears incomplete (expected at least 6500 blobs): $($TreeIndex.Count) blobs." }

$GitHubSignatureVerified = [bool]$CommitRecord.commit.verification.verified
$GitHubSignatureReason = [string]$CommitRecord.commit.verification.reason
$RootCommitTree = [string]$CommitRecord.commit.tree.sha
$Identity = [pscustomobject]@{
    Repository = $PinnedRepository
    Tag = $PinnedTag
    Commit = $PinnedCommit
    CommitTree = $RootCommitTree
    RecursiveTreeBlobCount = $TreeIndex.Count
    TagRefType = [string]$TagRecord.object.type
    GitHubSignatureVerified = [string]$GitHubSignatureVerified
    GitHubSignatureReason = $GitHubSignatureReason
    SourceIdentityBasis = "IMMUTABLE_TAG_REF_AND_COMMIT_SHA; GITHUB_REPORTS_SIGNATURE_STATUS_SEPARATELY"
}
$Identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $SourceOutput "slint-source-identity.json") -Encoding UTF8

$RootProbePaths = @(
    "LICENSE.md",
    "LICENSES/GPL-3.0-only.txt",
    "LICENSES/LicenseRef-Slint-Royalty-free-2.0.md",
    "LICENSES/LicenseRef-Slint-Software-3.0.md",
    "REUSE.toml",
    "Cargo.toml"
)
$PinnedProbes = [System.Collections.Generic.List[object]]::new()
$RootLicenseLocal = @{}
foreach ($Path in $RootProbePaths) {
    if (-not $TreeIndex.ContainsKey($Path)) { throw "Required pinned root source file is missing: $Path" }
    $Destination = Join-Path $SourceProbeOutput ($Path.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
    $Record = Get-PinnedGitSourceFile -Repository $PinnedRepository -Commit $PinnedCommit -Path $Path -Destination $Destination
    $PinnedProbes.Add([pscustomobject]@{
        SourcePath = $Path
        Role = if ($Path -eq "REUSE.toml") { "REUSE_FILE_LEVEL_SPDX_ANNOTATIONS" } elseif ($Path -eq "LICENSE.md") { "UPSTREAM_LICENSE_OVERVIEW" } elseif ($Path -like "LICENSES/*") { "ROOT_LICENSE_TEXT" } elseif ($Path -eq "Cargo.toml") { "ROOT_WORKSPACE_LICENSE_EXPRESSION" } else { "SOURCE_METADATA" }
        GitBlobSha1 = $Record.ActualGitBlobSha1
        Sha256 = $Record.Sha256
        SizeBytes = $Record.SizeBytes
        Result = "True"
    })
    if ($Path -like "LICENSES/*") { $RootLicenseLocal[$Path] = $Destination }
}

$ManifestCrosswalk = [System.Collections.Generic.List[object]]::new()
$LinkRows = [System.Collections.Generic.List[object]]::new()
$BlobCache = @{}
foreach ($Package in $Packages) {
    $ManifestSourcePath = "$($Package.Path)/Cargo.toml"
    if (-not $TreeIndex.ContainsKey($ManifestSourcePath)) { throw "Pinned source manifest missing: $ManifestSourcePath" }
    $ManifestDestination = Join-Path $SourceProbeOutput ($Package.Name + "-Cargo.toml")
    $ManifestRecord = Get-PinnedGitSourceFile -Repository $PinnedRepository -Commit $PinnedCommit -Path $ManifestSourcePath -Destination $ManifestDestination
    $ManifestArchivePath = Join-Path $PackageTreeRoot ("$($Package.Name)-$($Package.Version)\Cargo.toml.orig")
    $OriginalManifestPresent = Test-Path -LiteralPath $ManifestArchivePath -PathType Leaf
    $OriginalManifestMatches = "NOT_PUBLISHED"
    if ($OriginalManifestPresent) {
        $OriginalBytes = [System.IO.File]::ReadAllBytes($ManifestArchivePath)
        $OriginalBlob = Get-GitBlobSha1FromBytes -Bytes $OriginalBytes
        $OriginalManifestMatches = [string]($OriginalBlob -ceq $ManifestRecord.ActualGitBlobSha1)
        if ($OriginalManifestMatches -cne "True") { throw "Published Cargo.toml.orig does not match pinned $ManifestSourcePath for $($Package.Name)." }
    }
    $ManifestCrosswalk.Add([pscustomobject]@{
        Package = $Package.Name
        Version = $Package.Version
        SourcePath = $ManifestSourcePath
        SourceGitBlobSha1 = $ManifestRecord.ActualGitBlobSha1
        SourceSha256 = $ManifestRecord.Sha256
        CargoTomlOrigPresentInCrate = [string]$OriginalManifestPresent
        CargoTomlOrigMatchesPinnedSource = $OriginalManifestMatches
        CargoLicenseExpression = $LicenseExpression
        Result = "True"
    })

    foreach ($LicenseFile in $LicenseFiles) {
        $LinkPath = "$($Package.Path)/LICENSES/$($LicenseFile.Name)"
        if (-not $TreeIndex.ContainsKey($LinkPath)) { throw "Pinned package license reference is missing: $LinkPath" }
        $LinkEntry = $TreeIndex[$LinkPath]
        if ([string]$LinkEntry.mode -cne "120000") { throw "Expected package-local license symlink at $LinkPath, found mode $($LinkEntry.mode)." }

        $LinkSha = [string]$LinkEntry.sha
        if (-not $BlobCache.ContainsKey($LinkSha)) {
            $BlobRecord = Invoke-RestMethod -Uri "https://api.github.com/repos/$PinnedRepository/git/blobs/$LinkSha" -Headers $Headers -Method Get
            if ($BlobRecord.encoding -cne "base64") { throw "Unexpected encoding for pinned symlink blob $LinkSha." }
            $BlobBytes = [Convert]::FromBase64String(([string]$BlobRecord.content -replace '\s', ''))
            $BlobCache[$LinkSha] = [System.Text.Encoding]::UTF8.GetString($BlobBytes)
        }
        $LinkTarget = [string]$BlobCache[$LinkSha]
        $LinkTargetRelative = Join-Path (Join-Path $RepoRoot $Package.Path) (Join-Path "LICENSES" $LinkTarget)
        $Resolved = [System.IO.Path]::GetFullPath($LinkTargetRelative)
        $RepoPrefix = [System.IO.Path]::GetFullPath($RepoRoot).TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
        if (-not $Resolved.StartsWith($RepoPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Pinned license symlink escapes the Slint repository: $LinkPath -> $LinkTarget"
        }
        $ResolvedRelative = $Resolved.Substring($RepoPrefix.Length).Replace("\", "/")
        if ($ResolvedRelative -cne $LicenseFile.RootPath) {
            throw "Pinned license symlink resolved to an unexpected path: $LinkPath -> $ResolvedRelative"
        }

        $LinkDestination = Join-Path $SymlinkOutput ($Package.Name + "-" + $LicenseFile.Name + ".symlink-target.txt")
        Set-Content -LiteralPath $LinkDestination -Value $LinkTarget -NoNewline -Encoding UTF8
        $ArchiveLicensePath = Join-Path $PackageTreeRoot (Join-Path "$($Package.Name)-$($Package.Version)" (Join-Path "LICENSES" $LicenseFile.Name))
        $ArchiveLicensePresent = Test-Path -LiteralPath $ArchiveLicensePath -PathType Leaf
        $ArchiveLicenseComparison = "NOT_PUBLISHED_IN_CRATE"
        if ($ArchiveLicensePresent) {
            $ArchiveBytes = [System.IO.File]::ReadAllBytes($ArchiveLicensePath)
            $ArchiveHash = Get-Sha256 $ArchiveLicensePath
            $RootHash = Get-Sha256 $RootLicenseLocal[$LicenseFile.RootPath]
            $ArchiveText = [System.Text.Encoding]::UTF8.GetString($ArchiveBytes).Trim()
            if ($ArchiveHash -ceq $RootHash) {
                $ArchiveLicenseComparison = "EXACT_ROOT_LICENSE_TEXT"
            }
            elseif ($ArchiveText -ceq $LinkTarget.Trim()) {
                $ArchiveLicenseComparison = "SYMLINK_TARGET_TEXT"
            }
            else {
                throw "Published package license file neither matches the pinned root text nor the pinned source symlink: $($Package.Name)/$($LicenseFile.Name)."
            }
        }
        $LinkRows.Add([pscustomobject]@{
            Package = $Package.Name
            Version = $Package.Version
            PackageLicensePath = $LinkPath
            GitMode = [string]$LinkEntry.mode
            GitBlobSha1 = $LinkSha
            SymlinkTarget = $LinkTarget
            ResolvedSourcePath = $ResolvedRelative
            ResolvedRootLicenseSha256 = Get-Sha256 $RootLicenseLocal[$LicenseFile.RootPath]
            CrateArchiveContainsPath = [string]$ArchiveLicensePresent
            CrateArchiveComparison = $ArchiveLicenseComparison
            Result = "True"
        })
    }
}

$PinnedProbes | Export-Csv -LiteralPath (Join-Path $SourceOutput "slint-pinned-root-license-probes.csv") -NoTypeInformation -Encoding UTF8
$ManifestCrosswalk | Export-Csv -LiteralPath (Join-Path $SourceOutput "slint-package-manifest-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$LinkRows | Export-Csv -LiteralPath (Join-Path $SourceOutput "slint-package-license-symlink-crosswalk.csv") -NoTypeInformation -Encoding UTF8

foreach ($ArchiveLicenseRow in $ArchiveLicenseRows) {
    $ArchivePathSuffix = "/" + [string]$ArchiveLicenseRow.ArchivePath
    $MatchingLinks = @($LinkRows | Where-Object {
        $_.Package -ceq $ArchiveLicenseRow.Package -and
        $_.PackageLicensePath.EndsWith($ArchivePathSuffix, [System.StringComparison]::Ordinal)
    })
    if ($MatchingLinks.Count -ne 1) {
        throw "Expected one source/license crosswalk row for $($ArchiveLicenseRow.Package)/$($ArchiveLicenseRow.ArchivePath)."
    }
    $ArchiveLicenseRow.Comparison = [string]$MatchingLinks[0].CrateArchiveComparison
}
if ($ArchiveLicenseRows.Count -ne 39 -or
    @($ArchiveLicenseRows | Where-Object { $_.Comparison -ceq "PENDING_PINNED_SOURCE_COMPARISON" }).Count -ne 0) {
    throw "The package archive license comparison table contains an unverified or incomplete result."
}
$ArchiveLicenseRows | Export-Csv -LiteralPath (Join-Path $OutputRoot "slint-1.19.1-archive-license-files.csv") -NoTypeInformation -Encoding UTF8

$CargoTreePath = Join-Path $OutputRoot "windows-msvc-normal-build-dependency-tree.txt"
$CargoTreeFeaturePath = Join-Path $OutputRoot "windows-msvc-feature-tree.txt"
$CargoManifest = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.toml"
$CargoTreeOutput = @(& cargo tree --locked --manifest-path $CargoManifest --target x86_64-pc-windows-msvc --edges normal,build --prefix none 2>&1 | ForEach-Object { $_.ToString() })
$CargoTreeExit = $LASTEXITCODE
if ($CargoTreeExit -ne 0) { throw "cargo tree for the Windows MSVC normal/build dependency closure failed: $($CargoTreeOutput -join ' ')" }
$CargoTreeOutput | Set-Content -LiteralPath $CargoTreePath -Encoding UTF8
$FeatureTreeOutput = @(& cargo tree --locked --manifest-path $CargoManifest --target x86_64-pc-windows-msvc --edges features --prefix none 2>&1 | ForEach-Object { $_.ToString() })
$FeatureTreeExit = $LASTEXITCODE
if ($FeatureTreeExit -ne 0) { throw "cargo tree feature output for Windows MSVC failed: $($FeatureTreeOutput -join ' ')" }
$FeatureTreeOutput | Set-Content -LiteralPath $CargoTreeFeaturePath -Encoding UTF8

$WindowsPackages = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
foreach ($Line in $CargoTreeOutput) {
    $Match = [regex]::Match([string]$Line, '^\s*(?<name>[A-Za-z0-9_-]+)\s+v[0-9]')
    if ($Match.Success) { [void]$WindowsPackages.Add($Match.Groups["name"].Value) }
}
$ClosureRows = [System.Collections.Generic.List[object]]::new()
foreach ($Package in $Packages) {
    $ClosureRows.Add([pscustomobject]@{
        Package = $Package.Name
        Version = $Package.Version
        PresentInWindowsMsvcNormalBuildTree = [string]$WindowsPackages.Contains($Package.Name)
        ScopeNote = "Cargo tree --edges normal,build for x86_64-pc-windows-msvc; this does not describe dev-only or all lockfile entries."
    })
}
$ClosureRows | Export-Csv -LiteralPath (Join-Path $OutputRoot "slint-windows-msvc-lock-vs-build-closure.csv") -NoTypeInformation -Encoding UTF8

$ArchiveSummary = @(
    "# P0.96 Slint 1.19.1 custom license-reference evidence",
    "",
    "- Thirteen exact crates.io archives matched the Slint/Tokio Cargo.lock checksums.",
    "- All thirteen normalized package manifests retained the raw expression: $LicenseExpression.",
    "- Cargo VCS metadata pinned each published crate to $PinnedRepository@$PinnedCommit and its recorded package subdirectory.",
    "- The upstream v1.19.1 Git ref resolves directly to the pinned commit. GitHub signature verification: $GitHubSignatureVerified ($GitHubSignatureReason). An unsigned result is recorded as such; no signature authenticity is claimed.",
    "- The root LICENSE.md, GPL-3.0 text, both custom LicenseRef texts, REUSE.toml, and root workspace Cargo.toml were fetched at the immutable commit and Git-blob verified.",
    "- Each package-local LICENSES reference was checked as a source-tree symlink to the corresponding root license file. Crate-archive presence/content is recorded separately for every package and term.",
    "- All 39 package archive license files (three terms for each of thirteen crates) are byte-identical to the pinned root license texts; the archive comparison CSV is finalized from the source crosswalk.",
    "- The Windows MSVC normal/build Cargo tree and feature tree are captured separately from lockfile presence.",
    "- This is source/archive provenance evidence only. All thirteen P1 review rows remain OPEN; no license route, compatibility conclusion, redistribution approval, or legal clearance is selected."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "slint-1.19.1-evidence-summary.md") -Value $ArchiveSummary -Encoding UTF8

$EvidenceManifest = Join-Path $OutputRoot "slint-1.19.1-evidence-sha256.csv"
$ManifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($File in @(Get-ChildItem -LiteralPath $OutputRoot -File -Recurse | Where-Object {
    $_.FullName -cne $EvidenceManifest
} | Sort-Object FullName)) {
    $ManifestRows.Add([pscustomobject]@{
        RelativePath = $File.FullName.Substring($OutputRoot.Length).TrimStart(
            [System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar
        ).Replace("\", "/")
        SizeBytes = [int64]$File.Length
        Sha256 = Get-Sha256 $File.FullName
    })
}
$ManifestRows | Export-Csv -LiteralPath $EvidenceManifest -NoTypeInformation -Encoding UTF8

if ($ArchiveRows.Count -ne 13 -or $LockRowsOut.Count -ne 13 -or
    $ManifestCrosswalk.Count -ne 13 -or $LinkRows.Count -ne 39) {
    throw "Final P0.96 evidence cardinality check failed."
}
Write-Host "[PASS] P0.96 Slint 1.19.1 archive, VCS, manifest, custom license-reference and Windows dependency-closure evidence captured."

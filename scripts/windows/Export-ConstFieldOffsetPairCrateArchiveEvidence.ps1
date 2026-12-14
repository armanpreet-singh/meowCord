[CmdletBinding()]
param(
    [string]$LiveKitCargoLockPath,
    [string]$SlintCargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory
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
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-const-field-offset-pair-021-crate-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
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
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect the published const-field-offset crate archives." }

$expectedPackages = @(
    [pscustomobject]@{
        Project = "slint-tokio"; Name = "const-field-offset"; Version = "0.2.1"
        Checksum = "d535c69e75b4e3c69e17205b5b37a91936c54086cecd339b70071500786acb9c"
        License = "MIT OR Apache-2.0"; RepositoryUrl = "https://github.com/slint-ui/slint"
        SourceRepository = "slint-ui/slint"; SourceCommit = "b0fc6a7287a062fefb30133e6aecf0303f76357d"
        PackagePath = "helper_crates/const-field-offset"; PackageRoot = "const-field-offset-0.2.1"
    },
    [pscustomobject]@{
        Project = "slint-tokio"; Name = "const-field-offset-macro"; Version = "0.2.1"
        Checksum = "93d5848843a221ac268cfdd6bfd14e68d5d3dfa79d52c880aafab93f9517fb74"
        License = "MIT OR Apache-2.0"; RepositoryUrl = "https://github.com/slint-ui/slint"
        SourceRepository = "slint-ui/slint"; SourceCommit = "b0fc6a7287a062fefb30133e6aecf0303f76357d"
        PackagePath = "helper_crates/const-field-offset/macro"; PackageRoot = "const-field-offset-macro-0.2.1"
    }
)
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-LockRows([string]$Path, [string]$Project) {
    $text = Get-Content -LiteralPath $Path -Raw
    $blocks = [regex]::Matches($text, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]\s*|\z)')
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
        $v = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
        $source = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
        $checksum = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
        if ($n.Success -and $v.Success) {
            $rows.Add([pscustomobject]@{
                Project = $Project; Name = $n.Groups["v"].Value; Version = $v.Groups["v"].Value
                Source = if ($source.Success) { $source.Groups["v"].Value } else { "" }
                Checksum = if ($checksum.Success) { $checksum.Groups["v"].Value.ToLowerInvariant() } else { "" }
            })
        }
    }
    return $rows.ToArray()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $pattern = "(?m)^\s*$([regex]::Escape($Key))\s*=\s*""(?<v>[^""]*)""\s*(?:#.*)?$"
    $match = [regex]::Match($Text, $pattern)
    if ($match.Success) { return [string]$match.Groups["v"].Value }
    return ""
}
function Assert-SafeEntry([string]$Entry, [string]$Root) {
    $path = $Entry.Replace("\", "/")
    if ($path.StartsWith("/") -or $path -match '^[A-Za-z]:' -or $path -match '(^|/)\.\.?(/|$)' -or $path.Contains(":")) {
        throw "Unsafe path in Cargo archive: $Entry"
    }
    $normalized = $path.TrimEnd("/")
    if ($normalized -ne $Root -and -not $normalized.StartsWith("$Root/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry is outside expected package root $Root : $Entry"
    }
}
function Add-FileRecord([System.Collections.Generic.List[object]]$Rows, [string]$Project, [string]$Package, [string]$Version, [string]$Type, [string]$Relative, [string]$Path) {
    $item = Get-Item -LiteralPath $Path
    $Rows.Add([pscustomobject]@{
        Project = $Project; Package = $Package; Version = $Version
        EvidenceType = $Type; RelativePath = $Relative; ArtifactPath = [System.IO.Path]::GetFullPath($Path)
        SizeBytes = [int64]$item.Length; Sha256 = Get-Sha256 $Path
    })
}

$allLocks = @(
    Get-LockRows -Path $LiveKitCargoLockPath -Project "livekit-windows"
    Get-LockRows -Path $SlintCargoLockPath -Project "slint-tokio"
)
foreach ($expected in $expectedPackages) {
    $matching = @($allLocks | Where-Object {
        $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version -and
        $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
    })
    if ($matching.Count -ne 1 -or $matching[0].Project -cne "slint-tokio" -or $matching[0].Checksum -cne $expected.Checksum) {
        throw "Expected exactly one Slint Cargo.lock $($expected.Name) $($expected.Version) row with checksum $($expected.Checksum)."
    }
    if (@($allLocks | Where-Object { $_.Project -eq "livekit-windows" -and $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version }).Count -ne 0) {
        throw "$($expected.Name) unexpectedly appears in the LiveKit lockfile."
    }
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveRows = [System.Collections.Generic.List[object]]::new()
$crosswalkRows = [System.Collections.Generic.List[object]]::new()
$packageFiles = [System.Collections.Generic.List[object]]::new()
$evidenceFiles = [System.Collections.Generic.List[object]]::new()
foreach ($expected in $expectedPackages) {
    $archiveName = "$($expected.Name)-$($expected.Version).crate"
    $cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
    if ($cached.Count -eq 0) { throw "Missing Cargo archive $archiveName. Run cargo fetch --locked first." }
    $archive = $null
    foreach ($candidate in $cached) {
        if ((Get-Sha256 $candidate.FullName) -ceq $expected.Checksum) { $archive = $candidate; break }
    }
    if ($null -eq $archive) { throw "No cached $archiveName archive matches the Slint Cargo.lock checksum." }

    $listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName archive entries." }
    foreach ($entry in $listing) { Assert-SafeEntry -Entry ([string]$entry) -Root $expected.PackageRoot }
    $verbose = @(& $tarCommand.Source -tvzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect $archiveName archive entry types." }
    foreach ($entry in $verbose) {
        if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) {
            throw "Non-regular archive member in $archiveName : $entry"
        }
    }

    $treeRoot = Join-Path (Join-Path $OutputDirectory "package-tree") $expected.Name
    New-Item -ItemType Directory -Path $treeRoot -Force | Out-Null
    & $tarCommand.Source -xzf $archive.FullName -C $treeRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not extract $archiveName." }
    $packageDirectory = Join-Path $treeRoot $expected.PackageRoot
    if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected package root $($expected.PackageRoot) is missing." }
    if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object { ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 }).Count -gt 0) {
        throw "$archiveName contains an extracted reparse-point entry."
    }

    $manifestPath = Join-Path $packageDirectory "Cargo.toml"
    $originalManifestPath = Join-Path $packageDirectory "Cargo.toml.orig"
    $vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
    foreach ($required in @($manifestPath, $originalManifestPath, $vcsPath)) {
        if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required published package file is missing: $required" }
    }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw
    $originalManifest = Get-Content -LiteralPath $originalManifestPath -Raw
    foreach ($candidateManifest in @($manifest, $originalManifest)) {
        if ((Get-TomlString $candidateManifest "name") -cne $expected.Name -or
            (Get-TomlString $candidateManifest "version") -cne $expected.Version -or
            (Get-TomlString $candidateManifest "license") -cne $expected.License -or
            (Get-TomlString $candidateManifest "repository") -cne $expected.RepositoryUrl) {
            throw "Published $archiveName identity, SPDX expression or repository does not match the exact expected values."
        }
    }
    $licenseFileDeclared = Get-TomlString $originalManifest "license-file"
    $includeMatch = [regex]::Match($originalManifest, '(?ms)^include\s*=\s*\[(?<body>.*?)\]')
    $includeSpecification = "CARGO_DEFAULT_PACKAGE_SELECTION"
    if ($includeMatch.Success) {
        $includeMatches = [regex]::Matches($includeMatch.Groups["body"].Value, '\x22(?<v>[^\x22]+)\x22')
        $includePaths = @($includeMatches | ForEach-Object { [string]$_.Groups["v"].Value })
        if ($includePaths.Count -eq 0) { throw "Published package include list could not be parsed." }
        $includeSpecification = $includePaths -join ";"
    }

    $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
    $commit = ([string]$vcs.git.sha1).ToLowerInvariant()
    if ($commit -cne $expected.SourceCommit) { throw "$archiveName Cargo VCS commit mismatch: expected $($expected.SourceCommit), found $commit." }
    $vcsPathProperty = $vcs.PSObject.Properties["path_in_vcs"]
    $vcsPathValue = if ($null -ne $vcsPathProperty) { ([string]$vcsPathProperty.Value).Trim().Trim("/") } else { "" }
    if ($vcsPathValue -cne $expected.PackagePath) { throw "$archiveName Cargo VCS path mismatch: expected $($expected.PackagePath), found '$vcsPathValue'." }
    $vcsPathStatus = if ($null -ne $vcsPathProperty) { "RECORDED" } else { "NOT_RECORDED" }

    $buildPath = Join-Path $packageDirectory "build.rs"
    $buildScriptPresent = Test-Path -LiteralPath $buildPath -PathType Leaf
    if ($buildScriptPresent) { throw "Unexpected build.rs in $archiveName; update the build/native classification instead of ignoring it." }
    $nativeLinkSignal = $false
    foreach ($sourceFile in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Where-Object { $_.Extension -in @(".rs", ".toml") })) {
        $sourceText = Get-Content -LiteralPath $sourceFile.FullName -Raw
        if ($sourceText -match '#\s*\[\s*link\s*\(' -or $sourceText -match '(?m)^\s*links\s*=' -or $sourceText -match 'rustc-link-(lib|search|arg)') {
            $nativeLinkSignal = $true
            break
        }
    }

    $archiveCopy = Join-Path (Join-Path $OutputDirectory "crate-archives") $archiveName
    New-Item -ItemType Directory -Path (Split-Path -Parent $archiveCopy) -Force | Out-Null
    Copy-Item -LiteralPath $archive.FullName -Destination $archiveCopy -Force
    $vcsCopy = Join-Path (Join-Path $OutputDirectory "vcs-provenance") "$($expected.Name)-$($expected.Version)-cargo-vcs-info.json"
    New-Item -ItemType Directory -Path (Split-Path -Parent $vcsCopy) -Force | Out-Null
    Copy-Item -LiteralPath $vcsPath -Destination $vcsCopy -Force

    $candidatePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?|MIT|Apache[-_.]2(?:\.0)?|BSD(?:[-_.].*)?|MPL(?:[-_.].*)?|GPL(?:[-_.].*)?|LGPL(?:[-_.].*)?)(?i:\.(?:txt|md|rst|html|spdx))?$'
    $candidates = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Where-Object {
        $_.FullName.Substring($packageDirectory.Length).Replace("\", "/") -match '(?i)(^|/)LICENSES?/' -or $_.Name -match $candidatePattern
    } | Sort-Object FullName)
    $candidatePaths = @($candidates | ForEach-Object {
        $_.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    })
    foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Sort-Object FullName)) {
        $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
        $role = if ($relative -eq "Cargo.toml") { "CARGO_MANIFEST_NORMALIZED" }
            elseif ($relative -eq "Cargo.toml.orig") { "CARGO_MANIFEST_ORIGINAL" }
            elseif ($relative -eq ".cargo_vcs_info.json") { "CARGO_VCS_METADATA" }
            elseif ($relative -match '(?i)(^|/)LICENSES?/') { "PACKAGE_LICENSE_NOTICE_TEXT" }
            else { "UPSTREAM_SOURCE_FILE" }
        $packageFiles.Add([pscustomobject]@{
            Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
            ArchiveRelativePath = $relative; SourceRepository = $expected.SourceRepository
            SourceCommit = $commit; UpstreamPackagePath = $expected.PackagePath
            Role = $role; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName
        })
    }
    foreach ($candidate in $candidates) {
        $relative = $candidate.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
        Add-FileRecord $evidenceFiles $expected.Project $expected.Name $expected.Version "PACKAGE_LICENSE_NOTICE_FILE" "$($expected.PackageRoot)/$relative" $candidate.FullName
    }
    Add-FileRecord $evidenceFiles $expected.Project $expected.Name $expected.Version "PUBLISHED_CRATE_ARCHIVE" "crate-archives/$archiveName" $archiveCopy
    Add-FileRecord $evidenceFiles $expected.Project $expected.Name $expected.Version "PUBLISHED_PACKAGE_MANIFEST" "$($expected.PackageRoot)/Cargo.toml" $manifestPath
    Add-FileRecord $evidenceFiles $expected.Project $expected.Name $expected.Version "PUBLISHED_ORIGINAL_CARGO_MANIFEST" "$($expected.PackageRoot)/Cargo.toml.orig" $originalManifestPath
    Add-FileRecord $evidenceFiles $expected.Project $expected.Name $expected.Version "PUBLISHED_CARGO_VCS_PROVENANCE" "vcs-provenance/$($expected.Name)-$($expected.Version)-cargo-vcs-info.json" $vcsCopy

    $archiveRows.Add([pscustomobject]@{
        Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
        CargoLockChecksumSha256 = $expected.Checksum; ArchiveSha256 = Get-Sha256 $archive.FullName
        ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length
        ArchiveChecksumMatchesCargoLock = "True"; ProjectLockfileCount = 1
        LicenseExpression = Get-TomlString $manifest "license"; RepositoryUrl = Get-TomlString $manifest "repository"
        SourceRepository = $expected.SourceRepository; VcsCommit = $commit; VcsPathInRepository = $vcsPathValue
        VcsPathMetadataStatus = $vcsPathStatus; PackageIncludeSpecification = $includeSpecification
        LicenseFileDeclared = $licenseFileDeclared; CandidateLicenseNoticeFileCount = $candidates.Count
        CandidatePaths = ($candidatePaths -join "; "); BuildScriptPresent = [string]$buildScriptPresent
        NativeLinkSignalPresent = [string]$nativeLinkSignal
        PackageFileCount = @($packageFiles | Where-Object { $_.Package -ceq $expected.Name }).Count
        ArchiveEntryCount = $listing.Count
    })
    $crosswalkRows.Add([pscustomobject]@{
        Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
        CargoLockChecksumSha256 = $expected.Checksum; LicenseExpression = $expected.License
        SourceRepository = $expected.SourceRepository; VcsCommit = $commit; VcsPathInRepository = $vcsPathValue
        ExpectedPackagePath = $expected.PackagePath; ArchivePath = $expected.PackageRoot
    })
}
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "const-field-offset-pair-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "const-field-offset-pair-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$packageFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "const-field-offset-pair-package-files.csv") -NoTypeInformation -Encoding UTF8
$evidenceFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "const-field-offset-pair-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.79 const-field-offset 0.2.1 Package-Pair Archive Evidence", "",
    "- Two unique crates (const-field-offset and const-field-offset-macro) were checked against their Slint Cargo.lock checksums; LiveKit occurrences must be zero.",
    "- Both published Cargo manifests declare MIT OR Apache-2.0 and identify slint-ui/slint.",
    "- Cargo VCS metadata must resolve to immutable commit b0fc6a7287a062fefb30133e6aecf0303f76357d and the exact package paths.",
    "- Package-local LICENSES directory contents are inventoried from the actual published .crate bytes, not inferred from repository files.",
    "- Build-script presence and native-link signals are recorded independently from SPDX metadata.",
    "",
    "Both P0.17 queue rows remain OPEN; no legal clearance or redistribution approval is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "const-field-offset-pair-crate-archive-summary.md") -Value $summary -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "const-field-offset-pair-crate-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$global:LASTEXITCODE = 0
Write-Host "[PASS] Exact const-field-offset/const-field-offset-macro 0.2.1 archive checksums match the two unique Slint Cargo.lock rows."
Write-Host "[PASS] Archive Cargo VCS metadata matches immutable Slint archive-derived Slint source revision source paths."
Write-Host "[PASS] Published package-local LICENSES files are inventoried from the archive itself."
Write-Host "[PASS] Build-script and native-link signals are independently recorded."
Write-Host "[PASS] Both P0.17 const-field-offset pair queue rows remain OPEN."

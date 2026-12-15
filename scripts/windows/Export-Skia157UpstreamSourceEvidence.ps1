[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-skia-0.157.0-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-skia-0.157.0-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$expectedRustSkiaRepository = "rust-skia/rust-skia"
$expectedRustSkiaCommit = "30669978c3f39a73e8a7ac74eead8d414eb1891d"
$expectedSkiaRepository = "rust-skia/skia"
$expectedSkiaCommit = "6a8fe80eadfac737c12e64229a1b9530bc78f3d1"
$expectedSkiaTag = "m157.2"
$releaseTag = "0.157.0"
$expectedWindowsAsset = "skia-binaries-30669978c3f39a73e8a7-x86_64-pc-windows-msvc-d3d-ganesh-gl-jpegd-jpege-pdf.tar.gz"
$expectedWindowsAssetSize = [int64]9857451
$expectedWindowsAssetSha256 = "68983371dd59129d771ba798e0e5ed280a7ce5c470f4f4ef40bc4f532daf4ebd"

$archiveRows = [System.Collections.Generic.List[object]]::new()
$packageRowsByName = @{}
foreach ($name in @("skia-bindings", "skia-safe")) {
    $archiveCsv = Join-Path (Join-Path $ArchiveEvidenceDirectory $name) "crate-archive.csv"
    $packageCsv = Join-Path (Join-Path $ArchiveEvidenceDirectory $name) "package-files.csv"
    foreach ($requiredPath in @($archiveCsv, $packageCsv)) {
        if (-not (Test-Path -LiteralPath $requiredPath -PathType Leaf)) { throw "Required P0.82 archive evidence is missing: $requiredPath" }
    }
    $rows = @(Import-Csv -LiteralPath $archiveCsv)
    if ($rows.Count -ne 1 -or $rows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
        $rows[0].LicenseExpression -cne "MIT" -or
        $rows[0].VcsCommit -cne $expectedRustSkiaCommit) {
        throw "P0.82 archive identity is invalid for $name."
    }
    $archiveRows.Add($rows[0])
    $packageRowsByName[$name] = @(Import-Csv -LiteralPath $packageCsv)
}
if ($archiveRows.Count -ne 2) { throw "Expected exactly two P0.82 Skia archive records." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$contextRoot = Join-Path $OutputDirectory "upstream-context"
$packageContextRoot = Join-Path $OutputDirectory "package-context"
foreach ($directory in @($upstreamFilesRoot, $contextRoot, $packageContextRoot)) {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
}
$crosswalkRows = [System.Collections.Generic.List[object]]::new()
$upstreamEvidenceRows = [System.Collections.Generic.List[object]]::new()
$packageContextRows = [System.Collections.Generic.List[object]]::new()
$sourceFileRows = [System.Collections.Generic.List[object]]::new()

function Add-SourceRecord([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination, [string]$EvidenceType, [string]$PackageName, [string]$ArchivePath, [string]$ArchiveSha256, [Nullable[long]]$ArchiveSize) {
    $source = Get-PinnedGitSourceFile -Repository $Repository -Commit $Commit -Path $Path -Destination $Destination
    $sourceFileRows.Add([pscustomobject]@{
        Repository = $Repository; Commit = $Commit; SourcePath = $Path
        EvidenceType = $EvidenceType; Package = $PackageName; ArchivePath = $ArchivePath
        ExpectedGitBlobSha1 = $source.ExpectedGitBlobSha1; ActualGitBlobSha1 = $source.ActualGitBlobSha1
        SizeBytes = $source.SizeBytes; Sha256 = $source.Sha256
        ArchiveSizeBytes = if ($null -ne $ArchiveSize) { [string]$ArchiveSize } else { "" }
        ArchiveSha256 = $ArchiveSha256; ArchiveMatchesSource = if (-not [string]::IsNullOrWhiteSpace($ArchiveSha256)) { "True" } else { "CONTEXT_ONLY" }
        RawUrl = $source.RawUrl; EvidencePath = $Destination
    })
    $upstreamEvidenceRows.Add([pscustomobject]@{
        EvidenceType = $EvidenceType; Repository = $Repository; Commit = $Commit; SourcePath = $Path
        Package = $PackageName; ArchivePath = $ArchivePath; SizeBytes = $source.SizeBytes
        Sha256 = $source.Sha256; GitBlobSha1 = $source.ActualGitBlobSha1
        ArchiveMatchesSource = if (-not [string]::IsNullOrWhiteSpace($ArchiveSha256)) { "True" } else { "CONTEXT_ONLY" }
        RawUrl = $source.RawUrl
    })
    if (-not [string]::IsNullOrWhiteSpace($ArchiveSha256)) {
        if ($source.Sha256 -cne $ArchiveSha256 -or $source.SizeBytes -ne [int64]$ArchiveSize) {
            throw "Published package member '$ArchivePath' does not match pinned source '$Repository/$Path'."
        }
    }
    return $source
}

try {
    foreach ($packageName in @("skia-bindings", "skia-safe")) {
        $archiveRow = @($archiveRows | Where-Object Package -ceq $packageName)[0]
        foreach ($row in $packageRowsByName[$packageName]) {
            $archiveRelativePath = ([string]$row.ArchiveRelativePath).Replace("\", "/")
            if ($archiveRelativePath.StartsWith("/") -or $archiveRelativePath -match '(^|/)\.\.?(/|$)' -or $archiveRelativePath.Contains(":")) {
                throw "Unsafe archive-relative source path: $archiveRelativePath"
            }
            if ($packageName -eq "skia-bindings" -and $archiveRelativePath -ceq "bindings_docs.rs") {
                if ($row.Role -cne "GENERATED_PUBLISHED_BINDINGS_DOCS" -or $archiveRow.VcsDirty -cne "True") {
                    throw "bindings_docs.rs must be a generated published member associated with Cargo VCS dirty=true."
                }
                $packageTree = Join-Path (Join-Path $ArchiveEvidenceDirectory $packageName) "package-tree"
                $packageRootPath = Join-Path $packageTree "$packageName-0.157.0"
                $generatedDocsPath = Join-Path $packageRootPath "bindings_docs.rs"
                if (-not (Test-Path -LiteralPath $generatedDocsPath -PathType Leaf)) { throw "Published generated bindings_docs.rs evidence file is missing." }
                $generatedDocsText = Get-Content -LiteralPath $generatedDocsPath -Raw
                if ($generatedDocsText -notmatch '(?m)^/\* automatically generated by rust-bindgen 0\.73\.2 \*/') {
                    throw "Published bindings_docs.rs does not identify rust-bindgen 0.73.2 in its generated header."
                }
                $packageContextRows.Add([pscustomobject]@{
                    Package = $packageName; Version = "0.157.0"; ArchivePath = $archiveRelativePath
                    Role = "GENERATED_PUBLISHED_BINDINGS_DOCS"; Status = "GENERATED_BY_PINNED_PUBLISH_RECIPE_NOT_UPSTREAM_GIT_BLOB"
                    SourceRepository = $expectedRustSkiaRepository; SourceCommit = $expectedRustSkiaCommit
                    PackagePathInRepository = $archiveRow.VcsPathInRepository; SourcePath = ""
                    GitBlobSha1 = ""; ArchiveSizeBytes = [int64]$row.SizeBytes
                    ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
                    GeneratedBy = "rust-bindgen"; GeneratorVersion = "0.73.2"; VcsDirty = $archiveRow.VcsDirty
                })
                continue
            }
            if ($row.Role -in @("CARGO_MANIFEST_NORMALIZED", "CARGO_VCS_METADATA", "PACKAGE_GENERATED_LOCKFILE_CONTEXT")) {
                $status = if ($row.Role -eq "PACKAGE_GENERATED_LOCKFILE_CONTEXT") { "GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE" } else { "GENERATED_PACKAGE_METADATA" }
                $packageContextRows.Add([pscustomobject]@{
                    Package = $packageName; Version = "0.157.0"; ArchivePath = $archiveRelativePath; Role = $row.Role
                    Status = $status; SourceRepository = $expectedRustSkiaRepository; SourceCommit = $expectedRustSkiaCommit
                    PackagePathInRepository = $archiveRow.VcsPathInRepository; SourcePath = ""
                    GitBlobSha1 = ""; ArchiveSizeBytes = [int64]$row.SizeBytes; ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
                    GeneratedBy = ""; GeneratorVersion = ""; VcsDirty = $archiveRow.VcsDirty
                })
                continue
            }
            $sourceRelativePath = if ($archiveRelativePath -eq "Cargo.toml.orig") { "Cargo.toml" } else { $archiveRelativePath }
            $sourcePath = "$($archiveRow.VcsPathInRepository)/$sourceRelativePath"
            $safeName = $packageName + "-" + ($archiveRelativePath -replace '[^A-Za-z0-9_.-]', '_')
            $destination = Join-Path $upstreamFilesRoot $safeName
            $source = Add-SourceRecord -Repository $expectedRustSkiaRepository -Commit $expectedRustSkiaCommit -Path $sourcePath -Destination $destination -EvidenceType "PUBLISHED_PACKAGE_SOURCE_FILE" -PackageName $packageName -ArchivePath $archiveRelativePath -ArchiveSha256 ([string]$row.Sha256).ToLowerInvariant() -ArchiveSize ([Nullable[long]]([int64]$row.SizeBytes))
            $crosswalkRows.Add([pscustomobject]@{
                Project = "slint-tokio"; Package = $packageName; Version = "0.157.0"
                ArchivePath = $archiveRelativePath; SourceRepository = $expectedRustSkiaRepository
                SourceCommit = $expectedRustSkiaCommit; PackagePathInRepository = $archiveRow.VcsPathInRepository
                SourcePath = $sourcePath; Role = $row.Role; ArchiveSizeBytes = [int64]$row.SizeBytes
                SourceSizeBytes = $source.SizeBytes; ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
                SourceSha256 = $source.Sha256; ExpectedGitBlobSha1 = $source.ExpectedGitBlobSha1
                ActualGitBlobSha1 = $source.ActualGitBlobSha1; ArchiveMatchesPinnedSource = "True"
            })
        }
    }
    if ($crosswalkRows.Count -eq 0 -or @($crosswalkRows | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -gt 0) {
        throw "One or more published Skia crate source members failed exact pinned Git crosswalk."
    }

    $rustSkiaContext = @(
        [pscustomobject]@{ Path = "Cargo.toml"; Type = "RUST_SKIA_WORKSPACE_MANIFEST_CONTEXT" },
        [pscustomobject]@{ Path = "justfile"; Type = "SKIA_DOCS_BINDINGS_PUBLISH_WORKFLOW" },
        [pscustomobject]@{ Path = ".gitmodules"; Type = "SKIA_SUBMODULE_DECLARATION" },
        [pscustomobject]@{ Path = "LICENSE"; Type = "RUST_SKIA_MIT_LICENSE_CONTEXT" },
        [pscustomobject]@{ Path = "skia-bindings/Cargo.toml"; Type = "SKIA_BINDINGS_ORIGINAL_MANIFEST_CONTEXT" },
        [pscustomobject]@{ Path = "skia-safe/Cargo.toml"; Type = "SKIA_SAFE_ORIGINAL_MANIFEST_CONTEXT" },
        [pscustomobject]@{ Path = "skia-bindings/build.rs"; Type = "SKIA_BUILD_SCRIPT_CONTEXT" },
        [pscustomobject]@{ Path = "skia-bindings/build_support/binaries_config.rs"; Type = "SKIA_NATIVE_LINK_CONFIGURATION" },
        [pscustomobject]@{ Path = "skia-bindings/build_support/cargo.rs"; Type = "SKIA_CARGO_TARGET_AND_CRT_MODE" },
        [pscustomobject]@{ Path = "skia-bindings/build_support/features.rs"; Type = "SKIA_FEATURE_KEY_DEFINITIONS" },
        [pscustomobject]@{ Path = "skia-bindings/build_support/binary_cache.rs"; Type = "SKIA_BINARY_CACHE_MODULE" },
        [pscustomobject]@{ Path = "skia-bindings/build_support/binary_cache/binaries.rs"; Type = "SKIA_BINARY_CACHE_KEY_AND_ARCHIVE_LAYOUT" },
        [pscustomobject]@{ Path = "skia-bindings/build_support/binary_cache/download.rs"; Type = "SKIA_BINARY_CACHE_DOWNLOAD_SOURCE" },
        [pscustomobject]@{ Path = "skia-bindings/build_support/binary_cache/env.rs"; Type = "SKIA_BINARY_CACHE_ENVIRONMENT_OVERRIDES" },
        [pscustomobject]@{ Path = "skia-bindings/build_support/binary_cache/git.rs"; Type = "SKIA_BINARY_CACHE_GIT_REVISION" },
        [pscustomobject]@{ Path = "skia-bindings/build_support/binary_cache/utils.rs"; Type = "SKIA_BINARY_CACHE_DOWNLOAD_IMPLEMENTATION" }
    )
    $rustContextByPath = @{}
    foreach ($item in $rustSkiaContext) {
        $destination = Join-Path $contextRoot ("rust-skia-" + ($item.Path -replace '[^A-Za-z0-9_.-]', '_'))
        $source = Add-SourceRecord -Repository $expectedRustSkiaRepository -Commit $expectedRustSkiaCommit -Path $item.Path -Destination $destination -EvidenceType $item.Type -PackageName "" -ArchivePath "" -ArchiveSha256 "" -ArchiveSize $null
        $rustContextByPath[$item.Path] = $destination
    }

    $manifestText = Get-Content -LiteralPath $rustContextByPath["skia-bindings/Cargo.toml"] -Raw
    $workspaceText = Get-Content -LiteralPath $rustContextByPath["Cargo.toml"] -Raw
    $gitmodulesText = Get-Content -LiteralPath $rustContextByPath[".gitmodules"] -Raw
    $rustLicenseText = Get-Content -LiteralPath $rustContextByPath["LICENSE"] -Raw
    $justfileText = Get-Content -LiteralPath $rustContextByPath["justfile"] -Raw
    $bindingsBuildText = Get-Content -LiteralPath $rustContextByPath["skia-bindings/build.rs"] -Raw
    if ($manifestText -notmatch '(?m)^\s*version\s*=\s*"0\.157\.0"\s*$' -or
        $manifestText -notmatch '(?m)^\s*license\s*=\s*"MIT"\s*$' -or
        $manifestText -notmatch '(?m)^\s*build\s*=\s*"build\.rs"\s*$' -or
        $manifestText -notmatch '(?m)^\s*links\s*=\s*"skia"\s*$' -or
        $manifestText -notmatch '(?m)^\s*skia\s*=\s*"m157\.2"\s*$' -or
        $manifestText -notmatch '(?m)^\s*default\s*=\s*\["binary-cache",\s*"embed-icudtl",\s*"pdf"\]\s*$') {
        throw "Pinned skia-bindings source manifest did not match version, MIT, native build, submodule or default feature assertions."
    }
    if ($workspaceText -notmatch '(?m)^\[workspace\]' -or
        $gitmodulesText -notmatch '(?ms)\[submodule "skia"\].*?path\s*=\s*skia-bindings/skia.*?url\s*=\s*https://github\.com/rust-skia/skia\.git') {
        throw "Pinned rust-skia workspace or Skia submodule declaration mismatch."
    }
    if ($rustLicenseText -notmatch '(?m)^\s*MIT License\s*    $tempGit = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-skia157-gitlink-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tempGit -Force | Out-Null
    try {
        & git -C $tempGit init --quiet
        if ($LASTEXITCODE -ne 0) { throw "Could not initialize temporary rust-skia Git verification store." }
        & git -C $tempGit fetch --quiet --no-tags --depth=1 "https://github.com/$expectedRustSkiaRepository.git" $expectedRustSkiaCommit
        if ($LASTEXITCODE -ne 0) { throw "Could not fetch pinned rust-skia commit for gitlink verification." }
        $gitlinkOutput = @(& git -C $tempGit ls-tree $expectedRustSkiaCommit "skia-bindings/skia" 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0 -or $gitlinkOutput.Count -ne 1 -or $gitlinkOutput[0] -notmatch '^160000 commit 6a8fe80eadfac737c12e64229a1b9530bc78f3d1\s+skia-bindings/skia$') {
            throw "rust-skia source tree does not pin the expected Skia submodule commit."
        }
        $remoteTagOutput = @(& git ls-remote --tags "https://github.com/$expectedSkiaRepository.git" "refs/tags/$expectedSkiaTag" 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0 -or $remoteTagOutput.Count -ne 1 -or $remoteTagOutput[0] -notmatch "^$expectedSkiaCommit\s+refs/tags/$expectedSkiaTag$") {
            throw "Skia tag $expectedSkiaTag does not resolve to the rust-skia recorded submodule commit."
        }
        Set-Content -LiteralPath (Join-Path $OutputDirectory "submodule-gitlink-verification.txt") -Value @(
            "rust-skia repository: https://github.com/$expectedRustSkiaRepository",
            "rust-skia commit: $expectedRustSkiaCommit",
            "git ls-tree result: $($gitlinkOutput[0])",
            "Skia repository: https://github.com/$expectedSkiaRepository",
            "Skia tag: $expectedSkiaTag",
            "git ls-remote result: $($remoteTagOutput[0])"
        ) -Encoding UTF8
    }
    finally {
        if (Test-Path -LiteralPath $tempGit) { Remove-Item -LiteralPath $tempGit -Recurse -Force }
    }

    $skiaContextPaths = @(
        [pscustomobject]@{ Path = "LICENSE"; Type = "SKIA_SUBMODULE_BSD_LICENSE_CONTEXT" },
        [pscustomobject]@{ Path = "DEPS"; Type = "SKIA_EXTERNAL_DEPENDENCY_MANIFEST" },
        [pscustomobject]@{ Path = "third_party/README"; Type = "SKIA_THIRDPARTY_NOTICE_POLICY" },
        [pscustomobject]@{ Path = "third_party/etc1/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "third_party/etc1/README.google"; Type = "SKIA_THIRDPARTY_PROVENANCE_METADATA" },
        [pscustomobject]@{ Path = "third_party/expat/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "third_party/harfbuzz/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "third_party/harfbuzz/README"; Type = "SKIA_THIRDPARTY_GENERATED_SOURCE_CONTEXT" },
        [pscustomobject]@{ Path = "third_party/freetype2/include/README.md"; Type = "SKIA_THIRDPARTY_SOURCE_CONTEXT" },
        [pscustomobject]@{ Path = "third_party/wuffs/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "include/third_party/vulkan/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "modules/skcms/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "modules/canvaskit/npm_build/LICENSE"; Type = "SKIA_PLATFORM_SUBPROJECT_LICENSE_CONTEXT" },
        [pscustomobject]@{ Path = "bazel/rbe/gce_linux/LICENSE"; Type = "SKIA_BUILD_TOOLING_LICENSE_CONTEXT" }
    )
    $skiaContextByPath = @{}
    foreach ($item in $skiaContextPaths) {
        $destination = Join-Path $contextRoot ("skia-submodule-" + ($item.Path -replace '[^A-Za-z0-9_.-]', '_'))
        $source = Add-SourceRecord -Repository $expectedSkiaRepository -Commit $expectedSkiaCommit -Path $item.Path -Destination $destination -EvidenceType $item.Type -PackageName "" -ArchivePath "" -ArchiveSha256 "" -ArchiveSize $null
        $skiaContextByPath[$item.Path] = $destination
    }
    $skiaLicenseText = Get-Content -LiteralPath $skiaContextByPath["LICENSE"] -Raw
    $thirdPartyPolicy = Get-Content -LiteralPath $skiaContextByPath["third_party/README"] -Raw
    $etc1Provenance = Get-Content -LiteralPath $skiaContextByPath["third_party/etc1/README.google"] -Raw
    if ($skiaLicenseText -notmatch '(?is)Copyright \(c\) 2011 Google Inc\..*?Redistribution and use in source and binary forms' -or
        $skiaLicenseText -notmatch '(?is)Neither the name of the copyright holder') {
        throw "Pinned Skia submodule root LICENSE is not the expected BSD-style license text."
    }
    if ($thirdPartyPolicy -notmatch '(?is)Products in third_party are subject to their own respective license terms' -or
        $thirdPartyPolicy -notmatch '(?is)external dependencies are defined in a DEPS file') {
        throw "Pinned Skia third_party README does not describe independent third-party license scope."
    }
    if ($etc1Provenance -notmatch '(?m)^License:\s+Apache-2\.0\s*$' -or
        $etc1Provenance -notmatch '(?m)^Shipped:\s+no\s*$') {
        throw "Pinned etc1 README provenance does not match the expected Apache-2.0 / not-shipped note."
    }

    $apiUrl = "https://api.github.com/repos/rust-skia/skia-binaries/releases/tags/$releaseTag"
    $release = Invoke-RestMethod -Uri $apiUrl -Headers @{ Accept = "application/vnd.github+json"; "X-GitHub-Api-Version" = "2022-11-28" }
    if ($release.tag_name -cne $releaseTag) { throw "Skia binary release API returned an unexpected tag." }
    $windowsAssets = @($release.assets | Where-Object { $_.name -like "skia-binaries-30669978c3f39a73e8a7-x86_64-pc-windows-msvc-*.tar.gz" } | Sort-Object name)
    if ($windowsAssets.Count -eq 0) { throw "No pinned Windows x64 MSVC Skia binary release assets were found." }
    $candidate = @($windowsAssets | Where-Object { $_.name -ceq $expectedWindowsAsset })
    if ($candidate.Count -ne 1 -or [int64]$candidate[0].size -ne $expectedWindowsAssetSize -or
        ([string]$candidate[0].digest).ToLowerInvariant() -cne "sha256:$expectedWindowsAssetSha256") {
        throw "Published candidate Windows Skia binary asset metadata mismatch."
    }
    $staticAssets = @($windowsAssets | Where-Object { $_.name -match '-static(?:-|\.tar\.gz$)' })
    $releaseDirectory = Join-Path $OutputDirectory "binary-release"
    New-Item -ItemType Directory -Path $releaseDirectory -Force | Out-Null
    $releaseJsonPath = Join-Path $releaseDirectory "rust-skia-binaries-release-0.157.0.json"
    $release | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $releaseJsonPath -Encoding UTF8
    $assetRows = [System.Collections.Generic.List[object]]::new()
    foreach ($asset in $windowsAssets) {
        $assetRows.Add([pscustomobject]@{
            ReleaseTag = $release.tag_name; ReleasePublishedAt = $release.published_at
            AssetName = $asset.name; SizeBytes = [int64]$asset.size; Digest = [string]$asset.digest
            BrowserDownloadUrl = [string]$asset.browser_download_url
            StaticCrtKey = [string]($asset.name -match '-static(?:-|\.tar\.gz$)')
            IsDocumentedCandidate = [string]($asset.name -ceq $expectedWindowsAsset)
            DownloadedInP082 = "False"
        })
    }
    $assetRows | Export-Csv -LiteralPath (Join-Path $releaseDirectory "windows-x64-msvc-assets.csv") -NoTypeInformation -Encoding UTF8
    $releaseSummary = @(
        "Release tag: $($release.tag_name)",
        "Published at: $($release.published_at)",
        "Windows x64 MSVC assets enumerated: $($windowsAssets.Count)",
        "Candidate asset: $expectedWindowsAsset",
        "Candidate size: $expectedWindowsAssetSize bytes",
        "Candidate GitHub digest: sha256:$expectedWindowsAssetSha256",
        "Windows assets with a static CRT key component: $($staticAssets.Count)",
        "Current meowCord x86_64-pc-windows-msvc rustflags request +crt-static in .cargo/config.toml.",
        "The binary-cache key includes a static suffix when target_crt_static() is true. The non-static candidate is not represented as a matching prebuilt payload for this repository configuration.",
        "No release binary bytes were downloaded in P0.82; this is release metadata only."
    )
    Set-Content -LiteralPath (Join-Path $releaseDirectory "release-summary.txt") -Value $releaseSummary -Encoding UTF8
    if ($staticAssets.Count -ne 0) { throw "Unexpected static CRT asset appeared in the inspected release list; review candidate selection." }

    $upstreamEvidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-upstream-evidence.csv") -NoTypeInformation -Encoding UTF8
    $crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
    $packageContextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-package-context.csv") -NoTypeInformation -Encoding UTF8
    $sourceFileRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-upstream-files.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}

$upstreamEvidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-upstream-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$packageContextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-package-context.csv") -NoTypeInformation -Encoding UTF8
$sourceFileRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-upstream-files.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.82 Skia 0.157.0 Pinned Source and Native Payload Provenance", "",
    "- Published Rust crate source crosswalk rows: $($crosswalkRows.Count).",
    "- Generated skia-bindings/bindings_docs.rs is recorded separately as rust-bindgen 0.73.2 output from the pinned publish recipe, not misrepresented as an upstream Git blob.",
    "- skia-bindings Cargo VCS dirty=true is retained and reconciled with the generated docs artifact; skia-safe omits the dirty field.",
    "- rust-skia source commit: $expectedRustSkiaCommit; both package paths are independently checked against Cargo VCS metadata.",
    "- Skia source submodule: $expectedSkiaRepository@$expectedSkiaCommit (tag $expectedSkiaTag), validated against the rust-skia gitlink.",
    "- rust-skia wrapper LICENSE is MIT; Skia submodule LICENSE is a separate BSD-style license.",
    "- Selected Skia third-party license/provenance files and DEPS are captured as source context, not assumed to be a complete or compiled payload list.",
    "- Binary release metadata is captured separately. The candidate Windows binary is non-static; no static-key asset was present in the inspected release.",
    "- Current meowCord Windows MSVC configuration requests +crt-static. The non-static prebuilt candidate is not treated as matching this configuration.",
    "- Source build, binary cache, system Skia and environment override routes remain distinct. Actual resolved distribution payload remains unproven.",
    "- No legal approval, redistribution decision or full native SBOM is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-source-summary.md") -Value $summary -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "skia-0.157.0-source-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant() })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every published skia-bindings/skia-safe source member matches the pinned rust-skia commit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Skia submodule gitlink, m157.2 tag and selected license/DEPS context are captured."
Write-Host "[PASS] Binary-cache release metadata, Windows target assets and static CRT mismatch are recorded."
Write-Host "[PASS] Evidence remains source provenance only, not legal clearance or a final native payload SBOM."
}
finally {
    Clear-PinnedGitSourceStores
} -or
        $rustLicenseText -notmatch '(?is)Permission is hereby granted, free of charge') {
        throw "Pinned rust-skia repository LICENSE does not contain the expected MIT grant."
    }
    if ($justfileText -notmatch '(?ms)publish-bindings-docs:\s*bindings-docs.*?cp\s+/tmp/bindings\.rs\s+skia-bindings/bindings_docs\.rs.*?cargo\s+publish\s+-vv\s+--no-verify\s+--allow-dirty.*?rm\s+skia-bindings/bindings_docs\.rs' -or
        $justfileText -notmatch '(?ms)bindings-docs:\s*.*?cargo\s+build\s+-vv\s+--features\s+\{\{\s*doc_features_docs_rs\s*\}\}.*?cp\s+.*?/tmp/bindings\.rs') {
        throw "Pinned justfile does not support the documented generated docs-bindings publish recipe."
    }
    if ($bindingsBuildText -notmatch '(?is)fn fake_bindings\(\).*?bindings_docs\.rs.*?Publish skia-bindings with') {
        throw "Pinned skia-bindings build.rs does not document its published docs.rs bindings requirement."
    }
    $tempGit = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-skia157-gitlink-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tempGit -Force | Out-Null
    try {
        & git -C $tempGit init --quiet
        if ($LASTEXITCODE -ne 0) { throw "Could not initialize temporary rust-skia Git verification store." }
        & git -C $tempGit fetch --quiet --no-tags --depth=1 "https://github.com/$expectedRustSkiaRepository.git" $expectedRustSkiaCommit
        if ($LASTEXITCODE -ne 0) { throw "Could not fetch pinned rust-skia commit for gitlink verification." }
        $gitlinkOutput = @(& git -C $tempGit ls-tree $expectedRustSkiaCommit "skia-bindings/skia" 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0 -or $gitlinkOutput.Count -ne 1 -or $gitlinkOutput[0] -notmatch '^160000 commit 6a8fe80eadfac737c12e64229a1b9530bc78f3d1\s+skia-bindings/skia$') {
            throw "rust-skia source tree does not pin the expected Skia submodule commit."
        }
        $remoteTagOutput = @(& git ls-remote --tags "https://github.com/$expectedSkiaRepository.git" "refs/tags/$expectedSkiaTag" 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0 -or $remoteTagOutput.Count -ne 1 -or $remoteTagOutput[0] -notmatch "^$expectedSkiaCommit\s+refs/tags/$expectedSkiaTag$") {
            throw "Skia tag $expectedSkiaTag does not resolve to the rust-skia recorded submodule commit."
        }
        Set-Content -LiteralPath (Join-Path $OutputDirectory "submodule-gitlink-verification.txt") -Value @(
            "rust-skia repository: https://github.com/$expectedRustSkiaRepository",
            "rust-skia commit: $expectedRustSkiaCommit",
            "git ls-tree result: $($gitlinkOutput[0])",
            "Skia repository: https://github.com/$expectedSkiaRepository",
            "Skia tag: $expectedSkiaTag",
            "git ls-remote result: $($remoteTagOutput[0])"
        ) -Encoding UTF8
    }
    finally {
        if (Test-Path -LiteralPath $tempGit) { Remove-Item -LiteralPath $tempGit -Recurse -Force }
    }

    $skiaContextPaths = @(
        [pscustomobject]@{ Path = "LICENSE"; Type = "SKIA_SUBMODULE_BSD_LICENSE_CONTEXT" },
        [pscustomobject]@{ Path = "DEPS"; Type = "SKIA_EXTERNAL_DEPENDENCY_MANIFEST" },
        [pscustomobject]@{ Path = "third_party/README"; Type = "SKIA_THIRDPARTY_NOTICE_POLICY" },
        [pscustomobject]@{ Path = "third_party/etc1/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "third_party/etc1/README.google"; Type = "SKIA_THIRDPARTY_PROVENANCE_METADATA" },
        [pscustomobject]@{ Path = "third_party/expat/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "third_party/harfbuzz/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "third_party/harfbuzz/README"; Type = "SKIA_THIRDPARTY_GENERATED_SOURCE_CONTEXT" },
        [pscustomobject]@{ Path = "third_party/freetype2/include/README.md"; Type = "SKIA_THIRDPARTY_SOURCE_CONTEXT" },
        [pscustomobject]@{ Path = "third_party/wuffs/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "include/third_party/vulkan/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "modules/skcms/LICENSE"; Type = "SKIA_THIRDPARTY_LICENSE_CANDIDATE" },
        [pscustomobject]@{ Path = "modules/canvaskit/npm_build/LICENSE"; Type = "SKIA_PLATFORM_SUBPROJECT_LICENSE_CONTEXT" },
        [pscustomobject]@{ Path = "bazel/rbe/gce_linux/LICENSE"; Type = "SKIA_BUILD_TOOLING_LICENSE_CONTEXT" }
    )
    $skiaContextByPath = @{}
    foreach ($item in $skiaContextPaths) {
        $destination = Join-Path $contextRoot ("skia-submodule-" + ($item.Path -replace '[^A-Za-z0-9_.-]', '_'))
        $source = Add-SourceRecord -Repository $expectedSkiaRepository -Commit $expectedSkiaCommit -Path $item.Path -Destination $destination -EvidenceType $item.Type -PackageName "" -ArchivePath "" -ArchiveSha256 "" -ArchiveSize $null
        $skiaContextByPath[$item.Path] = $destination
    }
    $skiaLicenseText = Get-Content -LiteralPath $skiaContextByPath["LICENSE"] -Raw
    $thirdPartyPolicy = Get-Content -LiteralPath $skiaContextByPath["third_party/README"] -Raw
    $etc1Provenance = Get-Content -LiteralPath $skiaContextByPath["third_party/etc1/README.google"] -Raw
    if ($skiaLicenseText -notmatch '(?is)Copyright \(c\) 2011 Google Inc\..*?Redistribution and use in source and binary forms' -or
        $skiaLicenseText -notmatch '(?is)Neither the name of the copyright holder') {
        throw "Pinned Skia submodule root LICENSE is not the expected BSD-style license text."
    }
    if ($thirdPartyPolicy -notmatch '(?is)Products in third_party are subject to their own respective license terms' -or
        $thirdPartyPolicy -notmatch '(?is)external dependencies are defined in a DEPS file') {
        throw "Pinned Skia third_party README does not describe independent third-party license scope."
    }
    if ($etc1Provenance -notmatch '(?m)^License:\s+Apache-2\.0\s*$' -or
        $etc1Provenance -notmatch '(?m)^Shipped:\s+no\s*$') {
        throw "Pinned etc1 README provenance does not match the expected Apache-2.0 / not-shipped note."
    }

    $apiUrl = "https://api.github.com/repos/rust-skia/skia-binaries/releases/tags/$releaseTag"
    $release = Invoke-RestMethod -Uri $apiUrl -Headers @{ Accept = "application/vnd.github+json"; "X-GitHub-Api-Version" = "2022-11-28" }
    if ($release.tag_name -cne $releaseTag) { throw "Skia binary release API returned an unexpected tag." }
    $windowsAssets = @($release.assets | Where-Object { $_.name -like "skia-binaries-30669978c3f39a73e8a7-x86_64-pc-windows-msvc-*.tar.gz" } | Sort-Object name)
    if ($windowsAssets.Count -eq 0) { throw "No pinned Windows x64 MSVC Skia binary release assets were found." }
    $candidate = @($windowsAssets | Where-Object { $_.name -ceq $expectedWindowsAsset })
    if ($candidate.Count -ne 1 -or [int64]$candidate[0].size -ne $expectedWindowsAssetSize -or
        ([string]$candidate[0].digest).ToLowerInvariant() -cne "sha256:$expectedWindowsAssetSha256") {
        throw "Published candidate Windows Skia binary asset metadata mismatch."
    }
    $staticAssets = @($windowsAssets | Where-Object { $_.name -match '-static(?:-|\.tar\.gz$)' })
    $releaseDirectory = Join-Path $OutputDirectory "binary-release"
    New-Item -ItemType Directory -Path $releaseDirectory -Force | Out-Null
    $releaseJsonPath = Join-Path $releaseDirectory "rust-skia-binaries-release-0.157.0.json"
    $release | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $releaseJsonPath -Encoding UTF8
    $assetRows = [System.Collections.Generic.List[object]]::new()
    foreach ($asset in $windowsAssets) {
        $assetRows.Add([pscustomobject]@{
            ReleaseTag = $release.tag_name; ReleasePublishedAt = $release.published_at
            AssetName = $asset.name; SizeBytes = [int64]$asset.size; Digest = [string]$asset.digest
            BrowserDownloadUrl = [string]$asset.browser_download_url
            StaticCrtKey = [string]($asset.name -match '-static(?:-|\.tar\.gz$)')
            IsDocumentedCandidate = [string]($asset.name -ceq $expectedWindowsAsset)
            DownloadedInP082 = "False"
        })
    }
    $assetRows | Export-Csv -LiteralPath (Join-Path $releaseDirectory "windows-x64-msvc-assets.csv") -NoTypeInformation -Encoding UTF8
    $releaseSummary = @(
        "Release tag: $($release.tag_name)",
        "Published at: $($release.published_at)",
        "Windows x64 MSVC assets enumerated: $($windowsAssets.Count)",
        "Candidate asset: $expectedWindowsAsset",
        "Candidate size: $expectedWindowsAssetSize bytes",
        "Candidate GitHub digest: sha256:$expectedWindowsAssetSha256",
        "Windows assets with a static CRT key component: $($staticAssets.Count)",
        "Current meowCord x86_64-pc-windows-msvc rustflags request +crt-static in .cargo/config.toml.",
        "The binary-cache key includes a static suffix when target_crt_static() is true. The non-static candidate is not represented as a matching prebuilt payload for this repository configuration.",
        "No release binary bytes were downloaded in P0.82; this is release metadata only."
    )
    Set-Content -LiteralPath (Join-Path $releaseDirectory "release-summary.txt") -Value $releaseSummary -Encoding UTF8
    if ($staticAssets.Count -ne 0) { throw "Unexpected static CRT asset appeared in the inspected release list; review candidate selection." }

    $upstreamEvidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-upstream-evidence.csv") -NoTypeInformation -Encoding UTF8
    $crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
    $packageContextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-package-context.csv") -NoTypeInformation -Encoding UTF8
    $sourceFileRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-upstream-files.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}

$upstreamEvidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-upstream-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$packageContextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-package-context.csv") -NoTypeInformation -Encoding UTF8
$sourceFileRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-upstream-files.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.82 Skia 0.157.0 Pinned Source and Native Payload Provenance", "",
    "- Published Rust crate source crosswalk rows: $($crosswalkRows.Count).",
    "- Generated skia-bindings/bindings_docs.rs is recorded separately as rust-bindgen 0.73.2 output from the pinned publish recipe, not misrepresented as an upstream Git blob.",
    "- skia-bindings Cargo VCS dirty=true is retained and reconciled with the generated docs artifact; skia-safe omits the dirty field.",
    "- rust-skia source commit: $expectedRustSkiaCommit; both package paths are independently checked against Cargo VCS metadata.",
    "- Skia source submodule: $expectedSkiaRepository@$expectedSkiaCommit (tag $expectedSkiaTag), validated against the rust-skia gitlink.",
    "- rust-skia wrapper LICENSE is MIT; Skia submodule LICENSE is a separate BSD-style license.",
    "- Selected Skia third-party license/provenance files and DEPS are captured as source context, not assumed to be a complete or compiled payload list.",
    "- Binary release metadata is captured separately. The candidate Windows binary is non-static; no static-key asset was present in the inspected release.",
    "- Current meowCord Windows MSVC configuration requests +crt-static. The non-static prebuilt candidate is not treated as matching this configuration.",
    "- Source build, binary cache, system Skia and environment override routes remain distinct. Actual resolved distribution payload remains unproven.",
    "- No legal approval, redistribution decision or full native SBOM is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "skia-0.157.0-source-summary.md") -Value $summary -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "skia-0.157.0-source-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant() })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every published skia-bindings/skia-safe source member matches the pinned rust-skia commit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Skia submodule gitlink, m157.2 tag and selected license/DEPS context are captured."
Write-Host "[PASS] Binary-cache release metadata, Windows target assets and static CRT mismatch are recorded."
Write-Host "[PASS] Evidence remains source provenance only, not legal clearance or a final native payload SBOM."
}
finally {
    Clear-PinnedGitSourceStores
}
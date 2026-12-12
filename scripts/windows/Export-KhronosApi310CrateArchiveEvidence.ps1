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
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-khronos-api-3.1.0-crate-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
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
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect Cargo .crate archives on this Windows runner." }

$expected = [pscustomobject]@{
    Name = "khronos_api"; Version = "3.1.0"; Project = "slint-tokio"
    License = "Apache-2.0"; RepositoryUrl = "https://github.com/brendanzab/gl-rs/"
    CanonicalRepository = "rust-windowing/gl-rs"; VcsCommit = "f150967b1c44ae888e6676f93f639ebc82771bdc"
    VcsPath = "khronos_api"; NativeBuildSignal = "YES"
}
$expectedChecksum = "e2db585e1d738fc771bf08a151420d3ed193d9d895a36df7f6f8a9456b911ddc"
$requiredPayloadPaths = @(
    "api/xml/gl.xml",
    "api/xml/glx.xml",
    "api/xml/wgl.xml",
    "api_angle/scripts/egl.xml",
    "api_angle/scripts/egl_angle_ext.xml",
    "api_angle/scripts/gl.xml",
    "api_angle/scripts/gl_angle_ext.xml",
    "api_angle/scripts/wgl.xml",
    "api_egl/api/egl.xml",
    "api_webgl/extensions/ANGLE_instanced_arrays/extension.xml",
    "api_webgl/extensions/EXT_blend_minmax/extension.xml",
    "api_webgl/extensions/EXT_color_buffer_float/extension.xml",
    "api_webgl/extensions/EXT_color_buffer_half_float/extension.xml",
    "api_webgl/extensions/EXT_disjoint_timer_query/extension.xml",
    "api_webgl/extensions/EXT_disjoint_timer_query_webgl2/extension.xml",
    "api_webgl/extensions/EXT_float_blend/extension.xml",
    "api_webgl/extensions/EXT_frag_depth/extension.xml",
    "api_webgl/extensions/EXT_sRGB/extension.xml",
    "api_webgl/extensions/EXT_shader_texture_lod/extension.xml",
    "api_webgl/extensions/EXT_texture_compression_bptc/extension.xml",
    "api_webgl/extensions/EXT_texture_compression_rgtc/extension.xml",
    "api_webgl/extensions/EXT_texture_filter_anisotropic/extension.xml",
    "api_webgl/extensions/KHR_parallel_shader_compile/extension.xml",
    "api_webgl/extensions/OES_element_index_uint/extension.xml",
    "api_webgl/extensions/OES_fbo_render_mipmap/extension.xml",
    "api_webgl/extensions/OES_standard_derivatives/extension.xml",
    "api_webgl/extensions/OES_texture_float/extension.xml",
    "api_webgl/extensions/OES_texture_float_linear/extension.xml",
    "api_webgl/extensions/OES_texture_half_float/extension.xml",
    "api_webgl/extensions/OES_texture_half_float_linear/extension.xml",
    "api_webgl/extensions/OES_vertex_array_object/extension.xml",
    "api_webgl/extensions/WEBGL_color_buffer_float/extension.xml",
    "api_webgl/extensions/WEBGL_compressed_texture_astc/extension.xml",
    "api_webgl/extensions/WEBGL_compressed_texture_etc/extension.xml",
    "api_webgl/extensions/WEBGL_compressed_texture_etc1/extension.xml",
    "api_webgl/extensions/WEBGL_compressed_texture_pvrtc/extension.xml",
    "api_webgl/extensions/WEBGL_compressed_texture_s3tc/extension.xml",
    "api_webgl/extensions/WEBGL_compressed_texture_s3tc_srgb/extension.xml",
    "api_webgl/extensions/WEBGL_debug_renderer_info/extension.xml",
    "api_webgl/extensions/WEBGL_debug_shaders/extension.xml",
    "api_webgl/extensions/WEBGL_depth_texture/extension.xml",
    "api_webgl/extensions/WEBGL_draw_buffers/extension.xml",
    "api_webgl/extensions/WEBGL_lose_context/extension.xml",
    "api_webgl/extensions/WEBGL_multiview/extension.xml",
    "api_webgl/extensions/WEBGL_security_sensitive_resources/extension.xml",
    "api_webgl/extensions/proposals/EXT_clip_cull_distance/extension.xml",
    "api_webgl/extensions/proposals/EXT_multi_draw_arrays/extension.xml",
    "api_webgl/extensions/proposals/WEBGL_blend_equation_advanced_coherent/extension.xml",
    "api_webgl/extensions/proposals/WEBGL_debug/extension.xml",
    "api_webgl/extensions/proposals/WEBGL_dynamic_texture/extension.xml",
    "api_webgl/extensions/proposals/WEBGL_subarray_uploads/extension.xml",
    "api_webgl/extensions/proposals/WEBGL_texture_multisample/extension.xml",
    "api_webgl/extensions/proposals/WEBGL_texture_source_iframe/extension.xml",
    "api_webgl/extensions/proposals/WEBGL_video_texture/extension.xml",
    "api_webgl/extensions/rejected/EXT_texture_storage/extension.xml",
    "api_webgl/extensions/rejected/OES_depth24/extension.xml",
    "api_webgl/extensions/rejected/WEBGL_compressed_texture_atc/extension.xml",
    "api_webgl/extensions/rejected/WEBGL_debug_shader_precision/extension.xml",
    "api_webgl/extensions/rejected/WEBGL_draw_elements_no_range_check/extension.xml",
    "api_webgl/extensions/rejected/WEBGL_get_buffer_sub_data_async/extension.xml",
    "api_webgl/extensions/rejected/WEBGL_shared_resources/extension.xml",
    "api_webgl/extensions/rejected/WEBGL_subscribe_uniform/extension.xml",
    "api_webgl/extensions/rejected/WEBGL_texture_from_depth_video/extension.xml",
    "api_webgl/extensions/template/extension.xml",
    "api_webgl/specs/latest/1.0/webgl.idl",
    "api_webgl/specs/latest/2.0/webgl2.idl"
)

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-LockfilePackages([string]$Path, [string]$Project) {
    $text = Get-Content -LiteralPath $Path -Raw
    $blocks = [regex]::Matches($text, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]\s*|\z)')
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
        $v = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
        $s = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
        $c = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
        if ($n.Success -and $v.Success) {
            $rows.Add([pscustomobject]@{
                Project = $Project; Name = $n.Groups["v"].Value; Version = $v.Groups["v"].Value
                Source = if ($s.Success) { $s.Groups["v"].Value } else { "" }
                Checksum = if ($c.Success) { $c.Groups["v"].Value.ToLowerInvariant() } else { "" }
            })
        }
    }
    return $rows.ToArray()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $match = [regex]::Match($Text, "(?m)^\s*$([regex]::Escape($Key))\s*=\s*""(?<v>[^""]*)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["v"].Value }
    return ""
}
function Get-BuildScriptDeclarationMode([string]$BuildManifestValue) {
    if ([string]::IsNullOrWhiteSpace($BuildManifestValue)) { return "IMPLICIT_ROOT_BUILD_RS" }
    if ($BuildManifestValue -ceq "build.rs") { return "EXPLICIT_BUILD_RS" }
    return "UNSUPPORTED_BUILD_PATH"
}
function Assert-SafeArchiveEntry([string]$EntryName, [string]$ExpectedRoot) {
    $normalized = $EntryName.Replace("\", "/")
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe path in Cargo archive: '$EntryName'."
    }
    if ($normalized.TrimEnd("/") -ne $ExpectedRoot -and -not $normalized.StartsWith("$ExpectedRoot/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry '$EntryName' is outside '$ExpectedRoot'."
    }
}
function Add-Evidence([System.Collections.Generic.List[object]]$Rows, [string]$Type, [string]$RelativePath, [string]$Path) {
    $item = Get-Item -LiteralPath $Path
    $Rows.Add([pscustomobject]@{
        Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
        EvidenceType = $Type; RelativePath = $RelativePath; SizeBytes = [int64]$item.Length; Sha256 = Get-Sha256 $Path
    })
}
function Get-PayloadRole([string]$RelativePath) {
    if ($RelativePath -eq "api_webgl/extensions/template/extension.xml") { return "PACKAGED_TEMPLATE_NOT_RUNTIME_EXTENSION" }
    if ($RelativePath -match '^api_webgl/extensions/[^/]+/extension\.xml$') { return "BUILD_SCRIPT_DISCOVERED_INCLUDE_BYTES" }
    if ($RelativePath -match '^api_webgl/extensions/(proposals|rejected)/[^/]+/extension\.xml$') { return "PACKAGE_INCLUDE_GLOB_ONLY_NOT_RUNTIME_EXTENSION" }
    if ($RelativePath -in @(
        "api/xml/gl.xml", "api/xml/glx.xml", "api/xml/wgl.xml", "api_egl/api/egl.xml",
        "api_angle/scripts/egl_angle_ext.xml", "api_angle/scripts/gl_angle_ext.xml",
        "api_webgl/specs/latest/1.0/webgl.idl", "api_webgl/specs/latest/2.0/webgl2.idl"
    )) { return "LIBRARY_DIRECT_INCLUDE_BYTES" }
    return "PACKAGE_INCLUDE_GLOB_ONLY"
}

$lockRows = @(
    Get-LockfilePackages -Path $LiveKitCargoLockPath -Project "livekit-windows"
    Get-LockfilePackages -Path $SlintCargoLockPath -Project "slint-tokio"
)
$lockMatches = @($lockRows | Where-Object {
    $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version -and
    $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
})
if ($lockMatches.Count -ne 1 -or $lockMatches[0].Project -cne $expected.Project -or $lockMatches[0].Checksum -cne $expectedChecksum) {
    throw "Expected one exact slint-tokio khronos_api 3.1.0 lock row with checksum $expectedChecksum; found $($lockMatches.Count)."
}
$liveMatches = @($lockRows | Where-Object { $_.Project -eq "livekit-windows" -and $_.Name -eq $expected.Name -and $_.Version -eq $expected.Version })
if ($liveMatches.Count -ne 0) { throw "khronos_api 3.1.0 unexpectedly appears in the LiveKit lockfile." }

$archiveName = "khronos_api-3.1.0.crate"
$candidates = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
if ($candidates.Count -eq 0) { throw "Exact Cargo registry archive is missing: $archiveName. Run cargo fetch --locked first." }
$archive = $null
foreach ($candidate in $candidates) { if ((Get-Sha256 $candidate.FullName) -ceq $expectedChecksum) { $archive = $candidate; break } }
if ($null -eq $archive) { throw "No cached $archiveName matches Cargo.lock SHA-256 $expectedChecksum." }

$packageRoot = "khronos_api-3.1.0"
$listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName." }
foreach ($entry in $listing) { Assert-SafeArchiveEntry -EntryName ([string]$entry) -ExpectedRoot $packageRoot }
$verbose = @(& $tarCommand.Source -tvzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect entry types in $archiveName." }
foreach ($entry in $verbose) {
    if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) { throw "Non-regular Cargo archive entry: $entry" }
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-khronos-api-3.1.0-inspect-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
$evidence = New-Object System.Collections.Generic.List[object]
try {
    & $tarCommand.Source -xzf $archive.FullName -C $tempRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Extraction failed for $archiveName." }
    $packageDirectory = Join-Path $tempRoot $packageRoot
    if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected package root '$packageRoot' is missing." }
    if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object { ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0 }).Count -gt 0) {
        throw "Extracted package contains a reparse-point entry."
    }
    $manifestPath = Join-Path $packageDirectory "Cargo.toml"
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Published crate has no Cargo.toml." }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw
    $buildManifestValue = Get-TomlString $manifest "build"
    $buildDeclarationMode = Get-BuildScriptDeclarationMode $buildManifestValue
    if ((Get-TomlString $manifest "name") -cne $expected.Name -or
        (Get-TomlString $manifest "version") -cne $expected.Version -or
        (Get-TomlString $manifest "license") -cne $expected.License -or
        (Get-TomlString $manifest "repository") -cne $expected.RepositoryUrl -or
        (Get-TomlString $manifest "readme") -cne "README.md" -or
        $buildDeclarationMode -eq "UNSUPPORTED_BUILD_PATH" -or
        -not [string]::IsNullOrEmpty((Get-TomlString $manifest "license-file"))) {
        throw "Published Cargo.toml identity, Apache-2.0 metadata, README, optional build-key or license-file boundary mismatch."
    }
    $vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
    if (-not (Test-Path -LiteralPath $vcsPath -PathType Leaf)) { throw "Published crate has no .cargo_vcs_info.json." }
    $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
    if (([string]$vcs.git.sha1).ToLowerInvariant() -cne $expected.VcsCommit) { throw "Cargo VCS commit does not match gl-v0.14.0." }
    $pathProperty = $vcs.PSObject.Properties["path_in_vcs"]
    $pathValue = if ($null -ne $pathProperty) { [string]$pathProperty.Value } else { "" }
    $pathStatus = if ($null -eq $pathProperty) { "NOT_RECORDED" } elseif ([string]::IsNullOrWhiteSpace($pathValue)) { "EMPTY" } else { "PRESENT" }
    if (-not [string]::IsNullOrWhiteSpace($pathValue) -and $pathValue.Trim("/") -cne $expected.VcsPath) {
        throw "Cargo VCS path_in_vcs conflicts with khronos_api package path: '$pathValue'."
    }

    $buildPath = Join-Path $packageDirectory "build.rs"
    $libPath = Join-Path (Join-Path $packageDirectory "src") "lib.rs"
    $readmePath = Join-Path $packageDirectory "README.md"
    foreach ($path in @($buildPath, $libPath, $readmePath)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required published source file is missing: $path" }
    }
    $buildText = Get-Content -LiteralPath $buildPath -Raw
    if ($buildText -notmatch 'join\("api_webgl/extensions"\)' -or $buildText -notmatch 'ext_name\s*!=\s*"template"' -or
        $buildText -notmatch 'extension\.xml') {
        throw "Published build.rs no longer matches the pinned WebGL extension discovery logic."
    }
    $libText = Get-Content -LiteralPath $libPath -Raw
    foreach ($literal in @(
        '../api/xml/gl.xml', '../api/xml/glx.xml', '../api/xml/wgl.xml', '../api_egl/api/egl.xml',
        '../api_angle/scripts/gl_angle_ext.xml', '../api_angle/scripts/egl_angle_ext.xml',
        '../api_webgl/specs/latest/1.0/webgl.idl', '../api_webgl/specs/latest/2.0/webgl2.idl'
    )) {
        if (-not $libText.Contains($literal)) { throw "Published src/lib.rs is missing expected include path '$literal'." }
    }
    foreach ($relative in $requiredPayloadPaths) {
        $path = Join-Path $packageDirectory $relative.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required registry/spec payload file is missing: $relative" }
    }

    $foundPayload = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse | ForEach-Object {
        $relative = $_.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
        if ($relative -match '^api/xml/.+\.xml$' -or $relative -match '^api_egl/api/.+\.xml$' -or
            $relative -match '^api_angle/scripts/.+\.xml$' -or $relative -match '^api_webgl/specs/latest/.+\.idl$' -or
            $relative -match '^api_webgl/extensions/.+/extension\.xml$') { $relative }
    } | Sort-Object -Unique)
    $requiredSorted = @($requiredPayloadPaths | Sort-Object -Unique)
    $payloadDiff = @(Compare-Object -ReferenceObject $requiredSorted -DifferenceObject $foundPayload)
    if ($foundPayload.Count -ne $requiredSorted.Count -or $payloadDiff.Count -ne 0) {
        $missingPayload = @($payloadDiff | Where-Object SideIndicator -eq "<=" | ForEach-Object InputObject)
        $unexpectedPayload = @($payloadDiff | Where-Object SideIndicator -eq "=>" | ForEach-Object InputObject)
        throw "Published payload glob contents differ from the pinned input manifest. Expected $($requiredSorted.Count), found $($foundPayload.Count). Missing: [$($missingPayload -join '; ')]. Unexpected: [$($unexpectedPayload -join '; ')]."
    }
    $runtimeWebGlExtensions = @($requiredPayloadPaths | Where-Object { $_ -match '^api_webgl/extensions/[^/]+/extension\.xml$' -and $_ -ne "api_webgl/extensions/template/extension.xml" })
    if ($requiredPayloadPaths.Count -ne 66 -or $runtimeWebGlExtensions.Count -ne 36) {
        throw "Pinned registry payload inventory invariant changed: expected 66 files, including nested proposals/rejected XML, and 36 runtime WebGL extension XML files."
    }

    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    $archiveOutput = Join-Path $OutputDirectory "crate-archives/$archiveName"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archiveOutput) -Force | Out-Null
    Copy-Item -LiteralPath $archive.FullName -Destination $archiveOutput -Force
    $treeOutput = Join-Path $OutputDirectory "package-tree/$packageRoot"
    New-Item -ItemType Directory -Path (Split-Path -Parent $treeOutput) -Force | Out-Null
    Copy-Item -LiteralPath $packageDirectory -Destination $treeOutput -Recurse -Force

    $vcsEvidencePath = Join-Path $OutputDirectory "vcs-provenance/cargo-vcs-info.json"
    New-Item -ItemType Directory -Path (Split-Path -Parent $vcsEvidencePath) -Force | Out-Null
    Copy-Item -LiteralPath $vcsPath -Destination $vcsEvidencePath -Force

    Add-Evidence $evidence "PUBLISHED_CRATE_ARCHIVE" "crate-archives/$archiveName" $archiveOutput
    Add-Evidence $evidence "PUBLISHED_PACKAGE_MANIFEST" "package-tree/$packageRoot/Cargo.toml" $manifestPath
    # GitHub Actions excludes hidden files by default; preserve the original Cargo VCS JSON under a non-hidden evidence path.
    Add-Evidence $evidence "PUBLISHED_CARGO_VCS_PROVENANCE" "vcs-provenance/cargo-vcs-info.json" $vcsEvidencePath
    Add-Evidence $evidence "PUBLISHED_BUILD_SCRIPT" "package-tree/$packageRoot/build.rs" $buildPath
    Add-Evidence $evidence "PUBLISHED_LIBRARY_SOURCE" "package-tree/$packageRoot/src/lib.rs" $libPath
    Add-Evidence $evidence "PUBLISHED_README" "package-tree/$packageRoot/README.md" $readmePath

    $candidatePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?)(?:[-_.](?i:MIT|APACHE|BSD|GPL(?:V?2|V?3)?|LGPL(?:V?2|V?3)?|MPL|LESSER|LIB|THIRD[-_]PARTY|3RD[-_]PARTY|SPDX|TXT|MD|RST|HTML))?(?i:\.(?:txt|md|rst|html|spdx))?$'
    $candidateFiles = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse | Where-Object { $_.Name -match $candidatePattern } | Sort-Object FullName)
    $candidatePaths = New-Object System.Collections.Generic.List[string]
    foreach ($candidate in $candidateFiles) {
        $full = [System.IO.Path]::GetFullPath($candidate.FullName)
        $prefix = [System.IO.Path]::GetFullPath($packageDirectory).TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
        if (-not $full.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "License candidate escaped package root." }
        $relative = $full.Substring($prefix.Length).Replace("\", "/")
        $candidatePaths.Add($relative)
        Add-Evidence $evidence "LICENSE_OR_NOTICE_FILE" "package-tree/$packageRoot/$relative" $full
    }

    $payloadRows = New-Object System.Collections.Generic.List[object]
    foreach ($relative in $requiredSorted) {
        $path = Join-Path $packageDirectory $relative.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        $role = Get-PayloadRole $relative
        $item = Get-Item -LiteralPath $path
        $payloadRows.Add([pscustomobject]@{
            Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
            RelativePath = $relative; Role = $role; SizeBytes = [int64]$item.Length; Sha256 = Get-Sha256 $path
        })
        Add-Evidence $evidence "REGISTRY_OR_SPEC_PAYLOAD" "package-tree/$packageRoot/$relative" $path
    }

    $archiveRow = [pscustomobject]@{
        Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
        CargoLockChecksumSha256 = $expectedChecksum; ArchiveSha256 = Get-Sha256 $archive.FullName
        ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length; ArchiveChecksumMatchesCargoLock = "True"
        ProjectLockfileCount = 1; NormalizedManifestLicense = $expected.License; ExpectedLicenseExpression = $expected.License
        NormalizedManifestLicenseFile = (Get-TomlString $manifest "license-file")
        RepositoryUrl = $expected.RepositoryUrl; SourceRepository = $expected.CanonicalRepository
        VcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant(); VcsPathInRepository = $pathValue
        VcsPathMetadataStatus = $pathStatus; UpstreamPackagePath = $expected.VcsPath
        CandidateLicenseNoticeFileCount = $candidateFiles.Count; CandidatePaths = ($candidatePaths -join "; ")
        NativeBuildSignal = $expected.NativeBuildSignal; BuildScriptPresent = "True"
        BuildScriptDeclarationMode = $buildDeclarationMode; BuildManifestValue = $buildManifestValue; ManifestIdentityStatus = "MATCH"
        PackageInputFileCount = $payloadRows.Count; RuntimeWebGlExtensionFileCount = $runtimeWebGlExtensions.Count
    }
    $crosswalk = [pscustomobject]@{
        Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
        CargoLockChecksumSha256 = $expectedChecksum; LicenseExpression = $expected.License
        SourceRepository = $expected.CanonicalRepository; VcsCommit = $expected.VcsCommit
        VcsPathInRepository = $pathValue; VcsPathMetadataStatus = $pathStatus
        UpstreamPackagePath = $expected.VcsPath
    }
    $archiveRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-crate-archives.csv") -NoTypeInformation -Encoding UTF8
    $crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
    $evidence | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8
    $payloadRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-package-payload.csv") -NoTypeInformation -Encoding UTF8

    $summary = @(
        "# P0.74 khronos_api 3.1.0 Published Archive Evidence", "",
        "- Lock row: slint-tokio / khronos_api 3.1.0",
        "- Cargo.lock SHA-256: $expectedChecksum",
        "- Archive SHA-256: $($archiveRow.ArchiveSha256)",
        "- Package manifest expression: Apache-2.0",
        "- Cargo VCS commit: $($expected.VcsCommit)",
        "- Cargo VCS path_in_vcs: $pathStatus (value='$pathValue')",
        "- Published build.rs: present",
        "- Cargo build-script declaration: $buildDeclarationMode (package.build value='$buildManifestValue')",
        "- Published package input files: $($payloadRows.Count)",
        "- WebGL extension XML files selected by build.rs (excluding template): $($runtimeWebGlExtensions.Count)",
        "- Package license/notice filename candidates: $($candidateFiles.Count)",
        "",
        "Payload origin and file-level notices are audited separately. The P0.17 queue row remains OPEN; no legal clearance is inferred."
    )
    Set-Content -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-crate-archive-summary.md") -Value $summary -Encoding UTF8

    $manifestPath = Join-Path $OutputDirectory "khronos-api-3.1.0-crate-evidence-sha256.csv"
    $manifestRows = New-Object System.Collections.Generic.List[object]
    foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
        $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
        $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
    }
    $manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
}
finally {
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
Write-Host "[PASS] Exact khronos_api 3.1.0 archive SHA-256 matches the single Slint Cargo.lock row."
Write-Host "[PASS] Published Cargo.toml and Cargo VCS metadata match the pinned package identity."
Write-Host "[PASS] Published build.rs and library include paths were inspected."
Write-Host "[PASS] All 66 package payload files are present and hashed; the 36 runtime WebGL extensions, template and 18 nested package-only WebGL files are distinguished."
Write-Host "[PASS] Package-level license/notice candidate files and payload origins were captured without legal conclusions."

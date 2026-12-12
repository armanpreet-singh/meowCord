[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\khronos-api-3.1.0-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-khronos-api-3.1.0-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$Package = "khronos_api"
$Version = "3.1.0"
$ParentRepository = "rust-windowing/gl-rs"
$ParentCommit = "f150967b1c44ae888e6676f93f639ebc82771bdc"
$ExpectedChecksum = "e2db585e1d738fc771bf08a151420d3ed193d9d895a36df7f6f8a9456b911ddc"

$Modules = @(
    [pscustomobject]@{ Path = "api"; Repository = "KhronosGroup/OpenGL-Registry"; Commit = "85d924a5165e7206f4c73c8c10307658dc2bbe10"; Prefix = "api" },
    [pscustomobject]@{ Path = "api_egl"; Repository = "KhronosGroup/EGL-Registry"; Commit = "b6b558e7042d67fc7543383bb0e13a075f21d8ab"; Prefix = "api_egl" },
    [pscustomobject]@{ Path = "api_webgl"; Repository = "KhronosGroup/WebGL"; Commit = "c987f075bfdca44119175c41f547d849c08983a3"; Prefix = "api_webgl" },
    [pscustomobject]@{ Path = "api_angle"; Repository = "google/angle"; Commit = "7403dd2cd3764fe96660fe09892e764e9ae1dbca"; Prefix = "api_angle" }
)

$ParentFiles = @(
    [pscustomobject]@{ Path = ".gitmodules"; Type = "GIT_SUBMODULE_CONFIGURATION"; Blob = "b69a0bae8998aa88cb387387774948a4d989e9eb" },
    [pscustomobject]@{ Path = "Cargo.toml"; Type = "WORKSPACE_MANIFEST"; Blob = "b4d7ce1d2ba739177ba1974e7de299edaaba0fca" },
    [pscustomobject]@{ Path = "LICENSE"; Type = "PARENT_REPOSITORY_LICENSE_CONTEXT"; Blob = "d645695673349e3947e8e5ae42332d0ac3164cd7" },
    [pscustomobject]@{ Path = "khronos_api/Cargo.toml"; Type = "PACKAGE_MANIFEST"; Blob = "17fc4705ea36bd1737cb631be3773ee218e97965" },
    [pscustomobject]@{ Path = "khronos_api/README.md"; Type = "PACKAGE_README"; Blob = "71576fa9f5194a79fec7fbfdafb467203ef8638b" },
    [pscustomobject]@{ Path = "khronos_api/build.rs"; Type = "PACKAGE_BUILD_SCRIPT"; Blob = "54fbe012094ebdb5503296f1c82aebc57990ecff" },
    [pscustomobject]@{ Path = "khronos_api/src/lib.rs"; Type = "PACKAGE_LIBRARY_SOURCE"; Blob = "c0bcbb3d0a811fc8ce6005ce4fa31d664078c361" }
)

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-BuildScriptDeclarationMode([string]$BuildManifestValue) {
    if ([string]::IsNullOrWhiteSpace($BuildManifestValue)) { return "IMPLICIT_ROOT_BUILD_RS" }
    if ($BuildManifestValue -ceq "build.rs") { return "EXPLICIT_BUILD_RS" }
    return "UNSUPPORTED_BUILD_PATH"
}
function Get-LicenseSignal([string]$Text) {
    # Source NOTICE/LICENSE text may be embedded as line comments; normalize only for signal matching.
    $normalized = $Text -replace '(?m)^\s*//\s?', ''
    $scan = if ($normalized.Length -gt 12000) { $normalized.Substring(0, 12000) } else { $normalized }
    if ($scan -match 'SPDX-License-Identifier:\s*Apache-2\.0') { return "SPDX_APACHE_2_0_HEADER" }
    if ($scan -match 'SPDX-License-Identifier:\s*MIT') { return "SPDX_MIT_HEADER" }
    if ($scan -match 'Redistribution and use in source and binary forms, with or without\s+modification, are permitted provided that the following conditions') { return "BSD_STYLE_LICENSE_TERMS" }
    if ($scan -match 'Use of this source code is governed by a BSD-style license') { return "BSD_STYLE_LICENSE_REFERENCE" }
    if ($scan -match 'Licensed under the Apache License, Version 2\.0') { return "INLINE_APACHE_2_0_TERMS" }
    if ($scan -match 'Permission is hereby granted') { return "INLINE_PERMISSION_NOTICE_NO_SPDX_ID" }
    if ($scan -match 'Copyright') { return "COPYRIGHT_MARKER_NO_LICENSE_ID_IN_PREFIX" }
    return "NO_LICENSE_MARKER_IN_PREFIX_SCAN"
}

function Add-SourceRecord(
    [System.Collections.Generic.List[object]]$Rows,
    [string]$EvidenceType,
    [string]$Repository,
    [string]$Commit,
    [string]$SourcePath,
    [string]$ArtifactPath,
    [string]$GitBlob,
    [string]$Sha256,
    [int64]$Size,
    [string]$ArchivePath = "",
    [string]$ArchiveSha256 = "",
    [string]$LicenseSignal = ""
) {
    $Rows.Add([pscustomobject]@{
        Project = "slint-tokio"
        Package = $Package
        Version = $Version
        EvidenceType = $EvidenceType
        SourceRepository = $Repository
        SourceCommit = $Commit
        SourcePath = $SourcePath
        ExpectedGitBlobSha1 = $GitBlob
        ActualGitBlobSha1 = $GitBlob
        SizeBytes = $Size
        Sha256 = $Sha256
        ArtifactPath = $ArtifactPath
        ArchivePath = $ArchivePath
        ArchiveSha256 = $ArchiveSha256
        ArchiveMatchesPinnedSource = if ($ArchivePath) { "True" } else { "" }
        LicenseSignal = $LicenseSignal
    })
}

function Copy-PinnedSource(
    [string]$Repository,
    [string]$Commit,
    [string]$SourcePath,
    [string]$Destination,
    [string]$EvidenceType,
    [string]$ExpectedBlob = "",
    [string]$ArchivePath = "",
    [string]$ArchiveSha256 = ""
) {
    $result = Get-PinnedGitSourceFile -Repository $Repository -Commit $Commit -Path $SourcePath -Destination $Destination
    if ($ExpectedBlob -and $result.ActualGitBlobSha1 -cne $ExpectedBlob) {
        throw "Pinned Git blob changed for $Repository/$SourcePath at $Commit."
    }
    if ($ArchivePath -and $result.Sha256 -cne $ArchiveSha256) {
        throw "Published crate payload differs from pinned source bytes for $ArchivePath."
    }
    $relative = $Destination.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $text = Get-Content -LiteralPath $Destination -Raw
    Add-SourceRecord $SourceRows $EvidenceType $Repository $Commit $SourcePath $relative $result.ActualGitBlobSha1 $result.Sha256 $result.SizeBytes $ArchivePath $ArchiveSha256 (Get-LicenseSignal $text)
    return [pscustomobject]@{ Result = $result; Content = $text; ArtifactPath = $relative }
}

$ArchiveCsv = Join-Path $ArchiveEvidenceDirectory "khronos-api-3.1.0-crate-archives.csv"
$PayloadCsv = Join-Path $ArchiveEvidenceDirectory "khronos-api-3.1.0-package-payload.csv"
if (-not (Test-Path -LiteralPath $ArchiveCsv -PathType Leaf) -or -not (Test-Path -LiteralPath $PayloadCsv -PathType Leaf)) {
    throw "Published crate archive and payload evidence must exist before source capture."
}
$ArchiveRows = @(Import-Csv -LiteralPath $ArchiveCsv)
$PayloadRows = @(Import-Csv -LiteralPath $PayloadCsv)
if ($ArchiveRows.Count -ne 1 -or $ArchiveRows[0].Project -cne "slint-tokio" -or
    $ArchiveRows[0].Package -cne $Package -or $ArchiveRows[0].Version -cne $Version -or
    $ArchiveRows[0].ArchiveSha256 -cne $ExpectedChecksum -or
    $ArchiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $ArchiveRows[0].VcsCommit -cne $ParentCommit -or $PayloadRows.Count -ne 66) {
    throw "Published crate archive evidence does not match the exact lockfile/source identity or 66-file package payload."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$SourceRows = New-Object System.Collections.Generic.List[object]
$ParentArtifacts = @{}

foreach ($file in $ParentFiles) {
    $artifactName = if ($file.Path -ceq ".gitmodules") { "git-submodules.txt" } else { $file.Path }
    $destination = Join-Path (Join-Path $OutputDirectory "gl-rs-parent") $artifactName
    $ParentArtifacts[$file.Path] = Copy-PinnedSource $ParentRepository $ParentCommit $file.Path $destination $file.Type $file.Blob
}

$WorkspaceText = $ParentArtifacts["Cargo.toml"].Content
$WorkspaceMemberFound = [regex]::IsMatch($WorkspaceText, '(?m)^\s*"khronos_api"\s*,?\s*$')
if (-not $WorkspaceMemberFound) {
    throw "Pinned gl-rs workspace manifest does not declare khronos_api as a workspace member."
}

$ManifestText = $ParentArtifacts["khronos_api/Cargo.toml"].Content
$BuildManifestMatch = [regex]::Match($ManifestText, '(?m)^build\s*=\s*"(?<value>[^"]+)"\s*$')
$BuildManifestValue = if ($BuildManifestMatch.Success) { [string]$BuildManifestMatch.Groups["value"].Value } else { "" }
$BuildDeclarationMode = Get-BuildScriptDeclarationMode $BuildManifestValue
$ManifestIdentityValid = (
    $ManifestText -match '(?m)^name\s*=\s*"khronos_api"\s*$' -and
    $ManifestText -match '(?m)^version\s*=\s*"3\.1\.0"\s*$' -and
    $ManifestText -match '(?m)^license\s*=\s*"Apache-2\.0"\s*$' -and
    $ManifestText -match '(?m)^repository\s*=\s*"https://github\.com/brendanzab/gl-rs/"\s*$' -and
    $ManifestText -match '(?m)^readme\s*=\s*"README\.md"\s*$' -and
    $ManifestText -match '(?m)^include\s*=\s*\[' -and
    $BuildDeclarationMode -in @("IMPLICIT_ROOT_BUILD_RS", "EXPLICIT_BUILD_RS")
)
if (-not $ManifestIdentityValid) {
    throw "Pinned khronos_api manifest identity, include list, repository or build-script boundary changed."
}
foreach ($glob in @(
    '"/api/xml/**/*.xml"', '"/api_angle/scripts/**/*.xml"', '"/api_egl/api/**/*.xml"',
    '"/api_webgl/specs/latest/**/*.idl"', '"/api_webgl/extensions/**/extension.xml"'
)) {
    if (-not $ManifestText.Contains($glob)) { throw "Pinned package manifest is missing include glob $glob." }
}

$BuildText = $ParentArtifacts["khronos_api/build.rs"].Content
$BuildDiscoveryValid = (
    $BuildText.Contains('join("api_webgl/extensions")') -and
    $BuildText.Contains('ext_name != "template"') -and
    $BuildText.Contains('path.join("extension.xml")') -and
    $BuildText.Contains('include_bytes!')
)
if (-not $BuildDiscoveryValid) {
    throw "Pinned khronos_api build.rs no longer matches the WebGL extension discovery logic."
}

$LibraryText = $ParentArtifacts["khronos_api/src/lib.rs"].Content
$DirectIncludes = @(
    "api/xml/gl.xml", "api/xml/glx.xml", "api/xml/wgl.xml", "api_egl/api/egl.xml",
    "api_angle/scripts/gl_angle_ext.xml", "api_angle/scripts/egl_angle_ext.xml",
    "api_webgl/specs/latest/1.0/webgl.idl", "api_webgl/specs/latest/2.0/webgl2.idl"
)
foreach ($include in $DirectIncludes) {
    if (-not $LibraryText.Contains("../$include")) { throw "Pinned library source is missing direct include ../$include." }
}

# Verify the package directory and submodule gitlinks in the immutable parent Git tree.
$GitDirectory = Join-Path ([IO.Path]::GetTempPath()) ("meowCord-khronos-api-parent-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $GitDirectory -Force | Out-Null
try {
    & git -C $GitDirectory init --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize pinned parent Git verification store." }
    & git -C $GitDirectory fetch --quiet --no-tags --depth=1 "https://github.com/$ParentRepository.git" $ParentCommit
    if ($LASTEXITCODE -ne 0) { throw "Could not fetch pinned gl-rs parent commit." }

    $PackageTreeLine = @(& git -C $GitDirectory ls-tree $ParentCommit "khronos_api" 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $PackageTreeLine.Count -ne 1) { throw "Could not resolve khronos_api package directory in parent Git tree." }
    $PackageTreeValid = [regex]::IsMatch([string]$PackageTreeLine[0], '^040000 tree [0-9a-f]{40}\s+khronos_api$')
    if (-not $PackageTreeValid) { throw "Pinned parent Git tree does not contain khronos_api as a package directory." }

    $GitModulesText = $ParentArtifacts[".gitmodules"].Content
    foreach ($module in $Modules) {
        $section = '[submodule "khronos_api/' + $module.Path + '"]'
        $modulePath = "path = khronos_api/$($module.Path)"
        $moduleUrl = "url = https://github.com/$($module.Repository).git"
        if (-not $GitModulesText.Contains($section) -or -not $GitModulesText.Contains($modulePath) -or -not $GitModulesText.Contains($moduleUrl)) {
            throw "Pinned .gitmodules is missing exact path/URL mapping for $($module.Path)."
        }

        $treeLine = @(& git -C $GitDirectory ls-tree $ParentCommit "khronos_api/$($module.Path)" 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0 -or $treeLine.Count -ne 1) { throw "Could not resolve parent gitlink khronos_api/$($module.Path)." }
        $match = [regex]::Match([string]$treeLine[0], '^160000 commit (?<sha>[0-9a-f]{40})\s+khronos_api/')
        if (-not $match.Success -or $match.Groups["sha"].Value -cne $module.Commit) {
            throw "Parent gitlink for $($module.Path) does not match pinned commit $($module.Commit)."
        }

        $SourceRows.Add([pscustomobject]@{
            Project = "slint-tokio"; Package = $Package; Version = $Version
            EvidenceType = "PINNED_GIT_SUBMODULE_LINK"; SourceRepository = $module.Repository
            SourceCommit = $module.Commit; SourcePath = $module.Path
            ExpectedGitBlobSha1 = ""; ActualGitBlobSha1 = ""; SizeBytes = 0; Sha256 = ""; ArtifactPath = ""
            ArchivePath = ""; ArchiveSha256 = ""; ArchiveMatchesPinnedSource = ""
            LicenseSignal = "PARENT_GITLINK_COMMIT_VERIFIED"
        })
    }
}
finally {
    if (Test-Path -LiteralPath $GitDirectory) { Remove-Item -LiteralPath $GitDirectory -Recurse -Force }
}

$PayloadCrosswalk = New-Object System.Collections.Generic.List[object]
foreach ($payload in $PayloadRows) {
    $mapping = $null
    foreach ($module in $Modules) {
        if ([string]$payload.RelativePath -ceq $module.Prefix -or ([string]$payload.RelativePath).StartsWith("$($module.Prefix)/", [StringComparison]::Ordinal)) {
            $mapping = $module
            break
        }
    }
    if ($null -eq $mapping) { throw "Package payload path has no pinned submodule mapping: $($payload.RelativePath)" }
    $sourcePath = ([string]$payload.RelativePath).Substring($mapping.Prefix.Length).TrimStart("/")
    $destination = Join-Path (Join-Path $OutputDirectory "submodule-payload") ($mapping.Repository.Replace("/", "_") + "/" + $mapping.Commit + "/" + $sourcePath)
    $source = Copy-PinnedSource $mapping.Repository $mapping.Commit $sourcePath $destination "PINNED_PACKAGE_SPEC_OR_REGISTRY_INPUT" "" ([string]$payload.RelativePath) ([string]$payload.Sha256)
    $role = "PACKAGE_INCLUDE_GLOB_ONLY"
    if ($payload.RelativePath -ceq "api_webgl/extensions/template/extension.xml") {
        $role = "PACKAGED_TEMPLATE_NOT_RUNTIME_EXTENSION"
    } elseif ($payload.RelativePath -match '^api_webgl/extensions/[^/]+/extension\.xml$') {
        $role = "BUILD_SCRIPT_DISCOVERED_INCLUDE_BYTES"
    } elseif ($payload.RelativePath -match '^api_webgl/extensions/(proposals|rejected)/[^/]+/extension\.xml$') {
        $role = "PACKAGE_INCLUDE_GLOB_ONLY_NOT_RUNTIME_EXTENSION"
    } elseif ($DirectIncludes -contains $payload.RelativePath) {
        $role = "LIBRARY_DIRECT_INCLUDE_BYTES"
    }
    $PayloadCrosswalk.Add([pscustomobject]@{
        Project = "slint-tokio"; Package = $Package; Version = $Version
        ArchivePath = $payload.RelativePath; PayloadRole = $role
        SourceRepository = $mapping.Repository; SourceCommit = $mapping.Commit; SourcePath = $sourcePath
        GitBlobSha1 = $source.Result.ActualGitBlobSha1; SizeBytes = $source.Result.SizeBytes
        SourceSha256 = $source.Result.Sha256; ArchiveSha256 = $payload.Sha256
        ArchiveMatchesPinnedSource = "True"; LicenseSignal = Get-LicenseSignal $source.Content
    })
}

$ExpectedSplit = @{
    "KhronosGroup/OpenGL-Registry" = 3
    "KhronosGroup/EGL-Registry" = 1
    "KhronosGroup/WebGL" = 57
    "google/angle" = 5
}
foreach ($entry in $ExpectedSplit.GetEnumerator()) {
    if (@($PayloadCrosswalk | Where-Object SourceRepository -eq $entry.Key).Count -ne $entry.Value) {
        throw "Pinned payload input count changed for $($entry.Key)."
    }
}
if (@($PayloadCrosswalk | Where-Object PayloadRole -eq "BUILD_SCRIPT_DISCOVERED_INCLUDE_BYTES").Count -ne 36 -or
    @($PayloadCrosswalk | Where-Object PayloadRole -eq "PACKAGED_TEMPLATE_NOT_RUNTIME_EXTENSION").Count -ne 1) {
    throw "WebGL build discovery must resolve to 36 extension XML files plus one packaged template."
}
if (@($PayloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/OpenGL-Registry" -and $_.LicenseSignal -eq "INLINE_APACHE_2_0_TERMS" }).Count -ne 3 -or
    @($PayloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/EGL-Registry" -and $_.LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID" }).Count -ne 1 -or
    @($PayloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/WebGL" -and $_.SourcePath -match '\.idl$' -and $_.LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID" }).Count -ne 2 -or
    @($PayloadCrosswalk | Where-Object { $_.SourceRepository -eq "google/angle" -and $_.SourcePath -match '^(scripts/gl_angle_ext|scripts/egl_angle_ext)\.xml$' -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_REFERENCE" }).Count -ne 2) {
    throw "Pinned registry/specification header notice signals changed."
}

$ContextRows = New-Object System.Collections.Generic.List[object]
$ContextFiles = @(
    [pscustomobject]@{ Repository = "KhronosGroup/OpenGL-Registry"; Commit = $Modules[0].Commit; Path = "README.adoc" },
    [pscustomobject]@{ Repository = "KhronosGroup/EGL-Registry"; Commit = $Modules[1].Commit; Path = "README.md" },
    [pscustomobject]@{ Repository = "KhronosGroup/WebGL"; Commit = $Modules[2].Commit; Path = "README.md" },
    [pscustomobject]@{ Repository = "google/angle"; Commit = $Modules[3].Commit; Path = "LICENSE" },
    [pscustomobject]@{ Repository = "google/angle"; Commit = $Modules[3].Commit; Path = "AUTHORS" }
)
foreach ($context in $ContextFiles) {
    $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $context.Repository.Replace("/", "_") + "/" + $context.Commit)) $context.Path
    $captured = Copy-PinnedSource $context.Repository $context.Commit $context.Path $destination "SUBMODULE_README_OR_LICENSE_CONTEXT"
    $ContextRows.Add([pscustomobject]@{
        Repository = $context.Repository; Commit = $context.Commit; Path = $context.Path
        GitBlobSha1 = $captured.Result.ActualGitBlobSha1; SizeBytes = $captured.Result.SizeBytes
        Sha256 = $captured.Result.Sha256; LicenseSignal = Get-LicenseSignal $captured.Content
    })
}
if (@($ContextRows | Where-Object { $_.Repository -eq "google/angle" -and $_.Path -eq "LICENSE" -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_TERMS" }).Count -ne 1) {
    throw "Pinned ANGLE LICENSE text does not contain the expected BSD-style redistribution terms."
}

$AbsenceRows = New-Object System.Collections.Generic.List[object]
$AbsenceNames = @("LICENSE", "LICENSE.txt", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "COPYRIGHT", "NOTICE")
foreach ($module in @($Modules | Where-Object { $_.Path -in @("api", "api_egl", "api_webgl") })) {
    foreach ($name in $AbsenceNames) {
        $expectedError = "Pinned upstream Git tree has no regular blob for $($module.Repository)/$name at commit $($module.Commit)."
        try {
            $blob = Get-PinnedGitBlobSha1 -Repository $module.Repository -Commit $module.Commit -Path $name
            $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $module.Repository.Replace("/", "_") + "/" + $module.Commit)) ("root-license-probe/" + $name)
            $captured = Copy-PinnedSource $module.Repository $module.Commit $name $destination "ROOT_LICENSE_OR_NOTICE_TEXT" $blob
            $AbsenceRows.Add([pscustomobject]@{ Repository = $module.Repository; Commit = $module.Commit; Path = $name; Status = "PRESENT"; GitBlobSha1 = $captured.Result.ActualGitBlobSha1; Sha256 = $captured.Result.Sha256 })
        } catch {
            if ($_.Exception.Message -cne $expectedError) { throw }
            $AbsenceRows.Add([pscustomobject]@{ Repository = $module.Repository; Commit = $module.Commit; Path = $name; Status = "ABSENT"; GitBlobSha1 = ""; Sha256 = "" })
        }
    }
}
if ($AbsenceRows.Count -ne 21 -or @($AbsenceRows | Where-Object Status -ne "ABSENT").Count -ne 0) {
    throw "Expected 21 absent root-level license/notice paths across pinned OpenGL/EGL/WebGL source trees."
}

$SourceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$PayloadCrosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-input-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$ContextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-context.csv") -NoTypeInformation -Encoding UTF8
$AbsenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-root-license-probes.csv") -NoTypeInformation -Encoding UTF8

$Summary = @(
    "# P0.74 khronos_api 3.1.0 pinned source evidence",
    "",
    "- Parent repository: $ParentRepository",
    "- Parent commit: $ParentCommit",
    "- Workspace member and package directory: verified.",
    "- Submodule gitlinks: $($Modules.Count) verified against the parent commit.",
    "- Published package payload files matched against immutable source bytes: $($PayloadCrosswalk.Count).",
    "- Package input split: OpenGL=3; EGL=1; WebGL=57 (2 IDL and 55 extension XML, including 18 proposal/rejected files); ANGLE=5.",
    "- Runtime WebGL extension XML: 36; packaged template excluded by build.rs: 1; nested proposal/rejected XML packaged by the include glob but not discovered by the root-level runtime build loop: 18.",
    "- OpenGL XML inputs: Apache-2.0 header text.",
    "- EGL XML and WebGL IDL inputs: inline permission notices without SPDX identifiers.",
    "- ANGLE extension XML inputs: BSD-style LICENSE reference; pinned ANGLE LICENSE terms and AUTHORS captured.",
    "- Root license/notice probes at OpenGL, EGL and WebGL commits: $($AbsenceRows.Count) verified absent paths.",
    "",
    "Evidence classification is not a legal opinion. The P0.17 row remains OPEN; no redistribution approval is implied."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-summary.md") -Value $Summary -Encoding UTF8

$ManifestPath = Join-Path $OutputDirectory "khronos-api-3.1.0-source-sha256.csv"
$ManifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Sort-Object FullName)) {
    if ($file.FullName -ceq $ManifestPath) { continue }
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $ManifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$ManifestRows | Export-Csv -LiteralPath $ManifestPath -NoTypeInformation -Encoding UTF8
Clear-PinnedGitSourceStores

# Expected absent-path probes use git rev-parse and can leave exit code 128 behind.
# All probe outcomes were validated above, so expose successful exporter completion to the caller.
$global:LASTEXITCODE = 0

Write-Host "[PASS] Pinned parent package, workspace, build script and library source verified."
Write-Host "[PASS] Four exact submodule gitlinks and 66 archive-to-source SHA-256 comparisons verified."
Write-Host "[PASS] Registry/specification notice signals and ANGLE license text captured separately."
Write-Host "[PASS] 21 exact root-level license/notice absence probes verified."
Write-Host "[PASS] P0.17 review remains OPEN; no legal clearance is inferred."

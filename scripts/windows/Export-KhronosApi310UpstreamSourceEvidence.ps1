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
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-khronos-api-3.1.0-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$expectedPackage = "khronos_api"
$expectedVersion = "3.1.0"
$expectedChecksum = "e2db585e1d738fc771bf08a151420d3ed193d9d895a36df7f6f8a9456b911ddc"
$parentRepository = "rust-windowing/gl-rs"
$parentCommit = "ea503e8d5fb6d73c6030e6191ce738cd3bf3433e"
$modules = @(
    [pscustomobject]@{ Path = "api"; Repository = "KhronosGroup/OpenGL-Registry"; Commit = "85d924a5165e7206f4c73c8c10307658dc2bbe10"; ArchivePrefix = "api"; ContextFiles = @("README.adoc") },
    [pscustomobject]@{ Path = "api_egl"; Repository = "KhronosGroup/EGL-Registry"; Commit = "b6b558e7042d67fc7543383bb0e13a075f21d8ab"; ArchivePrefix = "api_egl"; ContextFiles = @("README.md") },
    [pscustomobject]@{ Path = "api_webgl"; Repository = "KhronosGroup/WebGL"; Commit = "c987f075bfdca44119175c41f547d849c08983a3"; ArchivePrefix = "api_webgl"; ContextFiles = @("README.md") },
    [pscustomobject]@{ Path = "api_angle"; Repository = "google/angle"; Commit = "7403dd2cd3764fe96660fe09892e764e9ae1dbca"; ArchivePrefix = "api_angle"; ContextFiles = @("LICENSE", "AUTHORS") }
)
$parentFiles = @(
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
function Get-ArchivePathMapping([string]$RelativePath) {
    foreach ($module in $modules) {
        $prefix = "$($module.ArchivePrefix)/"
        if ($RelativePath.StartsWith($prefix, [System.StringComparison]::Ordinal)) {
            return [pscustomobject]@{
                Repository = $module.Repository; Commit = $module.Commit
                ModulePath = $module.Path; SourcePath = $RelativePath.Substring($prefix.Length)
            }
        }
    }
    throw "Package payload path does not map to a pinned git submodule: $RelativePath"
}
function Get-LicenseSignal([string]$Text) {
    $scan = if ($Text.Length -gt 12000) { $Text.Substring(0, 12000) } else { $Text }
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
    [string]$EvidenceType, [string]$Repository, [string]$Commit, [string]$SourcePath,
    [string]$ArtifactPath, [string]$GitBlob, [string]$Sha256, [int64]$Size,
    [string]$ArchivePath = "", [string]$ArchiveSha256 = "", [string]$LicenseSignal = ""
) {
    $Rows.Add([pscustomobject]@{
        Project = "slint-tokio"; Package = $expectedPackage; Version = $expectedVersion
        EvidenceType = $EvidenceType; SourceRepository = $Repository; SourceCommit = $Commit
        SourcePath = $SourcePath; ExpectedGitBlobSha1 = $GitBlob; ActualGitBlobSha1 = $GitBlob
        SizeBytes = $Size; Sha256 = $Sha256; ArtifactPath = $ArtifactPath
        ArchivePath = $ArchivePath; ArchiveSha256 = $ArchiveSha256
        ArchiveMatchesPinnedSource = if (-not [string]::IsNullOrEmpty($ArchivePath)) { "True" } else { "" }
        LicenseSignal = $LicenseSignal
    })
}
function Copy-PinnedSource(
    [string]$Repository, [string]$Commit, [string]$Path, [string]$Destination,
    [string]$EvidenceType, [string]$ExpectedBlob = "", [string]$ArchivePath = "", [string]$ArchiveSha256 = ""
) {
    $result = Get-PinnedGitSourceFile -Repository $Repository -Commit $Commit -Path $Path -Destination $Destination
    if (-not [string]::IsNullOrWhiteSpace($ExpectedBlob) -and $result.ActualGitBlobSha1 -cne $ExpectedBlob) {
        throw "Pinned source Git blob changed for $Repository/$Path at $Commit."
    }
    if (-not [string]::IsNullOrWhiteSpace($ArchivePath) -and $result.Sha256 -cne $ArchiveSha256) {
        throw "Published crate payload differs from pinned submodule source for $ArchivePath."
    }
    $relativeArtifact = $Destination.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $content = Get-Content -LiteralPath $Destination -Raw
    Add-SourceRecord $sourceRows $EvidenceType $Repository $Commit $Path $relativeArtifact $result.ActualGitBlobSha1 $result.Sha256 $result.SizeBytes $ArchivePath $ArchiveSha256 (Get-LicenseSignal $content)
    return [pscustomobject]@{ Result = $result; Content = $content; ArtifactPath = $relativeArtifact }
}

$archiveCsv = Join-Path $ArchiveEvidenceDirectory "khronos-api-3.1.0-crate-archives.csv"
$payloadCsv = Join-Path $ArchiveEvidenceDirectory "khronos-api-3.1.0-package-payload.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf) -or -not (Test-Path -LiteralPath $payloadCsv -PathType Leaf)) {
    throw "Exact khronos_api archive and package-payload evidence must exist before upstream-source capture."
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
if ($archiveRows.Count -ne 1 -or $archiveRows[0].Package -cne $expectedPackage -or
    $archiveRows[0].Version -cne $expectedVersion -or $archiveRows[0].Project -cne "slint-tokio" -or
    $archiveRows[0].CargoLockChecksumSha256 -cne $expectedChecksum -or
    $archiveRows[0].ArchiveSha256 -cne $expectedChecksum -or $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archiveRows[0].SourceRepository -cne $parentRepository -or $archiveRows[0].VcsCommit -cne $parentCommit) {
    throw "Published khronos_api archive evidence does not reconcile with the exact lockfile and pinned upstream source."
}
$payloadRows = @(Import-Csv -LiteralPath $payloadCsv)
if ($payloadRows.Count -ne 48 -or @($payloadRows | Where-Object Role -eq "BUILD_SCRIPT_DISCOVERED_INCLUDE_BYTES").Count -ne 36 -or
    @($payloadRows | Where-Object Role -eq "PACKAGED_TEMPLATE_NOT_RUNTIME_EXTENSION").Count -ne 1) {
    throw "Expected 48 package payload files, including 36 runtime WebGL extensions and one packaged template."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$sourceRows = New-Object System.Collections.Generic.List[object]
$parentArtifacts = @{}
foreach ($file in $parentFiles) {
    $artifactRelativePath = if ($file.Path -ceq ".gitmodules") { "git-submodules.txt" } else { $file.Path }
    $destination = Join-Path (Join-Path $OutputDirectory "gl-rs-parent") $artifactRelativePath
    $source = Copy-PinnedSource $parentRepository $parentCommit $file.Path $destination $file.Type $file.Blob
    $parentArtifacts[$file.Path] = $source
}

$manifestText = $parentArtifacts["khronos_api/Cargo.toml"].Content
$workspaceText = $parentArtifacts["Cargo.toml"].Content
$workspaceMembers = [regex]::Match($workspaceText, '(?ms)^\[workspace\]\s*members\s*=\s*\[(?<body>.*?)\]')
if (-not $workspaceMembers.Success -or
    $workspaceMembers.Groups["body"].Value -notmatch '(?m)^\s*"khronos_api"\s*,?\s*
if ($manifestText -notmatch '(?m)^name\s*=\s*"khronos_api"\s*$' -or
    $manifestText -notmatch '(?m)^version\s*=\s*"3\.1\.0"\s*$' -or
    $manifestText -notmatch '(?m)^license\s*=\s*"Apache-2\.0"\s*$' -or
    $manifestText -notmatch '(?m)^build\s*=\s*"build\.rs"\s*$' -or
    $manifestText -notmatch '(?m)^repository\s*=\s*"https://github\.com/brendanzab/gl-rs/"\s*$') {
    throw "Pinned khronos_api package manifest no longer matches the selected identity and build boundary."
}
foreach ($pattern in @("/api/xml/**/*.xml", "/api_angle/scripts/**/*.xml", "/api_egl/api/**/*.xml", "/api_webgl/specs/latest/**/*.idl", "/api_webgl/extensions/**/extension.xml")) {
    if (-not $manifestText.Contains($pattern)) { throw "Pinned Cargo.toml no longer includes payload glob '$pattern'." }
}
$buildText = $parentArtifacts["khronos_api/build.rs"].Content
if ($buildText -notmatch 'join\("api_webgl/extensions"\)' -or $buildText -notmatch 'ext_name\s*!=\s*"template"' -or
    $buildText -notmatch 'extension\.xml') {
    throw "Pinned khronos_api build.rs no longer discovers WebGL extension XML files as expected."
}
$libText = $parentArtifacts["khronos_api/src/lib.rs"].Content
foreach ($include in @(
    "../api/xml/gl.xml", "../api/xml/glx.xml", "../api/xml/wgl.xml", "../api_egl/api/egl.xml",
    "../api_angle/scripts/gl_angle_ext.xml", "../api_angle/scripts/egl_angle_ext.xml",
    "../api_webgl/specs/latest/1.0/webgl.idl", "../api_webgl/specs/latest/2.0/webgl2.idl"
)) {
    if (-not $libText.Contains($include)) { throw "Pinned khronos_api library source is missing include path $include." }
}

$gitDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-khronos-api-parent-git-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $gitDirectory -Force | Out-Null
try {
    & git -C $gitDirectory init --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize pinned gl-rs gitlink verification store." }
    & git -C $gitDirectory fetch --quiet --no-tags --depth=1 "https://github.com/$parentRepository.git" $parentCommit
    if ($LASTEXITCODE -ne 0) { throw "Could not fetch pinned gl-rs parent commit for gitlink verification." }
        $packageTreeLine = @(& git -C $gitDirectory ls-tree $parentCommit "khronos_api" 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $packageTreeLine.Count -ne 1) { throw "Could not resolve pinned khronos_api package directory in the parent Git tree." }
    $packageTreeMatch = [regex]::Match([string]$packageTreeLine[0], '^040000 tree (?<sha>[0-9a-f]{40})\s+khronos_api
    foreach ($module in $modules) {
        $section = [regex]::Escape("khronos_api/$($module.Path)")
        $path = [regex]::Escape("khronos_api/$($module.Path)")
        $url = [regex]::Escape("https://github.com/$($module.Repository).git")
        $modulePattern = '(?ms)^\[submodule "' + $section + '"\]\s*path\s*=\s*' + $path + '\s*url\s*=\s*' + $url + '\s*$'
        if ($gitmodulesText -notmatch $modulePattern) { throw "Pinned .gitmodules URL/path mapping mismatch for $($module.Path)." }
        $treeLine = @(& git -C $gitDirectory ls-tree $parentCommit "khronos_api/$($module.Path)" 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0 -or $treeLine.Count -ne 1) { throw "Could not resolve pinned gitlink khronos_api/$($module.Path)." }
        $match = [regex]::Match([string]$treeLine[0], '^160000 commit (?<sha>[0-9a-f]{40})\s+khronos_api/')
        if (-not $match.Success -or $match.Groups["sha"].Value -cne $module.Commit) {
            throw "Parent gitlink khronos_api/$($module.Path) does not match expected submodule commit $($module.Commit)."
        }
        $sourceRows.Add([pscustomobject]@{
            Project = "slint-tokio"; Package = $expectedPackage; Version = $expectedVersion
            EvidenceType = "PINNED_GIT_SUBMODULE_LINK"; SourceRepository = $module.Repository
            SourceCommit = $module.Commit; SourcePath = $module.Path; ExpectedGitBlobSha1 = ""
            ActualGitBlobSha1 = ""; SizeBytes = 0; Sha256 = ""; ArtifactPath = ""
            ArchivePath = ""; ArchiveSha256 = ""; ArchiveMatchesPinnedSource = ""
            LicenseSignal = "PARENT_GITLINK_COMMIT_VERIFIED"
        })
    }
}
finally {
    if (Test-Path -LiteralPath $gitDirectory) { Remove-Item -LiteralPath $gitDirectory -Recurse -Force }
}

$payloadCrosswalk = New-Object System.Collections.Generic.List[object]
foreach ($payload in $payloadRows) {
    $mapping = Get-ArchivePathMapping ([string]$payload.RelativePath)
    $destination = Join-Path (Join-Path $OutputDirectory "submodule-payload") ($mapping.Repository.Replace("/", "_") + "/" + $mapping.Commit + "/" + $mapping.SourcePath)
    $source = Copy-PinnedSource $mapping.Repository $mapping.Commit $mapping.SourcePath $destination "PINNED_PACKAGE_SPEC_OR_REGISTRY_INPUT" "" ([string]$payload.RelativePath) ([string]$payload.Sha256)
    $payloadCrosswalk.Add([pscustomobject]@{
        Project = "slint-tokio"; Package = $expectedPackage; Version = $expectedVersion
        ArchivePath = $payload.RelativePath; PayloadRole = $payload.Role
        SourceRepository = $mapping.Repository; SourceCommit = $mapping.Commit; SourcePath = $mapping.SourcePath
        GitBlobSha1 = $source.Result.ActualGitBlobSha1; SizeBytes = $source.Result.SizeBytes
        SourceSha256 = $source.Result.Sha256; ArchiveSha256 = $payload.Sha256
        ArchiveMatchesPinnedSource = "True"; LicenseSignal = Get-LicenseSignal $source.Content
    })
}

$contextRows = New-Object System.Collections.Generic.List[object]
foreach ($module in $modules) {
    foreach ($relative in $module.ContextFiles) {
        $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $module.Repository.Replace("/", "_") + "/" + $module.Commit)) $relative
        $source = Copy-PinnedSource $module.Repository $module.Commit $relative $destination "SUBMODULE_README_OR_LICENSE_CONTEXT"
        $contextRows.Add([pscustomobject]@{
            Repository = $module.Repository; Commit = $module.Commit; Path = $relative
            GitBlobSha1 = $source.Result.ActualGitBlobSha1; SizeBytes = $source.Result.SizeBytes
            Sha256 = $source.Result.Sha256; LicenseSignal = Get-LicenseSignal $source.Content
        })
    }
}

$absencePaths = @("LICENSE", "LICENSE.txt", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "COPYRIGHT", "NOTICE")
$absenceRepos = @($modules | Where-Object { $_.Path -in @("api", "api_egl", "api_webgl") })
$absenceRows = New-Object System.Collections.Generic.List[object]
foreach ($module in $absenceRepos) {
    foreach ($candidate in $absencePaths) {
        try {
            $blob = Get-PinnedGitBlobSha1 -Repository $module.Repository -Commit $module.Commit -Path $candidate
            if ($blob -match '^[0-9a-f]{40}$') {
                $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $module.Repository.Replace("/", "_") + "/" + $module.Commit)) ("root-license-probe/" + $candidate)
                $source = Copy-PinnedSource $module.Repository $module.Commit $candidate $destination "ROOT_LICENSE_OR_NOTICE_TEXT"
                $absenceRows.Add([pscustomobject]@{
                    Repository = $module.Repository; Commit = $module.Commit; Path = $candidate
                    Status = "PRESENT"; GitBlobSha1 = $source.Result.ActualGitBlobSha1; Sha256 = $source.Result.Sha256
                })
                continue
            }
            throw "Pinned Git lookup returned an invalid blob identity for $candidate."
        }
        catch {
            $message = $_.Exception.Message
            $expectedAbsent = "Pinned upstream Git tree has no regular blob for $($module.Repository)/$candidate at commit $($module.Commit)."
            if ($message -cne $expectedAbsent) { throw "Unable to prove root license/notice path status for $($module.Repository)/$candidate. $message" }
            $absenceRows.Add([pscustomobject]@{
                Repository = $module.Repository; Commit = $module.Commit; Path = $candidate
                Status = "ABSENT"; GitBlobSha1 = ""; Sha256 = ""
            })
        }
    }
}

$openGl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/OpenGL-Registry" })
$egl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/EGL-Registry" })
$webgl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/WebGL" })
$angle = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "google/angle" })
if ($openGl.Count -ne 3 -or $egl.Count -ne 1 -or $webgl.Count -ne 39 -or $angle.Count -ne 5) {
    throw "Pinned submodule input counts changed; expected OpenGL=3, EGL=1, WebGL=39, ANGLE=5."
}
if (@($openGl | Where-Object LicenseSignal -eq "INLINE_APACHE_2_0_TERMS").Count -ne 3) {
    throw "All three pinned OpenGL XML inputs must retain inline Apache-2.0 text."
}
if (@($egl | Where-Object LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID").Count -ne 1) {
    throw "Pinned EGL API XML must retain its inline permission notice."
}
if (@($webgl | Where-Object { $_.SourcePath -match '\.idl$' -and $_.LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID" }).Count -ne 2) {
    throw "Both pinned WebGL IDL files must retain inline permission notices."
}
if (@($angle | Where-Object { $_.SourcePath -in @("scripts/gl_angle_ext.xml", "scripts/egl_angle_ext.xml") -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_REFERENCE" }).Count -ne 2) {
    throw "Both pinned ANGLE extension XML inputs must retain BSD-style license references."
}
if (@($contextRows | Where-Object { $_.Repository -eq "google/angle" -and $_.Path -eq "LICENSE" -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_TERMS" }).Count -ne 1) {
    throw "Pinned ANGLE LICENSE text must retain the complete BSD-style redistribution conditions."
}
if (@($absenceRows | Where-Object { $_.Status -eq "PRESENT" }).Count -ne 0) {
    throw "Unexpected root-level Khronos submodule license/notice text appeared; review the evidence model."
}

$contextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-context.csv") -NoTypeInformation -Encoding UTF8
$absenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-root-license-probes.csv") -NoTypeInformation -Encoding UTF8
$payloadCrosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-input-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$sourceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-evidence.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.74 khronos_api 3.1.0 Pinned Source and Registry Input Evidence", "",
    "- Parent source: $parentRepository at $parentCommit",
    "- Submodules: OpenGL Registry, EGL Registry, WebGL, and Google ANGLE, each pinned by a parent gitlink.",
    "- Package payload files reconciled byte-for-byte with pinned submodule sources: $($payloadCrosswalk.Count)",
    "- Input split: OpenGL=$($openGl.Count); EGL=$($egl.Count); WebGL=$($webgl.Count); ANGLE=$($angle.Count)",
    "- Runtime WebGL extension XML: 36; template extension XML is packaged but excluded by build.rs.",
    "- OpenGL XML files: Apache-2.0 license text found in the three pinned file headers.",
    "- EGL XML and WebGL IDL: inline permission notices found without an SPDX identifier in the scanned prefix.",
    "- ANGLE extension XML: BSD-style LICENSE reference; pinned ANGLE LICENSE and AUTHORS captured.",
    "- Root LICENSE/NOTICE probes at pinned OpenGL, EGL and WebGL commits: $($absenceRows.Count) paths checked.",
    "",
    "These are source-origin and notice facts, not a legal compatibility opinion. The P0.17 row remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "khronos-api-3.1.0-source-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Clear-PinnedGitSourceStores

Write-Host "[PASS] Parent package sources and all four submodule gitlinks match immutable commits."
Write-Host "[PASS] All 48 published spec/registry payload files match their pinned source bytes."
Write-Host "[PASS] File-level OpenGL, EGL, WebGL and ANGLE notice evidence is captured separately."
Write-Host "[PASS] Root license/notice absence probes were verified at exact OpenGL/EGL/WebGL commits."
Write-Host "[PASS] Package SPDX metadata is not treated as automatic clearance for external registry payloads."
) {
    throw "Pinned gl-rs workspace manifest does not declare khronos_api as a workspace member."
}

if ($manifestText -notmatch '(?m)^name\s*=\s*"khronos_api"\s*$' -or
    $manifestText -notmatch '(?m)^version\s*=\s*"3\.1\.0"\s*$' -or
    $manifestText -notmatch '(?m)^license\s*=\s*"Apache-2\.0"\s*$' -or
    $manifestText -notmatch '(?m)^build\s*=\s*"build\.rs"\s*$' -or
    $manifestText -notmatch '(?m)^repository\s*=\s*"https://github\.com/brendanzab/gl-rs/"\s*$') {
    throw "Pinned khronos_api package manifest no longer matches the selected identity and build boundary."
}
foreach ($pattern in @("/api/xml/**/*.xml", "/api_angle/scripts/**/*.xml", "/api_egl/api/**/*.xml", "/api_webgl/specs/latest/**/*.idl", "/api_webgl/extensions/**/extension.xml")) {
    if (-not $manifestText.Contains($pattern)) { throw "Pinned Cargo.toml no longer includes payload glob '$pattern'." }
}
$buildText = $parentArtifacts["khronos_api/build.rs"].Content
if ($buildText -notmatch 'join\("api_webgl/extensions"\)' -or $buildText -notmatch 'ext_name\s*!=\s*"template"' -or
    $buildText -notmatch 'extension\.xml') {
    throw "Pinned khronos_api build.rs no longer discovers WebGL extension XML files as expected."
}
$libText = $parentArtifacts["khronos_api/src/lib.rs"].Content
foreach ($include in @(
    "../api/xml/gl.xml", "../api/xml/glx.xml", "../api/xml/wgl.xml", "../api_egl/api/egl.xml",
    "../api_angle/scripts/gl_angle_ext.xml", "../api_angle/scripts/egl_angle_ext.xml",
    "../api_webgl/specs/latest/1.0/webgl.idl", "../api_webgl/specs/latest/2.0/webgl2.idl"
)) {
    if (-not $libText.Contains($include)) { throw "Pinned khronos_api library source is missing include path $include." }
}

$gitDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-khronos-api-parent-git-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $gitDirectory -Force | Out-Null
try {
    & git -C $gitDirectory init --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize pinned gl-rs gitlink verification store." }
    & git -C $gitDirectory fetch --quiet --no-tags --depth=1 "https://github.com/$parentRepository.git" $parentCommit
    if ($LASTEXITCODE -ne 0) { throw "Could not fetch pinned gl-rs parent commit for gitlink verification." }
    $gitmodulesText = $parentArtifacts[".gitmodules"].Content
    foreach ($module in $modules) {
        $section = [regex]::Escape("khronos_api/$($module.Path)")
        $path = [regex]::Escape("khronos_api/$($module.Path)")
        $url = [regex]::Escape("https://github.com/$($module.Repository).git")
        $modulePattern = '(?ms)^\[submodule "' + $section + '"\]\s*path\s*=\s*' + $path + '\s*url\s*=\s*' + $url + '\s*$'
        if ($gitmodulesText -notmatch $modulePattern) { throw "Pinned .gitmodules URL/path mapping mismatch for $($module.Path)." }
        $treeLine = @(& git -C $gitDirectory ls-tree $parentCommit "khronos_api/$($module.Path)" 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0 -or $treeLine.Count -ne 1) { throw "Could not resolve pinned gitlink khronos_api/$($module.Path)." }
        $match = [regex]::Match([string]$treeLine[0], '^160000 commit (?<sha>[0-9a-f]{40})\s+khronos_api/')
        if (-not $match.Success -or $match.Groups["sha"].Value -cne $module.Commit) {
            throw "Parent gitlink khronos_api/$($module.Path) does not match expected submodule commit $($module.Commit)."
        }
        $sourceRows.Add([pscustomobject]@{
            Project = "slint-tokio"; Package = $expectedPackage; Version = $expectedVersion
            EvidenceType = "PINNED_GIT_SUBMODULE_LINK"; SourceRepository = $module.Repository
            SourceCommit = $module.Commit; SourcePath = $module.Path; ExpectedGitBlobSha1 = ""
            ActualGitBlobSha1 = ""; SizeBytes = 0; Sha256 = ""; ArtifactPath = ""
            ArchivePath = ""; ArchiveSha256 = ""; ArchiveMatchesPinnedSource = ""
            LicenseSignal = "PARENT_GITLINK_COMMIT_VERIFIED"
        })
    }
}
finally {
    if (Test-Path -LiteralPath $gitDirectory) { Remove-Item -LiteralPath $gitDirectory -Recurse -Force }
}

$payloadCrosswalk = New-Object System.Collections.Generic.List[object]
foreach ($payload in $payloadRows) {
    $mapping = Get-ArchivePathMapping ([string]$payload.RelativePath)
    $destination = Join-Path (Join-Path $OutputDirectory "submodule-payload") ($mapping.Repository.Replace("/", "_") + "/" + $mapping.Commit + "/" + $mapping.SourcePath)
    $source = Copy-PinnedSource $mapping.Repository $mapping.Commit $mapping.SourcePath $destination "PINNED_PACKAGE_SPEC_OR_REGISTRY_INPUT" "" ([string]$payload.RelativePath) ([string]$payload.Sha256)
    $payloadCrosswalk.Add([pscustomobject]@{
        Project = "slint-tokio"; Package = $expectedPackage; Version = $expectedVersion
        ArchivePath = $payload.RelativePath; PayloadRole = $payload.Role
        SourceRepository = $mapping.Repository; SourceCommit = $mapping.Commit; SourcePath = $mapping.SourcePath
        GitBlobSha1 = $source.Result.ActualGitBlobSha1; SizeBytes = $source.Result.SizeBytes
        SourceSha256 = $source.Result.Sha256; ArchiveSha256 = $payload.Sha256
        ArchiveMatchesPinnedSource = "True"; LicenseSignal = Get-LicenseSignal $source.Content
    })
}

$contextRows = New-Object System.Collections.Generic.List[object]
foreach ($module in $modules) {
    foreach ($relative in $module.ContextFiles) {
        $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $module.Repository.Replace("/", "_") + "/" + $module.Commit)) $relative
        $source = Copy-PinnedSource $module.Repository $module.Commit $relative $destination "SUBMODULE_README_OR_LICENSE_CONTEXT"
        $contextRows.Add([pscustomobject]@{
            Repository = $module.Repository; Commit = $module.Commit; Path = $relative
            GitBlobSha1 = $source.Result.ActualGitBlobSha1; SizeBytes = $source.Result.SizeBytes
            Sha256 = $source.Result.Sha256; LicenseSignal = Get-LicenseSignal $source.Content
        })
    }
}

$absencePaths = @("LICENSE", "LICENSE.txt", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "COPYRIGHT", "NOTICE")
$absenceRepos = @($modules | Where-Object { $_.Path -in @("api", "api_egl", "api_webgl") })
$absenceRows = New-Object System.Collections.Generic.List[object]
foreach ($module in $absenceRepos) {
    foreach ($candidate in $absencePaths) {
        try {
            $blob = Get-PinnedGitBlobSha1 -Repository $module.Repository -Commit $module.Commit -Path $candidate
            if ($blob -match '^[0-9a-f]{40}$') {
                $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $module.Repository.Replace("/", "_") + "/" + $module.Commit)) ("root-license-probe/" + $candidate)
                $source = Copy-PinnedSource $module.Repository $module.Commit $candidate $destination "ROOT_LICENSE_OR_NOTICE_TEXT"
                $absenceRows.Add([pscustomobject]@{
                    Repository = $module.Repository; Commit = $module.Commit; Path = $candidate
                    Status = "PRESENT"; GitBlobSha1 = $source.Result.ActualGitBlobSha1; Sha256 = $source.Result.Sha256
                })
                continue
            }
            throw "Pinned Git lookup returned an invalid blob identity for $candidate."
        }
        catch {
            $message = $_.Exception.Message
            $expectedAbsent = "Pinned upstream Git tree has no regular blob for $($module.Repository)/$candidate at commit $($module.Commit)."
            if ($message -cne $expectedAbsent) { throw "Unable to prove root license/notice path status for $($module.Repository)/$candidate. $message" }
            $absenceRows.Add([pscustomobject]@{
                Repository = $module.Repository; Commit = $module.Commit; Path = $candidate
                Status = "ABSENT"; GitBlobSha1 = ""; Sha256 = ""
            })
        }
    }
}

$openGl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/OpenGL-Registry" })
$egl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/EGL-Registry" })
$webgl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/WebGL" })
$angle = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "google/angle" })
if ($openGl.Count -ne 3 -or $egl.Count -ne 1 -or $webgl.Count -ne 39 -or $angle.Count -ne 5) {
    throw "Pinned submodule input counts changed; expected OpenGL=3, EGL=1, WebGL=39, ANGLE=5."
}
if (@($openGl | Where-Object LicenseSignal -eq "INLINE_APACHE_2_0_TERMS").Count -ne 3) {
    throw "All three pinned OpenGL XML inputs must retain inline Apache-2.0 text."
}
if (@($egl | Where-Object LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID").Count -ne 1) {
    throw "Pinned EGL API XML must retain its inline permission notice."
}
if (@($webgl | Where-Object { $_.SourcePath -match '\.idl$' -and $_.LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID" }).Count -ne 2) {
    throw "Both pinned WebGL IDL files must retain inline permission notices."
}
if (@($angle | Where-Object { $_.SourcePath -in @("scripts/gl_angle_ext.xml", "scripts/egl_angle_ext.xml") -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_REFERENCE" }).Count -ne 2) {
    throw "Both pinned ANGLE extension XML inputs must retain BSD-style license references."
}
if (@($contextRows | Where-Object { $_.Repository -eq "google/angle" -and $_.Path -eq "LICENSE" -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_TERMS" }).Count -ne 1) {
    throw "Pinned ANGLE LICENSE text must retain the complete BSD-style redistribution conditions."
}
if (@($absenceRows | Where-Object { $_.Status -eq "PRESENT" }).Count -ne 0) {
    throw "Unexpected root-level Khronos submodule license/notice text appeared; review the evidence model."
}

$contextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-context.csv") -NoTypeInformation -Encoding UTF8
$absenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-root-license-probes.csv") -NoTypeInformation -Encoding UTF8
$payloadCrosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-input-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$sourceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-evidence.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.74 khronos_api 3.1.0 Pinned Source and Registry Input Evidence", "",
    "- Parent source: $parentRepository at $parentCommit",
    "- Submodules: OpenGL Registry, EGL Registry, WebGL, and Google ANGLE, each pinned by a parent gitlink.",
    "- Package payload files reconciled byte-for-byte with pinned submodule sources: $($payloadCrosswalk.Count)",
    "- Input split: OpenGL=$($openGl.Count); EGL=$($egl.Count); WebGL=$($webgl.Count); ANGLE=$($angle.Count)",
    "- Runtime WebGL extension XML: 36; template extension XML is packaged but excluded by build.rs.",
    "- OpenGL XML files: Apache-2.0 license text found in the three pinned file headers.",
    "- EGL XML and WebGL IDL: inline permission notices found without an SPDX identifier in the scanned prefix.",
    "- ANGLE extension XML: BSD-style LICENSE reference; pinned ANGLE LICENSE and AUTHORS captured.",
    "- Root LICENSE/NOTICE probes at pinned OpenGL, EGL and WebGL commits: $($absenceRows.Count) paths checked.",
    "",
    "These are source-origin and notice facts, not a legal compatibility opinion. The P0.17 row remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "khronos-api-3.1.0-source-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Clear-PinnedGitSourceStores

Write-Host "[PASS] Parent package sources and all four submodule gitlinks match immutable commits."
Write-Host "[PASS] All 48 published spec/registry payload files match their pinned source bytes."
Write-Host "[PASS] File-level OpenGL, EGL, WebGL and ANGLE notice evidence is captured separately."
Write-Host "[PASS] Root license/notice absence probes were verified at exact OpenGL/EGL/WebGL commits."
Write-Host "[PASS] Package SPDX metadata is not treated as automatic clearance for external registry payloads."
)
    if (-not $packageTreeMatch.Success) { throw "Pinned gl-rs parent Git tree does not contain khronos_api as a package directory." }
$gitmodulesText = $parentArtifacts[".gitmodules"].Content
    foreach ($module in $modules) {
        $section = [regex]::Escape("khronos_api/$($module.Path)")
        $path = [regex]::Escape("khronos_api/$($module.Path)")
        $url = [regex]::Escape("https://github.com/$($module.Repository).git")
        $modulePattern = '(?ms)^\[submodule "' + $section + '"\]\s*path\s*=\s*' + $path + '\s*url\s*=\s*' + $url + '\s*$'
        if ($gitmodulesText -notmatch $modulePattern) { throw "Pinned .gitmodules URL/path mapping mismatch for $($module.Path)." }
        $treeLine = @(& git -C $gitDirectory ls-tree $parentCommit "khronos_api/$($module.Path)" 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0 -or $treeLine.Count -ne 1) { throw "Could not resolve pinned gitlink khronos_api/$($module.Path)." }
        $match = [regex]::Match([string]$treeLine[0], '^160000 commit (?<sha>[0-9a-f]{40})\s+khronos_api/')
        if (-not $match.Success -or $match.Groups["sha"].Value -cne $module.Commit) {
            throw "Parent gitlink khronos_api/$($module.Path) does not match expected submodule commit $($module.Commit)."
        }
        $sourceRows.Add([pscustomobject]@{
            Project = "slint-tokio"; Package = $expectedPackage; Version = $expectedVersion
            EvidenceType = "PINNED_GIT_SUBMODULE_LINK"; SourceRepository = $module.Repository
            SourceCommit = $module.Commit; SourcePath = $module.Path; ExpectedGitBlobSha1 = ""
            ActualGitBlobSha1 = ""; SizeBytes = 0; Sha256 = ""; ArtifactPath = ""
            ArchivePath = ""; ArchiveSha256 = ""; ArchiveMatchesPinnedSource = ""
            LicenseSignal = "PARENT_GITLINK_COMMIT_VERIFIED"
        })
    }
}
finally {
    if (Test-Path -LiteralPath $gitDirectory) { Remove-Item -LiteralPath $gitDirectory -Recurse -Force }
}

$payloadCrosswalk = New-Object System.Collections.Generic.List[object]
foreach ($payload in $payloadRows) {
    $mapping = Get-ArchivePathMapping ([string]$payload.RelativePath)
    $destination = Join-Path (Join-Path $OutputDirectory "submodule-payload") ($mapping.Repository.Replace("/", "_") + "/" + $mapping.Commit + "/" + $mapping.SourcePath)
    $source = Copy-PinnedSource $mapping.Repository $mapping.Commit $mapping.SourcePath $destination "PINNED_PACKAGE_SPEC_OR_REGISTRY_INPUT" "" ([string]$payload.RelativePath) ([string]$payload.Sha256)
    $payloadCrosswalk.Add([pscustomobject]@{
        Project = "slint-tokio"; Package = $expectedPackage; Version = $expectedVersion
        ArchivePath = $payload.RelativePath; PayloadRole = $payload.Role
        SourceRepository = $mapping.Repository; SourceCommit = $mapping.Commit; SourcePath = $mapping.SourcePath
        GitBlobSha1 = $source.Result.ActualGitBlobSha1; SizeBytes = $source.Result.SizeBytes
        SourceSha256 = $source.Result.Sha256; ArchiveSha256 = $payload.Sha256
        ArchiveMatchesPinnedSource = "True"; LicenseSignal = Get-LicenseSignal $source.Content
    })
}

$contextRows = New-Object System.Collections.Generic.List[object]
foreach ($module in $modules) {
    foreach ($relative in $module.ContextFiles) {
        $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $module.Repository.Replace("/", "_") + "/" + $module.Commit)) $relative
        $source = Copy-PinnedSource $module.Repository $module.Commit $relative $destination "SUBMODULE_README_OR_LICENSE_CONTEXT"
        $contextRows.Add([pscustomobject]@{
            Repository = $module.Repository; Commit = $module.Commit; Path = $relative
            GitBlobSha1 = $source.Result.ActualGitBlobSha1; SizeBytes = $source.Result.SizeBytes
            Sha256 = $source.Result.Sha256; LicenseSignal = Get-LicenseSignal $source.Content
        })
    }
}

$absencePaths = @("LICENSE", "LICENSE.txt", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "COPYRIGHT", "NOTICE")
$absenceRepos = @($modules | Where-Object { $_.Path -in @("api", "api_egl", "api_webgl") })
$absenceRows = New-Object System.Collections.Generic.List[object]
foreach ($module in $absenceRepos) {
    foreach ($candidate in $absencePaths) {
        try {
            $blob = Get-PinnedGitBlobSha1 -Repository $module.Repository -Commit $module.Commit -Path $candidate
            if ($blob -match '^[0-9a-f]{40}$') {
                $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $module.Repository.Replace("/", "_") + "/" + $module.Commit)) ("root-license-probe/" + $candidate)
                $source = Copy-PinnedSource $module.Repository $module.Commit $candidate $destination "ROOT_LICENSE_OR_NOTICE_TEXT"
                $absenceRows.Add([pscustomobject]@{
                    Repository = $module.Repository; Commit = $module.Commit; Path = $candidate
                    Status = "PRESENT"; GitBlobSha1 = $source.Result.ActualGitBlobSha1; Sha256 = $source.Result.Sha256
                })
                continue
            }
            throw "Pinned Git lookup returned an invalid blob identity for $candidate."
        }
        catch {
            $message = $_.Exception.Message
            $expectedAbsent = "Pinned upstream Git tree has no regular blob for $($module.Repository)/$candidate at commit $($module.Commit)."
            if ($message -cne $expectedAbsent) { throw "Unable to prove root license/notice path status for $($module.Repository)/$candidate. $message" }
            $absenceRows.Add([pscustomobject]@{
                Repository = $module.Repository; Commit = $module.Commit; Path = $candidate
                Status = "ABSENT"; GitBlobSha1 = ""; Sha256 = ""
            })
        }
    }
}

$openGl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/OpenGL-Registry" })
$egl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/EGL-Registry" })
$webgl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/WebGL" })
$angle = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "google/angle" })
if ($openGl.Count -ne 3 -or $egl.Count -ne 1 -or $webgl.Count -ne 39 -or $angle.Count -ne 5) {
    throw "Pinned submodule input counts changed; expected OpenGL=3, EGL=1, WebGL=39, ANGLE=5."
}
if (@($openGl | Where-Object LicenseSignal -eq "INLINE_APACHE_2_0_TERMS").Count -ne 3) {
    throw "All three pinned OpenGL XML inputs must retain inline Apache-2.0 text."
}
if (@($egl | Where-Object LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID").Count -ne 1) {
    throw "Pinned EGL API XML must retain its inline permission notice."
}
if (@($webgl | Where-Object { $_.SourcePath -match '\.idl$' -and $_.LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID" }).Count -ne 2) {
    throw "Both pinned WebGL IDL files must retain inline permission notices."
}
if (@($angle | Where-Object { $_.SourcePath -in @("scripts/gl_angle_ext.xml", "scripts/egl_angle_ext.xml") -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_REFERENCE" }).Count -ne 2) {
    throw "Both pinned ANGLE extension XML inputs must retain BSD-style license references."
}
if (@($contextRows | Where-Object { $_.Repository -eq "google/angle" -and $_.Path -eq "LICENSE" -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_TERMS" }).Count -ne 1) {
    throw "Pinned ANGLE LICENSE text must retain the complete BSD-style redistribution conditions."
}
if (@($absenceRows | Where-Object { $_.Status -eq "PRESENT" }).Count -ne 0) {
    throw "Unexpected root-level Khronos submodule license/notice text appeared; review the evidence model."
}

$contextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-context.csv") -NoTypeInformation -Encoding UTF8
$absenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-root-license-probes.csv") -NoTypeInformation -Encoding UTF8
$payloadCrosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-input-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$sourceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-evidence.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.74 khronos_api 3.1.0 Pinned Source and Registry Input Evidence", "",
    "- Parent source: $parentRepository at $parentCommit",
    "- Submodules: OpenGL Registry, EGL Registry, WebGL, and Google ANGLE, each pinned by a parent gitlink.",
    "- Package payload files reconciled byte-for-byte with pinned submodule sources: $($payloadCrosswalk.Count)",
    "- Input split: OpenGL=$($openGl.Count); EGL=$($egl.Count); WebGL=$($webgl.Count); ANGLE=$($angle.Count)",
    "- Runtime WebGL extension XML: 36; template extension XML is packaged but excluded by build.rs.",
    "- OpenGL XML files: Apache-2.0 license text found in the three pinned file headers.",
    "- EGL XML and WebGL IDL: inline permission notices found without an SPDX identifier in the scanned prefix.",
    "- ANGLE extension XML: BSD-style LICENSE reference; pinned ANGLE LICENSE and AUTHORS captured.",
    "- Root LICENSE/NOTICE probes at pinned OpenGL, EGL and WebGL commits: $($absenceRows.Count) paths checked.",
    "",
    "These are source-origin and notice facts, not a legal compatibility opinion. The P0.17 row remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "khronos-api-3.1.0-source-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Clear-PinnedGitSourceStores

Write-Host "[PASS] Parent package sources and all four submodule gitlinks match immutable commits."
Write-Host "[PASS] All 48 published spec/registry payload files match their pinned source bytes."
Write-Host "[PASS] File-level OpenGL, EGL, WebGL and ANGLE notice evidence is captured separately."
Write-Host "[PASS] Root license/notice absence probes were verified at exact OpenGL/EGL/WebGL commits."
Write-Host "[PASS] Package SPDX metadata is not treated as automatic clearance for external registry payloads."
) {
    throw "Pinned gl-rs workspace manifest does not declare khronos_api as a workspace member."
}

if ($manifestText -notmatch '(?m)^name\s*=\s*"khronos_api"\s*$' -or
    $manifestText -notmatch '(?m)^version\s*=\s*"3\.1\.0"\s*$' -or
    $manifestText -notmatch '(?m)^license\s*=\s*"Apache-2\.0"\s*$' -or
    $manifestText -notmatch '(?m)^build\s*=\s*"build\.rs"\s*$' -or
    $manifestText -notmatch '(?m)^repository\s*=\s*"https://github\.com/brendanzab/gl-rs/"\s*$') {
    throw "Pinned khronos_api package manifest no longer matches the selected identity and build boundary."
}
foreach ($pattern in @("/api/xml/**/*.xml", "/api_angle/scripts/**/*.xml", "/api_egl/api/**/*.xml", "/api_webgl/specs/latest/**/*.idl", "/api_webgl/extensions/**/extension.xml")) {
    if (-not $manifestText.Contains($pattern)) { throw "Pinned Cargo.toml no longer includes payload glob '$pattern'." }
}
$buildText = $parentArtifacts["khronos_api/build.rs"].Content
if ($buildText -notmatch 'join\("api_webgl/extensions"\)' -or $buildText -notmatch 'ext_name\s*!=\s*"template"' -or
    $buildText -notmatch 'extension\.xml') {
    throw "Pinned khronos_api build.rs no longer discovers WebGL extension XML files as expected."
}
$libText = $parentArtifacts["khronos_api/src/lib.rs"].Content
foreach ($include in @(
    "../api/xml/gl.xml", "../api/xml/glx.xml", "../api/xml/wgl.xml", "../api_egl/api/egl.xml",
    "../api_angle/scripts/gl_angle_ext.xml", "../api_angle/scripts/egl_angle_ext.xml",
    "../api_webgl/specs/latest/1.0/webgl.idl", "../api_webgl/specs/latest/2.0/webgl2.idl"
)) {
    if (-not $libText.Contains($include)) { throw "Pinned khronos_api library source is missing include path $include." }
}

$gitDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-khronos-api-parent-git-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $gitDirectory -Force | Out-Null
try {
    & git -C $gitDirectory init --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize pinned gl-rs gitlink verification store." }
    & git -C $gitDirectory fetch --quiet --no-tags --depth=1 "https://github.com/$parentRepository.git" $parentCommit
    if ($LASTEXITCODE -ne 0) { throw "Could not fetch pinned gl-rs parent commit for gitlink verification." }
    $gitmodulesText = $parentArtifacts[".gitmodules"].Content
    foreach ($module in $modules) {
        $section = [regex]::Escape("khronos_api/$($module.Path)")
        $path = [regex]::Escape("khronos_api/$($module.Path)")
        $url = [regex]::Escape("https://github.com/$($module.Repository).git")
        $modulePattern = '(?ms)^\[submodule "' + $section + '"\]\s*path\s*=\s*' + $path + '\s*url\s*=\s*' + $url + '\s*$'
        if ($gitmodulesText -notmatch $modulePattern) { throw "Pinned .gitmodules URL/path mapping mismatch for $($module.Path)." }
        $treeLine = @(& git -C $gitDirectory ls-tree $parentCommit "khronos_api/$($module.Path)" 2>&1 | ForEach-Object { $_.ToString() })
        if ($LASTEXITCODE -ne 0 -or $treeLine.Count -ne 1) { throw "Could not resolve pinned gitlink khronos_api/$($module.Path)." }
        $match = [regex]::Match([string]$treeLine[0], '^160000 commit (?<sha>[0-9a-f]{40})\s+khronos_api/')
        if (-not $match.Success -or $match.Groups["sha"].Value -cne $module.Commit) {
            throw "Parent gitlink khronos_api/$($module.Path) does not match expected submodule commit $($module.Commit)."
        }
        $sourceRows.Add([pscustomobject]@{
            Project = "slint-tokio"; Package = $expectedPackage; Version = $expectedVersion
            EvidenceType = "PINNED_GIT_SUBMODULE_LINK"; SourceRepository = $module.Repository
            SourceCommit = $module.Commit; SourcePath = $module.Path; ExpectedGitBlobSha1 = ""
            ActualGitBlobSha1 = ""; SizeBytes = 0; Sha256 = ""; ArtifactPath = ""
            ArchivePath = ""; ArchiveSha256 = ""; ArchiveMatchesPinnedSource = ""
            LicenseSignal = "PARENT_GITLINK_COMMIT_VERIFIED"
        })
    }
}
finally {
    if (Test-Path -LiteralPath $gitDirectory) { Remove-Item -LiteralPath $gitDirectory -Recurse -Force }
}

$payloadCrosswalk = New-Object System.Collections.Generic.List[object]
foreach ($payload in $payloadRows) {
    $mapping = Get-ArchivePathMapping ([string]$payload.RelativePath)
    $destination = Join-Path (Join-Path $OutputDirectory "submodule-payload") ($mapping.Repository.Replace("/", "_") + "/" + $mapping.Commit + "/" + $mapping.SourcePath)
    $source = Copy-PinnedSource $mapping.Repository $mapping.Commit $mapping.SourcePath $destination "PINNED_PACKAGE_SPEC_OR_REGISTRY_INPUT" "" ([string]$payload.RelativePath) ([string]$payload.Sha256)
    $payloadCrosswalk.Add([pscustomobject]@{
        Project = "slint-tokio"; Package = $expectedPackage; Version = $expectedVersion
        ArchivePath = $payload.RelativePath; PayloadRole = $payload.Role
        SourceRepository = $mapping.Repository; SourceCommit = $mapping.Commit; SourcePath = $mapping.SourcePath
        GitBlobSha1 = $source.Result.ActualGitBlobSha1; SizeBytes = $source.Result.SizeBytes
        SourceSha256 = $source.Result.Sha256; ArchiveSha256 = $payload.Sha256
        ArchiveMatchesPinnedSource = "True"; LicenseSignal = Get-LicenseSignal $source.Content
    })
}

$contextRows = New-Object System.Collections.Generic.List[object]
foreach ($module in $modules) {
    foreach ($relative in $module.ContextFiles) {
        $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $module.Repository.Replace("/", "_") + "/" + $module.Commit)) $relative
        $source = Copy-PinnedSource $module.Repository $module.Commit $relative $destination "SUBMODULE_README_OR_LICENSE_CONTEXT"
        $contextRows.Add([pscustomobject]@{
            Repository = $module.Repository; Commit = $module.Commit; Path = $relative
            GitBlobSha1 = $source.Result.ActualGitBlobSha1; SizeBytes = $source.Result.SizeBytes
            Sha256 = $source.Result.Sha256; LicenseSignal = Get-LicenseSignal $source.Content
        })
    }
}

$absencePaths = @("LICENSE", "LICENSE.txt", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "COPYRIGHT", "NOTICE")
$absenceRepos = @($modules | Where-Object { $_.Path -in @("api", "api_egl", "api_webgl") })
$absenceRows = New-Object System.Collections.Generic.List[object]
foreach ($module in $absenceRepos) {
    foreach ($candidate in $absencePaths) {
        try {
            $blob = Get-PinnedGitBlobSha1 -Repository $module.Repository -Commit $module.Commit -Path $candidate
            if ($blob -match '^[0-9a-f]{40}$') {
                $destination = Join-Path (Join-Path $OutputDirectory ("submodule-context/" + $module.Repository.Replace("/", "_") + "/" + $module.Commit)) ("root-license-probe/" + $candidate)
                $source = Copy-PinnedSource $module.Repository $module.Commit $candidate $destination "ROOT_LICENSE_OR_NOTICE_TEXT"
                $absenceRows.Add([pscustomobject]@{
                    Repository = $module.Repository; Commit = $module.Commit; Path = $candidate
                    Status = "PRESENT"; GitBlobSha1 = $source.Result.ActualGitBlobSha1; Sha256 = $source.Result.Sha256
                })
                continue
            }
            throw "Pinned Git lookup returned an invalid blob identity for $candidate."
        }
        catch {
            $message = $_.Exception.Message
            $expectedAbsent = "Pinned upstream Git tree has no regular blob for $($module.Repository)/$candidate at commit $($module.Commit)."
            if ($message -cne $expectedAbsent) { throw "Unable to prove root license/notice path status for $($module.Repository)/$candidate. $message" }
            $absenceRows.Add([pscustomobject]@{
                Repository = $module.Repository; Commit = $module.Commit; Path = $candidate
                Status = "ABSENT"; GitBlobSha1 = ""; Sha256 = ""
            })
        }
    }
}

$openGl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/OpenGL-Registry" })
$egl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/EGL-Registry" })
$webgl = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "KhronosGroup/WebGL" })
$angle = @($payloadCrosswalk | Where-Object { $_.SourceRepository -eq "google/angle" })
if ($openGl.Count -ne 3 -or $egl.Count -ne 1 -or $webgl.Count -ne 39 -or $angle.Count -ne 5) {
    throw "Pinned submodule input counts changed; expected OpenGL=3, EGL=1, WebGL=39, ANGLE=5."
}
if (@($openGl | Where-Object LicenseSignal -eq "INLINE_APACHE_2_0_TERMS").Count -ne 3) {
    throw "All three pinned OpenGL XML inputs must retain inline Apache-2.0 text."
}
if (@($egl | Where-Object LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID").Count -ne 1) {
    throw "Pinned EGL API XML must retain its inline permission notice."
}
if (@($webgl | Where-Object { $_.SourcePath -match '\.idl$' -and $_.LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID" }).Count -ne 2) {
    throw "Both pinned WebGL IDL files must retain inline permission notices."
}
if (@($angle | Where-Object { $_.SourcePath -in @("scripts/gl_angle_ext.xml", "scripts/egl_angle_ext.xml") -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_REFERENCE" }).Count -ne 2) {
    throw "Both pinned ANGLE extension XML inputs must retain BSD-style license references."
}
if (@($contextRows | Where-Object { $_.Repository -eq "google/angle" -and $_.Path -eq "LICENSE" -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_TERMS" }).Count -ne 1) {
    throw "Pinned ANGLE LICENSE text must retain the complete BSD-style redistribution conditions."
}
if (@($absenceRows | Where-Object { $_.Status -eq "PRESENT" }).Count -ne 0) {
    throw "Unexpected root-level Khronos submodule license/notice text appeared; review the evidence model."
}

$contextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-context.csv") -NoTypeInformation -Encoding UTF8
$absenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-submodule-root-license-probes.csv") -NoTypeInformation -Encoding UTF8
$payloadCrosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-input-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$sourceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-evidence.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.74 khronos_api 3.1.0 Pinned Source and Registry Input Evidence", "",
    "- Parent source: $parentRepository at $parentCommit",
    "- Submodules: OpenGL Registry, EGL Registry, WebGL, and Google ANGLE, each pinned by a parent gitlink.",
    "- Package payload files reconciled byte-for-byte with pinned submodule sources: $($payloadCrosswalk.Count)",
    "- Input split: OpenGL=$($openGl.Count); EGL=$($egl.Count); WebGL=$($webgl.Count); ANGLE=$($angle.Count)",
    "- Runtime WebGL extension XML: 36; template extension XML is packaged but excluded by build.rs.",
    "- OpenGL XML files: Apache-2.0 license text found in the three pinned file headers.",
    "- EGL XML and WebGL IDL: inline permission notices found without an SPDX identifier in the scanned prefix.",
    "- ANGLE extension XML: BSD-style LICENSE reference; pinned ANGLE LICENSE and AUTHORS captured.",
    "- Root LICENSE/NOTICE probes at pinned OpenGL, EGL and WebGL commits: $($absenceRows.Count) paths checked.",
    "",
    "These are source-origin and notice facts, not a legal compatibility opinion. The P0.17 row remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "khronos-api-3.1.0-source-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "khronos-api-3.1.0-source-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Clear-PinnedGitSourceStores

Write-Host "[PASS] Parent package sources and all four submodule gitlinks match immutable commits."
Write-Host "[PASS] All 48 published spec/registry payload files match their pinned source bytes."
Write-Host "[PASS] File-level OpenGL, EGL, WebGL and ANGLE notice evidence is captured separately."
Write-Host "[PASS] Root license/notice absence probes were verified at exact OpenGL/EGL/WebGL commits."
Write-Host "[PASS] Package SPDX metadata is not treated as automatic clearance for external registry payloads."

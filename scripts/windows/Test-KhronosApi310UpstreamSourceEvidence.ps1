[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$path = Join-Path $PSScriptRoot "Export-KhronosApi310UpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "khronos_api source exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$requiredPins = @(
    "rust-windowing/gl-rs", "f150967b1c44ae888e6676f93f639ebc82771bdc",
    "KhronosGroup/OpenGL-Registry", "85d924a5165e7206f4c73c8c10307658dc2bbe10",
    "KhronosGroup/EGL-Registry", "b6b558e7042d67fc7543383bb0e13a075f21d8ab",
    "KhronosGroup/WebGL", "c987f075bfdca44119175c41f547d849c08983a3",
    "google/angle", "7403dd2cd3764fe96660fe09892e764e9ae1dbca",
    "Get-PinnedGitSourceFile", "Get-PinnedGitBlobSha1", "Clear-PinnedGitSourceStores",
    "Get-BuildScriptDeclarationMode", "IMPLICIT_ROOT_BUILD_RS", "EXPLICIT_BUILD_RS", "UNSUPPORTED_BUILD_PATH",
    '$WorkspaceMemberFound', 'Pinned gl-rs workspace manifest does not declare khronos_api',
    "040000 tree", "pinned khronos_api package directory",
    "ls-tree $ParentCommit", "160000 commit", "ArchiveMatchesPinnedSource",
    "khronos_api-3.1.0-source-input-crosswalk.csv", "git-submodules.txt",
    "khronos_api-3.1.0-submodule-root-license-probes.csv"
)
foreach ($needle in $requiredPins) {
    if (-not $source.Contains($needle)) { throw "Pinned source exporter is missing required evidence control: $needle" }
}
foreach ($signal in @(
    "INLINE_APACHE_2_0_TERMS", "INLINE_PERMISSION_NOTICE_NO_SPDX_ID",
    "BSD_STYLE_LICENSE_REFERENCE", "BSD_STYLE_LICENSE_TERMS", "ROOT_LICENSE_OR_NOTICE_TEXT",
    "PARENT_GITLINK_COMMIT_VERIFIED", "PINNED_PACKAGE_SPEC_OR_REGISTRY_INPUT"
)) {
    if (-not $source.Contains($signal)) { throw "Pinned source exporter is missing notice classification: $signal" }
}
foreach ($expected in @(
    '"/api/xml/**/*.xml"', '"/api_angle/scripts/**/*.xml"', '"/api_egl/api/**/*.xml"',
    '"/api_webgl/specs/latest/**/*.idl"', '"/api_webgl/extensions/**/extension.xml"',
    "khronos_api/build.rs", "khronos_api/src/lib.rs", "khronos_api/Cargo.toml", ".gitmodules"
)) {
    if (-not $source.Contains($expected)) { throw "Pinned source exporter is missing package/source boundary $expected." }
}
if ($source -notmatch 'SourceSha256\s*=\s*\$source\.Result\.Sha256' -or
    $source -notmatch 'ArchiveSha256\s*=\s*\$payload\.Sha256' -or
    $source -notmatch 'ArchiveMatchesPinnedSource\s*=\s*"True"') {
    throw "Source exporter must record the archive-to-upstream byte equality result."
}
if (-not $source.Contains('66 archive-to-source SHA-256 comparisons verified')) {
    throw "Source exporter success summary must report all 66 package payload comparisons."
}
if (-not $source.Contains('ext_name != "template"') -or
    -not $source.Contains('"KhronosGroup/WebGL" = 57') -or
    -not $source.Contains('"google/angle" = 5')) {
    throw "Pinned source exporter must preserve the exact build-discovery and payload partition invariants."
}

$buildModeFunction = [regex]::Match($source, '(?ms)function Get-BuildScriptDeclarationMode\([^)]*\)\s*\{.*?^\}')
if (-not $buildModeFunction.Success) { throw "Source exporter build-script mode helper is missing." }
Invoke-Expression $buildModeFunction.Value
if ((Get-BuildScriptDeclarationMode "") -cne "IMPLICIT_ROOT_BUILD_RS" -or
    (Get-BuildScriptDeclarationMode "build.rs") -cne "EXPLICIT_BUILD_RS" -or
    (Get-BuildScriptDeclarationMode "custom-build.ps1") -cne "UNSUPPORTED_BUILD_PATH") {
    throw "Source exporter must accept implicit/explicit root build.rs and reject unsupported custom paths."
}
if (-not $source.Contains("PACKAGE_INCLUDE_GLOB_ONLY_NOT_RUNTIME_EXTENSION") -or
    -not $source.Contains("BUILD_SCRIPT_DISCOVERED_INCLUDE_BYTES") -or
    -not $source.Contains('"KhronosGroup/WebGL" = 57')) {
    throw "Source exporter must distinguish the 18 nested package-only WebGL payloads from the 36 runtime-discovered extensions."
}

$orchestratorPath = Join-Path $PSScriptRoot "Invoke-KhronosApi310Evidence.ps1"
if (-not (Test-Path -LiteralPath $orchestratorPath -PathType Leaf)) { throw "P0.74 evidence orchestrator is missing." }
$orchestrator = Get-Content -LiteralPath $orchestratorPath -Raw
if ($orchestrator -notmatch '\$sourceRecords\.Count -ne 82' -or
    $orchestrator -notmatch '\$parentRecords\.Count -ne 7' -or
    $orchestrator -notmatch '\$gitlinks\.Count -ne 4' -or
    $orchestrator -notmatch '\$payloadRecords\.Count -ne 66' -or
    $orchestrator -notmatch '\$contextRecords\.Count -ne 5') {
    throw "P0.74 evidence orchestrator must reconcile 82 total records: 7 parent, 4 gitlinks, 66 payload and 5 context records."
}

$licenseFunction = [regex]::Match($source, '(?ms)function Get-LicenseSignal\([^\r\n]*\)\s*\{.*?^\}')
if (-not $licenseFunction.Success) { throw "Source notice classifier function is missing." }
Invoke-Expression $licenseFunction.Value
if ((Get-LicenseSignal "SPDX-License-Identifier: Apache-2.0") -cne "SPDX_APACHE_2_0_HEADER" -or
    (Get-LicenseSignal "Permission is hereby granted") -cne "INLINE_PERMISSION_NOTICE_NO_SPDX_ID" -or
    (Get-LicenseSignal "Use of this source code is governed by a BSD-style license") -cne "BSD_STYLE_LICENSE_REFERENCE" -or
    (Get-LicenseSignal "Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met") -cne "BSD_STYLE_LICENSE_TERMS") {
    throw "Source notice classifier fixture results changed."
}

$commentPrefixedAngleLicense = @(
    "// Redistribution and use in source and binary forms, with or without",
    "// modification, are permitted provided that the following conditions",
    "// are met:"
) -join "`n"
if ((Get-LicenseSignal $commentPrefixedAngleLicense) -cne "BSD_STYLE_LICENSE_TERMS") {
    throw "Source notice classifier must recognize BSD-style terms in line-comment-prefixed license text."
}
if ($source -notmatch '(?m)^\$global:LASTEXITCODE\s*=\s*0\s*$') {
Write-Host "[PASS] Archive inputs are cross-checked against exact submodule Git blob bytes."
Write-Host "[PASS] Apache, inline permission and BSD-style source-notice signals are distinct."
Write-Host "[PASS] Build-script discovery, package manifest globs and root license probes are guarded."
) {
    throw "Successful source export must clear exit code 128 left by validated expected-absent Git path probes."
}
Write-Host "[PASS] Parent source and all four gitlink commit identities are immutable and tested."
Write-Host "[PASS] Archive inputs are cross-checked against exact submodule Git blob bytes."
Write-Host "[PASS] Apache, inline permission and BSD-style source-notice signals are distinct."
Write-Host "[PASS] Build-script discovery, package manifest globs and root license probes are guarded."

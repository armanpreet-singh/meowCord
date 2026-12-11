[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporterPath = Join-Path $PSScriptRoot "Export-GlGenerator014UpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporterPath -PathType Leaf)) { throw "gl_generator pinned-source exporter is missing." }
$exporter = Get-Content -LiteralPath $exporterPath -Raw

function Get-TomlString([string]$Text, [string]$Section, [string]$Key) {
    $sectionPattern = [regex]::Escape($Section)
    $sectionMatch = [regex]::Match($Text, "(?ms)^\[$sectionPattern\]\s*(?<body>.*?)(?=^\[|\z)")
    if (-not $sectionMatch.Success) { return "" }
    $keyPattern = [regex]::Escape($Key)
    $match = [regex]::Match([string]$sectionMatch.Groups["body"].Value, "(?m)^\s*$keyPattern\s*=\s*""(?<v>[^""]*)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["v"].Value }
    return ""
}
function Assert-GlGeneratorManifest([string]$Text) {
    if ((Get-TomlString $Text "package" "name") -cne "gl_generator" -or
        (Get-TomlString $Text "package" "version") -cne "0.14.0" -or
        (Get-TomlString $Text "package" "license") -cne "Apache-2.0" -or
        (Get-TomlString $Text "package" "repository") -cne "https://github.com/brendanzab/gl-rs/" -or
        (Get-TomlString $Text "package" "readme") -cne "README.md" -or
        -not [string]::IsNullOrEmpty((Get-TomlString $Text "package" "license-file")) -or
        -not [string]::IsNullOrEmpty((Get-TomlString $Text "package" "build")) -or
        -not [string]::IsNullOrEmpty((Get-TomlString $Text "package" "links"))) {
        throw "gl_generator package manifest identity, Apache-2.0 declaration, repository or build boundary mismatch."
    }
}
$fixture = @'
[package]
name = "gl_generator"
version = "0.14.0"
license = "Apache-2.0"
repository = "https://github.com/brendanzab/gl-rs/"
readme = "README.md"
'@
Assert-GlGeneratorManifest $fixture

$mutated = $fixture.Replace('version = "0.14.0"', 'version = "0.13.0"')
$rejected = $false
try { Assert-GlGeneratorManifest $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed gl_generator version." }
$mutated = $fixture.Replace('license = "Apache-2.0"', 'license = "MIT"')
$rejected = $false
try { Assert-GlGeneratorManifest $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed SPDX expression." }
$mutated = $fixture.Replace('repository = "https://github.com/brendanzab/gl-rs/"', 'repository = "https://example.invalid/other"')
$rejected = $false
try { Assert-GlGeneratorManifest $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed repository declaration." }
$mutated = $fixture + [Environment]::NewLine + 'build = "build.rs"'
$rejected = $false
try { Assert-GlGeneratorManifest $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject an unexpected build script declaration." }

$expectedPins = @(
    "rust-windowing/gl-rs",
    "ea503e8d5fb6d73c6030e6191ce738cd3bf3433e",
    "1a95dfc23a2b4a9a2f5ab41d194f8bfda3cabec42af4e39f08c339eb2a0c124d",
    "e49ff88c9812101d5a7c048e0146ba7bb50ec62d",
    "36d3e707b6c9adc64560b1c8b5ecf513503ff6d3",
    "ebeb07be2556dbc27040f1b64159b15c35d9bed3",
    "d645695673349e3947e8e5ae42332d0ac3164cd7",
    "b4d7ce1d2ba739177ba1974e7de299edaaba0fca",
    "gl_generator/build.rs",
    "REPOSITORY_LICENSE_TEXT",
    "PINNED_SOURCE_PATHS_ABSENT",
    "Get-PinnedGitBlobSha1",
    "Clear-PinnedGitSourceStores"
)
foreach ($pin in $expectedPins) {
    if (-not $exporter.Contains($pin)) { throw "gl_generator source exporter is missing required immutable-source evidence: $pin" }
}
foreach ($path in @("LICENSE-APACHE", "LICENSE-MIT", "LICENSE.txt", "COPYING", "COPYRIGHT", "NOTICE", "UNLICENSE", "gl_generator/LICENSE", "gl_generator/NOTICE", "gl_generator/build.rs")) {
    if (-not $exporter.Contains('"' + $path + '"')) { throw "gl_generator source exporter does not probe expected path: $path" }
}
if (-not $exporter.Contains('SourcePath = [string]::Join(";", [string[]]$absencePaths)') -or
    -not $exporter.Contains('LicenseAbsenceStatus = "ALL_PROBED_PATHS_ABSENT"; CheckedPaths = [string]::Join(";", [string[]]$absencePaths)')) {
    throw "gl_generator source exporter must record the exact probed absence-path set."
}
if (-not $exporter.Contains('Licensed under the Apache License, Version 2\.0') -or
    -not $exporter.Contains('^\s*Apache License\s+Version 2\.0')) {
    throw "gl_generator source evidence must validate both the library header and pinned repository LICENSE."
}

if (-not $exporter.Contains('$pathMetadataStatus = if ($null -eq $pathProperty) { "NOT_RECORDED" }') -or
    -not $exporter.Contains('VcsPathMetadataStatus -notin @("EMPTY", "NOT_RECORDED")') -or
    -not $exporter.Contains('UpstreamPackagePath = $expectedPackagePath')) {
    throw "gl_generator source exporter must preserve optional Cargo VCS path metadata and independently pin the workspace package path."
}
if (-not $exporter.Contains('(?m)^\s*"gl_generator"\s*,?\s*') -or
    -not $exporter.Contains('(?is)^\s*Apache License\s+Version 2\.0')) {
    throw "gl_generator source exporter workspace and Apache LICENSE regexes must retain escaped whitespace expressions."
}

Write-Host "[PASS] gl_generator manifest fixture enforces exact package/version/license/repository identity."
Write-Host "[PASS] Negative fixtures reject altered version, SPDX expression, repository and build-script declaration."
if (-not $exporter.Contains('"gl_generator-0.14.0/vcs-provenance"') -or
    -not $exporter.Contains('"cargo-vcs-info.json"') -or
    $exporter.Contains('".cargo_vcs_info.json"')) {
    throw "gl_generator source exporter must copy Cargo VCS provenance to a visible, artifact-safe filename."
}
    throw "gl_generator source exporter must read the visible, artifact-safe Cargo VCS provenance copy."
}
Write-Host "[PASS] Exporter pins immutable manifest, workspace, README, lib.rs and Apache LICENSE Git blobs."
Write-Host "[PASS] Optional Cargo VCS path metadata is distinguished from the upstream workspace package path."
Write-Host "[PASS] License/notice and gl_generator/build.rs absence probes are explicit and fail closed."

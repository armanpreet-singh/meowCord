[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-TomlSection {
    param([string]$Text, [string]$Section)
    $escaped = [regex]::Escape($Section)
    $match = [regex]::Match($Text, "(?ms)^\[$escaped\]\s*(?<body>.*?)(?=^\[|\z)")
    if ($match.Success) { return [string]$match.Groups["body"].Value }
    return ""
}
function Get-TomlString {
    param([string]$Text, [string]$Section, [string]$Key)
    $body = Get-TomlSection -Text $Text -Section $Section
    $escapedKey = [regex]::Escape($Key)
    $match = [regex]::Match($body, "(?m)^\s*$escapedKey\s*=\s*""(?<value>[^""]*)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}
function Assert-DrmFourccManifest {
    param([string]$Text)
    $readme = Get-TomlString -Text $Text -Section "package" -Key "readme"
    $resolvedReadme = if ([string]::IsNullOrWhiteSpace($readme)) { "README.md" } else { $readme }
    if ((Get-TomlString -Text $Text -Section "package" -Key "name") -cne "drm-fourcc" -or
        (Get-TomlString -Text $Text -Section "package" -Key "version") -cne "2.2.0" -or
        (Get-TomlString -Text $Text -Section "package" -Key "license") -cne "MIT" -or
        (Get-TomlString -Text $Text -Section "package" -Key "repository") -cne "https://github.com/danielzfranklin/drm-fourcc-rs" -or
        $resolvedReadme -cne "README.md" -or
        -not [string]::IsNullOrEmpty((Get-TomlString -Text $Text -Section "package" -Key "license-file"))) {
        throw "drm-fourcc package identity, 2.2.0 version, direct MIT metadata, repository URL, resolved README or license-file boundary mismatch."
    }
}
function Assert-SafeRelativePath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or $normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe source path '$Path'."
    }
    return $normalized
}

$manifest = @'
[package]
name = "drm-fourcc"
version = "2.2.0"
license = "MIT"
repository = "https://github.com/danielzfranklin/drm-fourcc-rs"
readme = "README.md"
'@
Assert-DrmFourccManifest -Text $manifest
$implicitReadmeManifest = $manifest -replace '(?m)^readme = "README\.md"\r?\n', ''
Assert-DrmFourccManifest -Text $implicitReadmeManifest

$mutated = $manifest.Replace('version = "2.2.0"', 'version = "0.2.1"')
$rejected = $false
try { Assert-DrmFourccManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed package version." }

$mutated = $manifest.Replace('license = "MIT"', 'license = "Apache-2.0"')
$rejected = $false
try { Assert-DrmFourccManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed SPDX declaration." }

$mutated = $manifest.Replace('repository = "https://github.com/danielzfranklin/drm-fourcc-rs"', 'repository = "https://example.invalid/other"')
$rejected = $false
try { Assert-DrmFourccManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed repository identity." }

$mutated = $manifest.Replace('readme = "README.md"', 'readme = "CHANGELOG.md"')
$rejected = $false
try { Assert-DrmFourccManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a non-default README path." }

$mutated = $manifest + [Environment]::NewLine + 'license-file = "LICENSE"'
$rejected = $false
try { Assert-DrmFourccManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject an unexpected license-file declaration." }

$rejected = $false
try { Assert-SafeRelativePath -Path "../LICENSE" } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a parent-directory source path." }

$sourceExporterPath = Join-Path $PSScriptRoot "Export-DrmFourcc220UpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $sourceExporterPath -PathType Leaf)) { throw "drm-fourcc source exporter is missing." }
$sourceExporter = Get-Content -LiteralPath $sourceExporterPath -Raw
$expectedPins = @(
    "7b9f80060ffd4b35cd236437e65a17fb517d163c",
    "19673bcf72542828104d46d585929ae428798768",
    "d679abcc4dd7d6cc62f13bc9f0335afec78a1aa8",
    "0aafbcdb8afc29c1a7ee5fbe53b5d62f4565b35a042a662ca9fecd0b54dae6f4",
    "dzfranklin/drm-fourcc-rs",
    "REPOSITORY_LICENSE_TEXT_ABSENT",
    "61fce854f2fa5c7fef85c4fbf7dcf14f16e8362b",
    "build.rs",
    "build_bindings",
    'Command::new\("clang"\)',
    "bindgen::builder()",
    "YES_P0_17_SIGNAL_RECORDED",
    "Get-PinnedGitBlobSha1"
)
foreach ($pin in $expectedPins) {
    if (-not $sourceExporter.Contains($pin)) { throw "DrmFourcc source exporter is missing immutable source/absence evidence: $pin" }
}
if (-not $sourceExporter.Contains('$resolvedReadme = if ([string]::IsNullOrWhiteSpace($readme)) { "README.md" } else { $readme }') -or
    -not $sourceExporter.Contains('ReadmeFieldExplicit = [string]$readmeFieldExplicit')) {
    throw "DrmFourcc source exporter must resolve and record Cargo's implicit README.md default when readme is omitted."
}
foreach ($probe in @("LICENSE", "LICENSE-MIT", "LICENSE.txt", "COPYING", "COPYRIGHT", "NOTICE", "UNLICENSE")) {
    if (-not $sourceExporter.Contains('"' + $probe + '"')) { throw "DrmFourcc source exporter does not probe expected license-text path: $probe" }
}
if (-not $sourceExporter.Contains('$missingLicensePaths = New-Object System.Collections.Generic.List[string]') -or
    -not $sourceExporter.Contains('$missingLicensePaths.Add($candidatePath)') -or
    -not $sourceExporter.Contains('$missingLicensePaths.ToArray()') -or
    -not $sourceExporter.Contains('throw "Unable to verify pinned upstream license path')) {
    throw "DrmFourcc source exporter must preserve missing-path state and fail closed on non-absence Git lookup errors."
}
$schemaRecords = @(
    @{ Marker = 'EvidenceType = "PACKAGE_MANIFEST"'; NextMarker = 'EvidenceType = "BUILD_SCRIPT"' },
    @{ Marker = 'EvidenceType = "BUILD_SCRIPT"'; NextMarker = 'EvidenceType = "README_CONTEXT"' },
    @{ Marker = 'EvidenceType = "README_CONTEXT"'; NextMarker = 'EvidenceType = "REPOSITORY_LICENSE_TEXT_ABSENT"' }
)
foreach ($record in $schemaRecords) {
    $start = $sourceExporter.IndexOf($record.Marker)
    $end = $sourceExporter.IndexOf($record.NextMarker, $start)
    if ($start -lt 0 -or $end -le $start) { throw "DrmFourcc source evidence record boundaries are missing." }
    $recordText = $sourceExporter.Substring($start, $end - $start)
    if (-not $recordText.Contains('LicenseAbsenceStatus = ""; CheckedPaths = ""')) {
        throw "Every preceding drm-fourcc source evidence record must declare the license-absence CSV fields so Export-Csv retains the schema."
    }
}

$blankNativeSchema = 'BuildScriptPresent = ""; NativeFeature = ""; DefaultFeatures = ""; NativeToolchain = ""'
$nativeBlankRecords = @(
    @{ Marker = 'EvidenceType = "PACKAGE_MANIFEST"'; NextMarker = 'EvidenceType = "BUILD_SCRIPT"' },
    @{ Marker = 'EvidenceType = "README_CONTEXT"'; NextMarker = 'EvidenceType = "REPOSITORY_LICENSE_TEXT_ABSENT"' },
    @{ Marker = 'EvidenceType = "REPOSITORY_LICENSE_TEXT_ABSENT"'; NextMarker = $null }
)
foreach ($record in $nativeBlankRecords) {
    $start = $sourceExporter.IndexOf($record.Marker)
    if ($start -lt 0) { throw "DrmFourcc native CSV schema record is missing." }
    if ($null -eq $record.NextMarker) {
        $recordText = $sourceExporter.Substring($start)
    } else {
        $end = $sourceExporter.IndexOf($record.NextMarker, $start)
        if ($end -le $start) { throw "DrmFourcc native CSV schema record boundaries are invalid." }
        $recordText = $sourceExporter.Substring($start, $end - $start)
    }
    if (-not $recordText.Contains($blankNativeSchema)) {
        throw "Package-manifest, README and license-absence rows must declare blank native-build columns so Export-Csv retains the BUILD_SCRIPT schema."
    }
}
$buildStart = $sourceExporter.IndexOf('EvidenceType = "BUILD_SCRIPT"')
$readmeStart = $sourceExporter.IndexOf('EvidenceType = "README_CONTEXT"', $buildStart)
if ($buildStart -lt 0 -or $readmeStart -le $buildStart) {
    throw "DrmFourcc BUILD_SCRIPT evidence record boundaries are missing."
}
$buildRecordText = $sourceExporter.Substring($buildStart, $readmeStart - $buildStart)
if (-not $buildRecordText.Contains('BuildScriptPresent = "True"; NativeFeature = "build_bindings"; DefaultFeatures = "std"') -or
    -not $buildRecordText.Contains('NativeToolchain = "clang and bindgen (optional feature)"')) {
    throw "The BUILD_SCRIPT evidence record must retain the optional native feature, default feature and toolchain values."
}

Write-Host "[PASS] drm-fourcc 2.2.0 source manifest pins package name, version, MIT, repository and README metadata."
Write-Host "[PASS] Negative fixtures reject altered version, SPDX, repository, license-file and unsafe source path."
Write-Host "[PASS] Pinned source exporter records exact Cargo/README/build.rs Git blobs and probes upstream license-text absence."
Write-Host "[PASS] build.rs native generation is present but gated behind optional build_bindings; default feature remains std."

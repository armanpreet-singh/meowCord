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
function Assert-DispatchManifest {
    param([string]$Text)
    if ((Get-TomlString -Text $Text -Section "package" -Key "name") -cne "dispatch" -or
        (Get-TomlString -Text $Text -Section "package" -Key "version") -cne "0.2.0" -or
        (Get-TomlString -Text $Text -Section "package" -Key "license") -cne "MIT" -or
        (Get-TomlString -Text $Text -Section "package" -Key "repository") -cne "http://github.com/SSheldon/rust-dispatch" -or
        (Get-TomlString -Text $Text -Section "package" -Key "readme") -cne "README.md" -or
        -not [string]::IsNullOrEmpty((Get-TomlString -Text $Text -Section "package" -Key "license-file"))) {
        throw "dispatch package identity, 0.2.0 version, direct MIT metadata, repository URL or license-file boundary mismatch."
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
name = "dispatch"
version = "0.2.0"
license = "MIT"
repository = "http://github.com/SSheldon/rust-dispatch"
readme = "README.md"
'@
Assert-DispatchManifest -Text $manifest

$mutated = $manifest.Replace('version = "0.2.0"', 'version = "0.2.1"')
$rejected = $false
try { Assert-DispatchManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed package version." }

$mutated = $manifest.Replace('license = "MIT"', 'license = "Apache-2.0"')
$rejected = $false
try { Assert-DispatchManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed SPDX declaration." }

$mutated = $manifest.Replace('repository = "http://github.com/SSheldon/rust-dispatch"', 'repository = "https://example.invalid/other"')
$rejected = $false
try { Assert-DispatchManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed repository identity." }

$mutated = $manifest + [Environment]::NewLine + 'license-file = "LICENSE"'
$rejected = $false
try { Assert-DispatchManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject an unexpected license-file declaration." }

$rejected = $false
try { Assert-SafeRelativePath -Path "../LICENSE" } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a parent-directory source path." }

$sourceExporterPath = Join-Path $PSScriptRoot "Export-Dispatch020UpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $sourceExporterPath -PathType Leaf)) { throw "dispatch source exporter is missing." }
$sourceExporter = Get-Content -LiteralPath $sourceExporterPath -Raw
$expectedPins = @(
    "82d6c7a5b75dc0c71c3f46f87bb6c16a476f7748",
    "8cc82a81526484217820b15c59af4bae8fb924fd",
    "2a6d1a4bb64a4014061265b2337f164bbe7799a0",
    "bd0c93bb4b0c6d9b77f4435b0ae98c24d17f1c45b2ff844c6151a07256ca923b",
    "SSheldon/rust-dispatch",
    "REPOSITORY_LICENSE_TEXT_ABSENT",
    "Get-PinnedGitBlobSha1"
)
foreach ($pin in $expectedPins) {
    if (-not $sourceExporter.Contains($pin)) { throw "Dispatch source exporter is missing immutable source/absence evidence: $pin" }
}
foreach ($probe in @("LICENSE", "LICENSE-MIT", "LICENSE.txt", "COPYING", "COPYRIGHT", "NOTICE", "UNLICENSE")) {
    if (-not $sourceExporter.Contains('"' + $probe + '"')) { throw "Dispatch source exporter does not probe expected license-text path: $probe" }
}
if (-not $sourceExporter.Contains("Pinned upstream Git tree has no regular blob for") -or
    -not $sourceExporter.Contains('throw "Unable to verify pinned upstream license path') -or
    -not $sourceExporter.Contains('$missingLicensePaths = New-Object System.Collections.Generic.List[string]') -or
    -not $sourceExporter.Contains('$missingLicensePaths.Add($candidatePath)') -or
    -not $sourceExporter.Contains('[string]::Join(";", [string[]]$missingLicensePaths.ToArray())')) {
    throw "Dispatch source exporter must fail closed on lookup errors and preserve missing-path collection across catch scope."
}

$schemaRecords = @(
    @{ Marker = 'EvidenceType = "PACKAGE_MANIFEST"'; NextMarker = 'EvidenceType = "README_CONTEXT"' },
    @{ Marker = 'EvidenceType = "README_CONTEXT"'; NextMarker = 'EvidenceType = "REPOSITORY_LICENSE_TEXT_ABSENT"' }
)
foreach ($record in $schemaRecords) {
    $start = $sourceExporter.IndexOf($record.Marker)
    $end = $sourceExporter.IndexOf($record.NextMarker, $start)
    if ($start -lt 0 -or $end -le $start) { throw "Dispatch source evidence record boundaries are missing." }
    $recordText = $sourceExporter.Substring($start, $end - $start)
    if (-not $recordText.Contains('LicenseAbsenceStatus = ""; CheckedPaths = ""')) {
        throw "Every earlier dispatch source record must declare the license-absence CSV columns so Export-Csv retains the schema."
    }
}

Write-Host "[PASS] dispatch 0.2.0 source manifest pins package name, version, MIT, repository and README metadata."
Write-Host "[PASS] Negative fixtures reject altered version, SPDX, repository, license-file and unsafe source path."
Write-Host "[PASS] Pinned source exporter records exact Cargo/README Git blobs and probes upstream license-text absence."

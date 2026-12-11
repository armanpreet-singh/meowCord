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
function Get-Include {
    param([string]$Text)
    $match = [regex]::Match((Get-TomlSection -Text $Text -Section "package"), '(?ms)^\s*include\s*=\s*\[(?<body>.*?)\]')
    if (-not $match.Success) { return @() }
    return @([regex]::Matches($match.Groups["body"].Value, '(?m)^\s*"(?<value>[^"]+)"\s*,?\s*$') | ForEach-Object { $_.Groups["value"].Value })
}
function Assert-ClipboardManifest {
    param([string]$Text)
    $include = @(Get-Include -Text $Text)
    $expected = @("**/*.rs", "Cargo.toml", "README.md")
    if ((Get-TomlString -Text $Text -Section "package" -Key "name") -cne "clipboard-win" -or
        (Get-TomlString -Text $Text -Section "package" -Key "version") -cne "5.5.0" -or
        (Get-TomlString -Text $Text -Section "package" -Key "license") -cne "BSL-1.0" -or
        (Get-TomlString -Text $Text -Section "package" -Key "repository") -cne "https://github.com/DoumanAsh/clipboard-win" -or
        ($include -join ";") -cne ($expected -join ";") -or $include -contains "LICENSE" -or $include -contains "LICENSE*") {
        throw "Clipboard-win package manifest, BSL-1.0 declaration or package include allowlist is not exact."
    }
}
function Assert-BslLicense {
    param([string]$Text)
    if ($Text -notmatch '(?is)^Boost Software License\s*-\s*Version 1\.0' -or
        $Text -notmatch '(?is)Permission is hereby granted') {
        throw "Repository LICENSE text is not the pinned Boost Software License 1.0 text."
    }
}
$manifest = @'
[package]
name = "clipboard-win"
version = "5.5.0"
license = "BSL-1.0"
repository = "https://github.com/DoumanAsh/clipboard-win"
include = [
    "**/*.rs",
    "Cargo.toml",
    "README.md",
]
'@
$license = @'
Boost Software License - Version 1.0 - August 17th, 2003

Permission is hereby granted, free of charge, to any person or organization
obtaining a copy of the software and accompanying documentation covered by
this license (the "Software") to use, reproduce, display, distribute,
execute, and transmit the Software, and to prepare derivative works of the
Software, and to permit third-parties to whom the Software is furnished to
do so, all subject to the following:

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND.
'@
Assert-ClipboardManifest -Text $manifest
Assert-BslLicense -Text $license

$mutated = $manifest.Replace('version = "5.5.0"', 'version = "5.4.1"')
$rejected = $false
try { Assert-ClipboardManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed package version." }

$mutated = $manifest.Replace('license = "BSL-1.0"', 'license = "MIT"')
$rejected = $false
try { Assert-ClipboardManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed SPDX declaration." }

$mutated = $manifest.Replace('    "README.md",', '    "README.md",' + [Environment]::NewLine + '    "LICENSE",')
$rejected = $false
try { Assert-ClipboardManifest -Text $mutated } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject packaging LICENSE contrary to the pinned include allowlist." }

$rejected = $false
try { Assert-BslLicense -Text $license.Replace("Boost Software License", "Apache License") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a non-BSL repository LICENSE text." }

$archiveExporter = Get-Content -LiteralPath (Join-Path $PSScriptRoot "Export-ClipboardWin550CrateArchiveEvidence.ps1") -Raw
# The archive exporter resolves the checksum dynamically from Cargo.lock, so the literal digest belongs in the fixture and workflow artifact assertions, not in this exporter source.
foreach ($pin in @('Name="clipboard-win"', 'Version="5.5.0"', 'Projects=@("slint-tokio")', '$expectedLicense = "BSL-1.0"', 'Get-LockfilePackages')) {
    if (-not $archiveExporter.Contains($pin)) { throw "Clipboard-win archive exporter is missing expected package/project/license handling: $pin" }
}
$sourceExporter = Get-Content -LiteralPath (Join-Path $PSScriptRoot "Export-ClipboardWin550WorkspaceSourceEvidence.ps1") -Raw
foreach ($pin in @("a71229f8eab05000491982a0e6b4b3e66b3e0c6c", "1838018b0357334a15971f3754f7209bc4beab23", "36b7cd93cdfbac762f5be4c6ce276df2ea6305c2", "5d455b43274b7acaeb825ce599a75deb10c320cb")) {
    if (-not $sourceExporter.Contains($pin)) { throw "Clipboard-win source exporter is missing immutable Git pin: $pin" }
}
Write-Host "[PASS] Clipboard-win 5.5.0 source manifest declares BSL-1.0 and excludes LICENSE from crate inclusion."
Write-Host "[PASS] Repository LICENSE text is independently checked as Boost Software License 1.0."
Write-Host "[PASS] Negative fixtures reject changed version, SPDX expression, include allowlist and license text."

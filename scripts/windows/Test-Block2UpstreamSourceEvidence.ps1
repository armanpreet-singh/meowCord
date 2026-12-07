[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-GitBlobSha1FromBytes {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $Bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $Bytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($Bytes, 0, $payload, $prefix.Length, $Bytes.Length)
    $sha = [System.Security.Cryptography.SHA1]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-", "").ToLowerInvariant()
    }
    finally {
        $sha.Dispose()
    }
}

function Get-TomlSection {
    param([string]$Text, [string]$Section)
    $escaped = [regex]::Escape($Section)
    $match = [regex]::Match($Text, "(?ms)^\[$escaped\]\s*(?<body>.*?)(?=^\[|\z)")
    if ($match.Success) {
        return [string]$match.Groups["body"].Value
    }
    return ""
}

function Get-TomlString {
    param([string]$Text, [string]$Section, [string]$Key)
    $body = Get-TomlSection -Text $Text -Section $Section
    $escapedKey = [regex]::Escape($Key)
    $match = [regex]::Match($body, "(?m)^\s*$escapedKey\s*=\s*""(?<value>[^""]+)""\s*(?:#.*)?$")
    if ($match.Success) {
        return [string]$match.Groups["value"].Value
    }
    return ""
}

function Assert-Block2LicenseEvidence {
    param([string]$Text, [string]$Version)
    if ($Version -eq "0.5.1") {
        if ($Text -notmatch '(?i)MIT License') {
            throw "Pinned block2 0.5.1 LICENSE.txt does not contain the MIT license text."
        }
        return "PACKAGE_MIT_LICENSE_TEXT"
    }
    if ($Version -eq "0.6.2") {
        if ($Text -notmatch '(?is)crates.{0,180}block2.{0,180}MIT license') {
            throw "Pinned objc2 LICENSE.md does not explicitly identify block2 as MIT-licensed."
        }
        if ($Text -notmatch '(?i)Apple SDKs' -or $Text -notmatch '(?i)Xcode license') {
            throw "Pinned objc2 LICENSE.md is missing the Apple SDK-derived licensing caveat."
        }
        return "BLOCK2_MIT_APPLE_SDK_SCOPE"
    }
    throw "Unsupported block2 license evidence version: '$Version'."
}
function Assert-SafeVcsPath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") {
        return ""
    }
    if ($normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":")) {
        throw "Unsafe VCS source path: '$Path'."
    }
    return $normalized.Trim("/")
}

# Git blob identity must be stable for exact bytes and change when the source changes.
$packageManifest = @(
    "[package]",
    'name = "block2"',
    'version = "0.6.2"',
    'license = "MIT"',
    'repository = "https://github.com/madsmtm/objc2"'
) -join [Environment]::NewLine
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($packageManifest + [Environment]::NewLine)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) {
    throw "Positive Git blob identity fixture failed."
}
$changedBytes = [System.Text.Encoding]::UTF8.GetBytes($packageManifest + "# modified" + [Environment]::NewLine)
if ((Get-GitBlobSha1FromBytes -Bytes $changedBytes) -ceq $blobA) {
    throw "Negative source mutation did not change the Git blob identity."
}

# block2 0.6.2 uses repository.workspace = true. Its source root provides the repository URL.
$inheritedPackageManifest = @(
    "[package]",
    'name = "block2"',
    'version = "0.6.2"',
    'repository.workspace = true',
    'license = "MIT"'
) -join [Environment]::NewLine
$workspaceManifest = @(
    "[workspace.package]",
    'repository = "https://github.com/madsmtm/objc2"',
    'license = "Zlib OR Apache-2.0 OR MIT"'
) -join [Environment]::NewLine
$repositoryInherited = [regex]::IsMatch($inheritedPackageManifest, '(?m)^\s*repository\.workspace\s*=\s*true\s*$')
$workspaceRepository = Get-TomlString -Text $workspaceManifest -Section "workspace.package" -Key "repository"
$packageLicense = Get-TomlString -Text $inheritedPackageManifest -Section "package" -Key "license"
if (-not $repositoryInherited -or
    $workspaceRepository -cne "https://github.com/madsmtm/objc2" -or
    $packageLicense -cne "MIT") {
    throw "Positive workspace-inherited repository fixture failed."
}

# block2 0.5.1 declares the same repository URL directly in its package manifest.
$explicitPackageManifest = @(
    "[package]",
    'name = "block2"',
    'version = "0.5.1"',
    'repository = "https://github.com/madsmtm/objc2"',
    'license = "MIT"'
) -join [Environment]::NewLine
$explicitRepository = Get-TomlString -Text $explicitPackageManifest -Section "package" -Key "repository"
$explicitInherited = [regex]::IsMatch($explicitPackageManifest, '(?m)^\s*repository\.workspace\s*=\s*true\s*$')
if ($explicitRepository -cne "https://github.com/madsmtm/objc2" -or $explicitInherited) {
    throw "Positive explicit package repository fixture failed."
}

# A package with neither form of repository declaration must be rejected.
$missingRepositoryPackage = @(
    "[package]",
    'name = "block2"',
    'version = "0.5.1"',
    'license = "MIT"'
) -join [Environment]::NewLine
$missingExplicitRepository = Get-TomlString -Text $missingRepositoryPackage -Section "package" -Key "repository"
$missingInheritedRepository = [regex]::IsMatch($missingRepositoryPackage, '(?m)^\s*repository\.workspace\s*=\s*true\s*$')
if (-not [string]::IsNullOrWhiteSpace($missingExplicitRepository) -or $missingInheritedRepository) {
    throw "Negative repository fixture did not reject a package with no repository declaration."
}

# License-scope text must identify block2 as MIT and retain the Apple SDK/Xcode caveat.
$licenseTxt05 = @(
    "MIT License",
    "",
    "Copyright (c) block2 0.5.1 fixture"
) -join [Environment]::NewLine
$kind05 = Assert-Block2LicenseEvidence -Text $licenseTxt05 -Version "0.5.1"
if ($kind05 -cne "PACKAGE_MIT_LICENSE_TEXT") {
    throw "block2 0.5.1 LICENSE.txt classification mismatch."
}

$licenseMd06 = @(
    "# License",
    "The licensing of these crates is a bit complicated:",
    "- The crates objc2, block2, objc2-foundation and objc2-encode are",
    "  currently licensed under the MIT license.",
    "- All other crates are trio-licensed under the Zlib, Apache-2.0 or MIT license, at your option.",
    "",
    "## Apple SDKs",
    "These crates are derived from Apple SDKs shipped with Xcode.",
    "From reading the Xcode license, it is unclear whether distributing derived works is allowed."
) -join [Environment]::NewLine
$kind06 = Assert-Block2LicenseEvidence -Text $licenseMd06 -Version "0.6.2"
if ($kind06 -cne "BLOCK2_MIT_APPLE_SDK_SCOPE") {
    throw "block2 0.6.2 LICENSE.md classification mismatch."
}
$licenseWithoutBlock2 = $licenseMd06.Replace("block2", "other-framework-crate")
$rejected = $false
try {
    [void](Assert-Block2LicenseEvidence -Text $licenseWithoutBlock2 -Version "0.6.2")
}
catch {
    $rejected = $true
}
if (-not $rejected) {
    throw "Negative 0.6.2 license fixture did not reject LICENSE.md without block2's MIT classification."
}
$licenseWithoutEula = $licenseMd06.Replace("Xcode license", "external terms")
$rejected = $false
try {
    [void](Assert-Block2LicenseEvidence -Text $licenseWithoutEula -Version "0.6.2")
}
catch {
    $rejected = $true
}
if (-not $rejected) {
    throw "Negative 0.6.2 license fixture did not require the Apple SDK/Xcode caveat."
}

# Cargo VCS paths may be the repository root or a nested path, but never traversal.
$path = Assert-SafeVcsPath -Path "."
if ($path -ne "") {
    throw "Repository-root Cargo VCS path should normalize to empty."
}
$path = Assert-SafeVcsPath -Path "crates/block2"
if ($path -cne "crates/block2") {
    throw "Valid repository-relative Cargo VCS path fixture failed."
}
$rejected = $false
try {
    [void](Assert-SafeVcsPath -Path "../outside")
}
catch {
    $rejected = $true
}
if (-not $rejected) {
    throw "Negative VCS path fixture did not reject path traversal."
}

Write-Host "[PASS] Git blob SHA-1 is stable for identical bytes and changes after source mutation."
Write-Host "[PASS] block2 0.6.2 workspace-inherited repository metadata resolves correctly."
Write-Host "[PASS] block2 0.5.1 explicit package repository metadata is accepted."
Write-Host "[PASS] Packages without either repository declaration are rejected."
Write-Host "[PASS] block2 0.5.1 LICENSE.txt contains the MIT license text."
Write-Host "[PASS] block2 0.6.2 LICENSE.md explicitly maps block2 to MIT."
Write-Host "[PASS] Apple SDK and Xcode licensing caveat remains visible in source evidence."
Write-Host "[PASS] Repository-root and nested Cargo VCS paths are normalized safely."
Write-Host "[PASS] Path traversal is rejected."

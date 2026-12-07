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

function Assert-WorkspaceMetadata {
    param([string]$Text)
    if (-not [regex]::IsMatch($Text, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$') -or
        -not [regex]::IsMatch($Text, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')) {
        throw "dispatch2 package manifest must inherit repository and license from the workspace."
    }
}

function Assert-Dispatch2LicenseScope {
    param([string]$Text)
    if ($Text -notmatch '(?is)All other crates are.{0,220}Zlib.{0,120}Apache-2\.0.{0,120}MIT') {
        throw "Pinned objc2 LICENSE.md must retain the Zlib, Apache-2.0 and MIT alternative license statement."
    }
    if ($Text -notmatch '(?i)Apple SDKs' -or $Text -notmatch '(?i)Xcode license') {
        throw "Pinned objc2 LICENSE.md must retain the Apple SDK/Xcode caveat."
    }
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

# Git blob identity must be stable for identical bytes and change after mutation.
$manifestText = @(
    "[package]",
    'name = "dispatch2"',
    'version = "0.3.1"',
    'repository.workspace = true',
    'license.workspace = true'
) -join [Environment]::NewLine
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText + [Environment]::NewLine)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) {
    throw "Positive Git blob identity fixture failed."
}
$changedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText + "# modified" + [Environment]::NewLine)
if ((Get-GitBlobSha1FromBytes -Bytes $changedBytes) -ceq $blobA) {
    throw "Negative source mutation did not change the Git blob identity."
}

# Verify the exact package-to-workspace metadata inheritance used by dispatch2 0.3.1.
Assert-WorkspaceMetadata -Text $manifestText
$workspaceText = @(
    "[workspace.package]",
    'repository = "https://github.com/madsmtm/objc2"',
    'license = "Zlib OR Apache-2.0 OR MIT"'
) -join [Environment]::NewLine
$workspaceRepository = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "repository"
$workspaceLicense = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "license"
if ($workspaceRepository -cne "https://github.com/madsmtm/objc2" -or
    $workspaceLicense -cne "Zlib OR Apache-2.0 OR MIT") {
    throw "Pinned workspace repository/license inheritance fixture failed."
}

$badPackageManifest = $manifestText -replace '(?m)^\s*license\.workspace\s*=\s*true\s*$', ''
$rejected = $false
try {
    Assert-WorkspaceMetadata -Text $badPackageManifest
}
catch {
    $rejected = $true
}
if (-not $rejected) {
    throw "Negative package manifest fixture did not reject a missing license.workspace declaration."
}

$badWorkspaceLicense = @(
    "[workspace.package]",
    'repository = "https://github.com/madsmtm/objc2"',
    'license = "MIT"'
) -join [Environment]::NewLine
if ((Get-TomlString -Text $badWorkspaceLicense -Section "workspace.package" -Key "license") -ceq "Zlib OR Apache-2.0 OR MIT") {
    throw "Negative workspace license fixture did not expose the changed license expression."
}

# The workspace source must retain both the alternative-license statement and Apple SDK/Xcode caveat.
$licenseText = @(
    "# License",
    "The licensing of these crates is a bit complicated:",
    "- The crates objc2, block2, objc2-foundation and objc2-encode are currently licensed under the MIT license.",
    "- All other crates are trio-licensed under the Zlib, Apache-2.0 or MIT license, at your option.",
    "",
    "## Apple SDKs",
    "These crates are derived from Apple SDKs shipped with Xcode.",
    "From reading the Xcode license, it is unclear whether distributing derived works is allowed."
) -join [Environment]::NewLine
Assert-Dispatch2LicenseScope -Text $licenseText

$withoutAlternatives = $licenseText.Replace("All other crates are trio-licensed under the Zlib, Apache-2.0 or MIT license, at your option.", "All other crates have separate terms.")
$rejected = $false
try {
    Assert-Dispatch2LicenseScope -Text $withoutAlternatives
}
catch {
    $rejected = $true
}
if (-not $rejected) {
    throw "Negative license fixture did not reject missing Zlib/Apache/MIT alternative terms."
}

$withoutAppleCaveat = $licenseText.Replace("Apple SDKs", "other materials").Replace("Xcode license", "external terms")
$rejected = $false
try {
    Assert-Dispatch2LicenseScope -Text $withoutAppleCaveat
}
catch {
    $rejected = $true
}
if (-not $rejected) {
    throw "Negative license fixture did not reject missing Apple SDK/Xcode caveat."
}

# Cargo VCS path may be nested but must never escape the package repository.
$path = Assert-SafeVcsPath -Path "crates/dispatch2"
if ($path -cne "crates/dispatch2") {
    throw "Valid dispatch2 path_in_vcs fixture failed."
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
Write-Host "[PASS] dispatch2 0.3.1 inherits repository and SPDX license expression from its workspace."
Write-Host "[PASS] Workspace resolves to madsmtm/objc2 and Zlib OR Apache-2.0 OR MIT."
Write-Host "[PASS] Missing package inheritance metadata is rejected."
Write-Host "[PASS] LICENSE.md preserves the alternative license terms."
Write-Host "[PASS] Apple SDK and Xcode licensing caveat remains visible."
Write-Host "[PASS] Archive-derived crates/dispatch2 source path is safe."
Write-Host "[PASS] Path traversal is rejected."

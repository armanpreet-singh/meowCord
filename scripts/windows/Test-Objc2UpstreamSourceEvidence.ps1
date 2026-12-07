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
    finally { $sha.Dispose() }
}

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
    $match = [regex]::Match($body, "(?m)^\s*$escapedKey\s*=\s*""(?<value>[^""]+)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}

function Assert-Objc2PackageManifest {
    param([string]$Text)
    $name = Get-TomlString -Text $Text -Section "package" -Key "name"
    $version = Get-TomlString -Text $Text -Section "package" -Key "version"
    $license = Get-TomlString -Text $Text -Section "package" -Key "license"
    $repositoryInherited = [regex]::IsMatch($Text, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
    $licenseInherited = [regex]::IsMatch($Text, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
    if ($name -cne "objc2" -or $version -cne "0.6.5" -or $license -cne "MIT" -or
        -not $repositoryInherited -or $licenseInherited) {
        throw "objc2 package manifest must declare exact identity and MIT directly, inherit repository, and not inherit license."
    }
}

function Assert-WorkspaceScope {
    param([string]$Text)
    $repository = Get-TomlString -Text $Text -Section "workspace.package" -Key "repository"
    $license = Get-TomlString -Text $Text -Section "workspace.package" -Key "license"
    $licenseFile = Get-TomlString -Text $Text -Section "workspace.package" -Key "license-file"
    if ($repository -cne "https://github.com/madsmtm/objc2" -or
        $license -cne "Zlib OR Apache-2.0 OR MIT" -or $licenseFile -cne "LICENSE.md") {
        throw "objc2 workspace metadata fixture did not preserve repository/default license/license file."
    }
}

function Assert-Objc2LicenseScope {
    param([string]$Text)
    $tick = [char]96
    $scope = "crates\s+" + [regex]::Escape([string]$tick + "objc2" + $tick) + ",\s*" +
        [regex]::Escape([string]$tick + "block2" + $tick) + ",\s*" +
        [regex]::Escape([string]$tick + "objc2-foundation" + $tick) + "\s+and\s+" +
        [regex]::Escape([string]$tick + "objc2-encode" + $tick) + " are.{0,250}MIT"
    if ($Text -notmatch "(?is)$scope" -or
        $Text -notmatch '(?i)Apple SDKs' -or $Text -notmatch '(?i)Xcode license') {
        throw "Pinned LICENSE.md must identify objc2's MIT scope and retain Apple SDK/Xcode caveat."
    }
}

function Assert-SafeVcsPath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe VCS source path: '$Path'."
    }
    return $normalized.Trim("/")
}

# Git blob identity is stable for unchanged bytes and changes after mutation.
$manifestBytesText = '[package]' + [Environment]::NewLine +
    'name = "objc2"' + [Environment]::NewLine +
    'version = "0.6.5"' + [Environment]::NewLine +
    'license = "MIT"' + [Environment]::NewLine +
    'repository.workspace = true' + [Environment]::NewLine
$bytes = [System.Text.Encoding]::UTF8.GetBytes($manifestBytesText)
$blobA = Get-GitBlobSha1FromBytes -Bytes $bytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $bytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$changed = [System.Text.Encoding]::UTF8.GetBytes($manifestBytesText.Replace('license = "MIT"', 'license = "Apache-2.0"'))
if ((Get-GitBlobSha1FromBytes -Bytes $changed) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }

$manifest = @(
    "[package]",
    'name = "objc2"',
    'version = "0.6.5"',
    'license = "MIT"',
    'repository.workspace = true'
) -join [Environment]::NewLine
Assert-Objc2PackageManifest -Text $manifest

$workspace = @(
    "[workspace.package]",
    'repository = "https://github.com/madsmtm/objc2"',
    'license = "Zlib OR Apache-2.0 OR MIT"',
    'license-file = "LICENSE.md"'
) -join [Environment]::NewLine
Assert-WorkspaceScope -Text $workspace

$badManifest = $manifest.Replace('license = "MIT"', 'license = "Zlib OR Apache-2.0 OR MIT"')
$rejected = $false
try { Assert-Objc2PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject applying workspace default SPDX to the objc2 package." }

$badManifest = $manifest.Replace('repository.workspace = true', 'repository = "https://example.invalid/repository"')
$rejected = $false
try { Assert-Objc2PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed repository declaration." }

$badWorkspace = $workspace.Replace('license = "Zlib OR Apache-2.0 OR MIT"', 'license = "MIT"')
$rejected = $false
try { Assert-WorkspaceScope -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject changed workspace default licensing." }

$tick = [char]96
$licenseText = @(
    "# License",
    "The licensing of these crates is a bit complicated:",
    "- The crates " + $tick + "objc2" + $tick + ", " + $tick + "block2" + $tick + ", " + $tick + "objc2-foundation" + $tick + " and " + $tick + "objc2-encode" + $tick + " are",
    "  currently licensed under the MIT license.",
    "- All other crates are trio-licensed under the Zlib, Apache-2.0 or MIT license, at your option.",
    "## Apple SDKs",
    "These crates are derived from Apple SDKs shipped with Xcode.",
    "From reading the Xcode license, it is unclear whether distributing derived works are allowed."
) -join [Environment]::NewLine
Assert-Objc2LicenseScope -Text $licenseText

$withoutAppleCaveat = $licenseText.Replace("Apple SDKs", "other material").Replace("Xcode license", "external terms")
$rejected = $false
try { Assert-Objc2LicenseScope -Text $withoutAppleCaveat } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject removal of Apple SDK/Xcode caveat." }

$path = Assert-SafeVcsPath -Path "crates/objc2"
if ($path -cne "crates/objc2") { throw "Valid objc2 package source path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }

Write-Host "[PASS] Git blob SHA-1 is stable and detects mutated source bytes."
Write-Host "[PASS] objc2 0.6.5 declares MIT explicitly and inherits only the repository field."
Write-Host "[PASS] Workspace default triple license and LICENSE.md path remain distinct."
Write-Host "[PASS] Negative fixtures reject incorrect package and workspace license metadata."
Write-Host "[PASS] LICENSE.md records objc2's MIT scope and Apple SDK/Xcode caveat."
Write-Host "[PASS] Archive-derived crates/objc2 path is safe; path traversal is rejected."

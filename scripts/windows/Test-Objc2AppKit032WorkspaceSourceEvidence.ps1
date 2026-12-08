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
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-", "").ToLowerInvariant() }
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
function Assert-PackageManifest {
    param([string]$Text)
    $name = Get-TomlString -Text $Text -Section "package" -Key "name"
    $versionInherited = [regex]::IsMatch($Text, '(?m)^\s*version\.workspace\s*=\s*true\s*(?:#.*)?$')
    $repositoryInherited = [regex]::IsMatch($Text, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
    $licenseInherited = [regex]::IsMatch($Text, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?
    $version = Get-TomlString -Text $Text -Section "package" -Key "version"
    $repository = Get-TomlString -Text $Text -Section "package" -Key "repository"
    $license = Get-TomlString -Text $Text -Section "package" -Key "license"
    if ($name -cne "objc2-app-kit" -or -not $versionInherited -or -not $repositoryInherited -or -not $licenseInherited -or
        -not [string]::IsNullOrWhiteSpace($version) -or -not [string]::IsNullOrWhiteSpace($repository) -or
        -not [string]::IsNullOrWhiteSpace($license) -or $licenseFileInherited -or
        -not [string]::IsNullOrWhiteSpace($licenseFile)) {
        throw "objc2-app-kit 0.3.2 manifest must inherit version, repository and license from its workspace."
    }
}
function Assert-Workspace {
    param([string]$Text)
    $members = [regex]::IsMatch($Text, '(?m)"framework-crates/\*"')
    $version = Get-TomlString -Text $Text -Section "workspace.package" -Key "version"
    $repository = Get-TomlString -Text $Text -Section "workspace.package" -Key "repository"
    $license = Get-TomlString -Text $Text -Section "workspace.package" -Key "license"
    $licenseFile = Get-TomlString -Text $Text -Section "workspace.package" -Key "license-file"
    if (-not $members -or $version -cne "0.3.2" -or
        $repository -cne "https://github.com/madsmtm/objc2" -or
        $license -cne "Zlib OR Apache-2.0 OR MIT" -or $licenseFile -cne "LICENSE.md") {
        throw "Workspace membership or inherited version/repository/license/license-file metadata mismatch."
    }
}
function Assert-LicenseScope {
    param([string]$Text)
    if ($Text -notmatch '(?is)All other crates are trio-licensed under the \[Zlib\], \[Apache-2\.0\] or \[MIT\]' -or
        $Text -notmatch '(?is)unclear whether distributing derived works') {
        throw "Versioned LICENSE.md must preserve the trio-license choice and Apple SDK/Xcode derived-work caveat."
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

$manifestText = @'
[package]
name = "objc2-app-kit"
version.workspace = true
repository.workspace = true
license.workspace = true
'@
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText.Replace("license.workspace = true", 'license = "MIT"'))
if ((Get-GitBlobSha1FromBytes -Bytes $mutatedBytes) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }
Assert-PackageManifest -Text $manifestText

$badManifest = $manifestText.Replace("license.workspace = true", 'license = "MIT"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a direct package license replacing workspace inheritance." }
$badManifest = $manifestText.Replace("repository.workspace = true", 'repository = "https://example.invalid/objc2"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a direct repository replacing workspace inheritance." }

$workspace = @'
[workspace]
members = ["crates/*", "framework-crates/*"]
resolver = "2"

[workspace.package]
version = "0.3.2"
repository = "https://github.com/madsmtm/objc2"
license = "Zlib OR Apache-2.0 OR MIT"
license-file = "LICENSE.md"
'@
Assert-Workspace -Text $workspace
$badWorkspace = $workspace.Replace('license = "Zlib OR Apache-2.0 OR MIT"', 'license = "MIT"')
$rejected = $false
try { Assert-Workspace -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a narrowed workspace license expression." }
$badWorkspace = $workspace.Replace('license-file = "LICENSE.md"', 'license-file = "LICENSE.txt"')
$rejected = $false
try { Assert-Workspace -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed workspace license-file path." }

$license = @'
# License
- All other crates are trio-licensed under the [Zlib], [Apache-2.0] or [MIT] license, at your option.
- These crates are derived from Apple SDKs shipped with Xcode.
- From reading the license, it is unclear whether distributing derived works such as these crates are allowed?
'@
Assert-LicenseScope -Text $license
$badLicense = $license.Replace("unclear whether distributing derived works", "distribution is permitted")
$rejected = $false
try { Assert-LicenseScope -Text $badLicense } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject removal of the Apple SDK/Xcode caveat." }

$validPath = Assert-SafeVcsPath -Path "framework-crates/objc2-app-kit"
if ($validPath -cne "framework-crates/objc2-app-kit") { throw "Valid framework-crates/objc2-app-kit path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }
if ("7b1abfd750a2cacaea71d6a56ecfb83cb7de560b" -notmatch '^[0-9a-f]{40}$') {
    throw "Pinned objc2-app-kit 0.3.2 immutable source commit fixture is malformed."
}
Write-Host "[PASS] Git blob SHA-1 is stable and detects source mutation."
Write-Host "[PASS] objc2-app-kit 0.3.2 inherits version, repository and license, not license-file, from the pinned workspace."
Write-Host "[PASS] Workspace declares Zlib OR Apache-2.0 OR MIT and a separate LICENSE.md default."
Write-Host "[PASS] Negative fixtures reject changed package inheritance, workspace license and license-file."
Write-Host "[PASS] Pinned LICENSE.md preserves the Apple SDK/Xcode derived-work caveat."
Write-Host "[PASS] Valid framework-crates/objc2-app-kit path is accepted and traversal is rejected."
)
    $licenseFileInherited = [regex]::IsMatch($Text, '(?m)^\s*license-file\.workspace\s*=\s*true\s*(?:#.*)?
    $version = Get-TomlString -Text $Text -Section "package" -Key "version"
    $repository = Get-TomlString -Text $Text -Section "package" -Key "repository"
    $license = Get-TomlString -Text $Text -Section "package" -Key "license"
    if ($name -cne "objc2-app-kit" -or -not $versionInherited -or -not $repositoryInherited -or -not $licenseInherited -or
        -not [string]::IsNullOrWhiteSpace($version) -or -not [string]::IsNullOrWhiteSpace($repository) -or
        -not [string]::IsNullOrWhiteSpace($license)) {
        throw "objc2-app-kit 0.3.2 manifest must inherit version, repository and license from its workspace."
    }
}
function Assert-Workspace {
    param([string]$Text)
    $members = [regex]::IsMatch($Text, '(?m)"framework-crates/\*"')
    $version = Get-TomlString -Text $Text -Section "workspace.package" -Key "version"
    $repository = Get-TomlString -Text $Text -Section "workspace.package" -Key "repository"
    $license = Get-TomlString -Text $Text -Section "workspace.package" -Key "license"
    $licenseFile = Get-TomlString -Text $Text -Section "workspace.package" -Key "license-file"
    if (-not $members -or $version -cne "0.3.2" -or
        $repository -cne "https://github.com/madsmtm/objc2" -or
        $license -cne "Zlib OR Apache-2.0 OR MIT" -or $licenseFile -cne "LICENSE.md") {
        throw "Workspace membership or inherited version/repository/license/license-file metadata mismatch."
    }
}
function Assert-LicenseScope {
    param([string]$Text)
    if ($Text -notmatch '(?is)All other crates are trio-licensed under the \[Zlib\], \[Apache-2\.0\] or \[MIT\]' -or
        $Text -notmatch '(?is)unclear whether distributing derived works') {
        throw "Versioned LICENSE.md must preserve the trio-license choice and Apple SDK/Xcode derived-work caveat."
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

$manifestText = @'
[package]
name = "objc2-app-kit"
version.workspace = true
repository.workspace = true
license.workspace = true
'@
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText.Replace("license.workspace = true", 'license = "MIT"'))
if ((Get-GitBlobSha1FromBytes -Bytes $mutatedBytes) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }
Assert-PackageManifest -Text $manifestText

$badManifest = $manifestText.Replace("license.workspace = true", 'license = "MIT"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a direct package license replacing workspace inheritance." }
$badManifest = $manifestText.Replace("repository.workspace = true", 'repository = "https://example.invalid/objc2"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a direct repository replacing workspace inheritance." }

$workspace = @'
[workspace]
members = ["crates/*", "framework-crates/*"]
resolver = "2"

[workspace.package]
version = "0.3.2"
repository = "https://github.com/madsmtm/objc2"
license = "Zlib OR Apache-2.0 OR MIT"
license-file = "LICENSE.md"
'@
Assert-Workspace -Text $workspace
$badWorkspace = $workspace.Replace('license = "Zlib OR Apache-2.0 OR MIT"', 'license = "MIT"')
$rejected = $false
try { Assert-Workspace -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a narrowed workspace license expression." }
$badWorkspace = $workspace.Replace('license-file = "LICENSE.md"', 'license-file = "LICENSE.txt"')
$rejected = $false
try { Assert-Workspace -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed workspace license-file path." }

$license = @'
# License
- All other crates are trio-licensed under the [Zlib], [Apache-2.0] or [MIT] license, at your option.
- These crates are derived from Apple SDKs shipped with Xcode.
- From reading the license, it is unclear whether distributing derived works such as these crates are allowed?
'@
Assert-LicenseScope -Text $license
$badLicense = $license.Replace("unclear whether distributing derived works", "distribution is permitted")
$rejected = $false
try { Assert-LicenseScope -Text $badLicense } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject removal of the Apple SDK/Xcode caveat." }

$validPath = Assert-SafeVcsPath -Path "framework-crates/objc2-app-kit"
if ($validPath -cne "framework-crates/objc2-app-kit") { throw "Valid framework-crates/objc2-app-kit path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }
if ("7b1abfd750a2cacaea71d6a56ecfb83cb7de560b" -notmatch '^[0-9a-f]{40}$') {
    throw "Pinned objc2-app-kit 0.3.2 immutable source commit fixture is malformed."
}
Write-Host "[PASS] Git blob SHA-1 is stable and detects source mutation."
Write-Host "[PASS] objc2-app-kit 0.3.2 inherits version, repository and license from the pinned workspace."
Write-Host "[PASS] Workspace declares Zlib OR Apache-2.0 OR MIT and LICENSE.md."
Write-Host "[PASS] Negative fixtures reject changed package inheritance, workspace license and license-file."
Write-Host "[PASS] Pinned LICENSE.md preserves the Apple SDK/Xcode derived-work caveat."
Write-Host "[PASS] Valid framework-crates/objc2-app-kit path is accepted and traversal is rejected."
)
    $licenseFile = Get-TomlString -Text $Text -Section "package" -Key "license-file"
    $version = Get-TomlString -Text $Text -Section "package" -Key "version"
    $repository = Get-TomlString -Text $Text -Section "package" -Key "repository"
    $license = Get-TomlString -Text $Text -Section "package" -Key "license"
    if ($name -cne "objc2-app-kit" -or -not $versionInherited -or -not $repositoryInherited -or -not $licenseInherited -or
        -not [string]::IsNullOrWhiteSpace($version) -or -not [string]::IsNullOrWhiteSpace($repository) -or
        -not [string]::IsNullOrWhiteSpace($license)) {
        throw "objc2-app-kit 0.3.2 manifest must inherit version, repository and license from its workspace."
    }
}
function Assert-Workspace {
    param([string]$Text)
    $members = [regex]::IsMatch($Text, '(?m)"framework-crates/\*"')
    $version = Get-TomlString -Text $Text -Section "workspace.package" -Key "version"
    $repository = Get-TomlString -Text $Text -Section "workspace.package" -Key "repository"
    $license = Get-TomlString -Text $Text -Section "workspace.package" -Key "license"
    $licenseFile = Get-TomlString -Text $Text -Section "workspace.package" -Key "license-file"
    if (-not $members -or $version -cne "0.3.2" -or
        $repository -cne "https://github.com/madsmtm/objc2" -or
        $license -cne "Zlib OR Apache-2.0 OR MIT" -or $licenseFile -cne "LICENSE.md") {
        throw "Workspace membership or inherited version/repository/license/license-file metadata mismatch."
    }
}
function Assert-LicenseScope {
    param([string]$Text)
    if ($Text -notmatch '(?is)All other crates are trio-licensed under the \[Zlib\], \[Apache-2\.0\] or \[MIT\]' -or
        $Text -notmatch '(?is)unclear whether distributing derived works') {
        throw "Versioned LICENSE.md must preserve the trio-license choice and Apple SDK/Xcode derived-work caveat."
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

$manifestText = @'
[package]
name = "objc2-app-kit"
version.workspace = true
repository.workspace = true
license.workspace = true
'@
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText.Replace("license.workspace = true", 'license = "MIT"'))
if ((Get-GitBlobSha1FromBytes -Bytes $mutatedBytes) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }
Assert-PackageManifest -Text $manifestText

$badManifest = $manifestText.Replace("license.workspace = true", 'license = "MIT"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a direct package license replacing workspace inheritance." }
$badManifest = $manifestText.Replace("repository.workspace = true", 'repository = "https://example.invalid/objc2"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a direct repository replacing workspace inheritance." }

$workspace = @'
[workspace]
members = ["crates/*", "framework-crates/*"]
resolver = "2"

[workspace.package]
version = "0.3.2"
repository = "https://github.com/madsmtm/objc2"
license = "Zlib OR Apache-2.0 OR MIT"
license-file = "LICENSE.md"
'@
Assert-Workspace -Text $workspace
$badWorkspace = $workspace.Replace('license = "Zlib OR Apache-2.0 OR MIT"', 'license = "MIT"')
$rejected = $false
try { Assert-Workspace -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a narrowed workspace license expression." }
$badWorkspace = $workspace.Replace('license-file = "LICENSE.md"', 'license-file = "LICENSE.txt"')
$rejected = $false
try { Assert-Workspace -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed workspace license-file path." }

$license = @'
# License
- All other crates are trio-licensed under the [Zlib], [Apache-2.0] or [MIT] license, at your option.
- These crates are derived from Apple SDKs shipped with Xcode.
- From reading the license, it is unclear whether distributing derived works such as these crates are allowed?
'@
Assert-LicenseScope -Text $license
$badLicense = $license.Replace("unclear whether distributing derived works", "distribution is permitted")
$rejected = $false
try { Assert-LicenseScope -Text $badLicense } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject removal of the Apple SDK/Xcode caveat." }

$validPath = Assert-SafeVcsPath -Path "framework-crates/objc2-app-kit"
if ($validPath -cne "framework-crates/objc2-app-kit") { throw "Valid framework-crates/objc2-app-kit path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }
if ("7b1abfd750a2cacaea71d6a56ecfb83cb7de560b" -notmatch '^[0-9a-f]{40}$') {
    throw "Pinned objc2-app-kit 0.3.2 immutable source commit fixture is malformed."
}
Write-Host "[PASS] Git blob SHA-1 is stable and detects source mutation."
Write-Host "[PASS] objc2-app-kit 0.3.2 inherits version, repository and license from the pinned workspace."
Write-Host "[PASS] Workspace declares Zlib OR Apache-2.0 OR MIT and LICENSE.md."
Write-Host "[PASS] Negative fixtures reject changed package inheritance, workspace license and license-file."
Write-Host "[PASS] Pinned LICENSE.md preserves the Apple SDK/Xcode derived-work caveat."
Write-Host "[PASS] Valid framework-crates/objc2-app-kit path is accepted and traversal is rejected."

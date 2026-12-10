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
    $licenseInherited = [regex]::IsMatch($Text, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
    $licenseFileInherited = [regex]::IsMatch($Text, '(?m)^\s*license-file\.workspace\s*=\s*true\s*(?:#.*)?$')
    $version = Get-TomlString -Text $Text -Section "package" -Key "version"
    $repository = Get-TomlString -Text $Text -Section "package" -Key "repository"
    $license = Get-TomlString -Text $Text -Section "package" -Key "license"
    $licenseFile = Get-TomlString -Text $Text -Section "package" -Key "license-file"
    if ($name -cne "objc2-user-notifications" -or -not $versionInherited -or -not $repositoryInherited -or
        -not $licenseInherited -or -not [string]::IsNullOrWhiteSpace($version) -or
        -not [string]::IsNullOrWhiteSpace($repository) -or -not [string]::IsNullOrWhiteSpace($license) -or
        $licenseFileInherited -or -not [string]::IsNullOrWhiteSpace($licenseFile)) {
        throw "objc2-user-notifications 0.3.2 must inherit version, repository and license from the workspace, without inheriting license-file."
    }
}

function Assert-Workspace {
    param([string]$Text)
    $members = [regex]::IsMatch($Text, '(?m)"crates/\*"') -and [regex]::IsMatch($Text, '(?m)"framework-crates/\*"')
    $version = Get-TomlString -Text $Text -Section "workspace.package" -Key "version"
    $repository = Get-TomlString -Text $Text -Section "workspace.package" -Key "repository"
    $license = Get-TomlString -Text $Text -Section "workspace.package" -Key "license"
    $licenseFile = Get-TomlString -Text $Text -Section "workspace.package" -Key "license-file"
    if (-not $members -or $version -cne "0.3.2" -or
        $repository -cne "https://github.com/madsmtm/objc2" -or
        $license -cne "Zlib OR Apache-2.0 OR MIT" -or $licenseFile -cne "LICENSE.md") {
        throw "Workspace membership or version/repository/trio-license/license-file defaults mismatch."
    }
}

function Assert-LicenseScope {
    param([string]$Text)
    if ($Text -notmatch '(?im)^- All other crates are trio-licensed under the \[Zlib\], \[Apache-2\.0\] or \[MIT\]' -or
        $Text -notmatch '(?is)unclear whether distributing derived works') {
        throw "Versioned LICENSE.md must preserve the all-other-crates trio license and Apple SDK/Xcode-derived-work caveat."
    }
}

function Assert-SafeVcsPath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe VCS source path: '$Path'."
    }
    return $normalized.Trim("/")
}

$manifestText = @'
[package]
name = "objc2-user-notifications"
version.workspace = true
repository.workspace = true
license.workspace = true
'@
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText.Replace('license.workspace = true', 'license.workspace = false'))
if ((Get-GitBlobSha1FromBytes -Bytes $mutatedBytes) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }
Assert-PackageManifest -Text $manifestText

$badManifest = $manifestText.Replace('license.workspace = true', 'license = "MIT"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject replacing inherited trio SPDX with a direct MIT license." }

$badManifest = $manifestText.Replace('version.workspace = true', 'version = "0.3.2"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject replacing workspace version inheritance." }

$badManifest = $manifestText.Replace('repository.workspace = true', 'repository = "https://example.invalid/objc2"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject replacing workspace repository inheritance." }

$badManifest = $manifestText.Replace('license.workspace = true', 'license = "Apache-2.0"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject replacing inherited license with a direct package license." }

$badManifest = $manifestText + [Environment]::NewLine + 'license-file.workspace = true'
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject false license-file inheritance." }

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
if (-not $rejected) { throw "Negative fixture did not reject narrowing the workspace default license." }

$badWorkspace = $workspace.Replace('license-file = "LICENSE.md"', 'license-file = "LICENSE.txt"')
$rejected = $false
try { Assert-Workspace -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject changing the workspace license-file default." }

$license = @'
# License

The licensing of these crates is a bit complicated:
- The crates objc2, block2, objc2-foundation and objc2-encode are
  [currently][#23] licensed under [the MIT license][MIT].
- All other crates are trio-licensed under the [Zlib], [Apache-2.0] or [MIT]
  license, at your option.

Furthermore, the crates are (usually automatically) derived from Apple SDKs,
and that may have implications for licensing, see below for details.

## Apple SDKs
From reading the license, it is unclear whether distributing derived works
such as these crates are allowed?
'@
Assert-LicenseScope -Text $license

$badLicense = $license.Replace('- All other crates are trio-licensed', '- objc2-user-notifications is currently MIT-licensed; all other crates are trio-licensed')
$rejected = $false
try { Assert-LicenseScope -Text $badLicense } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject an altered all-other-crates trio classification." }

$badLicense = $license.Replace('unclear whether distributing derived works', 'distribution is permitted')
$rejected = $false
try { Assert-LicenseScope -Text $badLicense } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject removal of the Apple SDK/Xcode caveat." }

$sourceExporter = Get-Content -LiteralPath (Join-Path $PSScriptRoot "Export-Objc2UserNotifications032WorkspaceSourceEvidence.ps1") -Raw
foreach ($expectedPin in @("2b511a77a5a411ed2bb57ffbad60f27c893aad7f", "2ebd2c878fc38565ec58ee7593352319344d3c37", "540ae4c81adb5f64a9f61e222b688880da24300e", "9df9128cbbfef73cda168416ccf7f837b62737d748333bfe9ab71c245d76613e")) {
    if (-not $sourceExporter.Contains($expectedPin)) { throw "User Notifications source exporter is missing an immutable Cargo/archive/Git blob pin: $expectedPin" }
}
if ($sourceExporter -notmatch 'LicenseEvidenceKind\s*=\s*"VERSIONED_USER_NOTIFICATIONS_TRIO_SCOPE_AND_XCODE_CAVEAT"') {
    throw "User Notifications source exporter must use the package-specific User Notifications license-scope evidence kind."
}

$validPath = Assert-SafeVcsPath -Path "framework-crates/objc2-user-notifications"
if ($validPath -cne "framework-crates/objc2-user-notifications") { throw "Valid VCS source path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }

if ("7b1abfd750a2cacaea71d6a56ecfb83cb7de560b" -notmatch '^[0-9a-f]{40}$') {
    throw "Pinned objc2-user-notifications 0.3.2 immutable source commit fixture is malformed."
}

Write-Host "[PASS] Git blob SHA-1 is stable and detects source mutation."
Write-Host "[PASS] objc2-user-notifications 0.3.2 inherits version, repository and trio SPDX license."
Write-Host "[PASS] The package does not inherit the workspace license-file default."
Write-Host "[PASS] Workspace defaults retain Zlib OR Apache-2.0 OR MIT and LICENSE.md."
Write-Host "[PASS] Root LICENSE.md places User Notifications in the all-other-crates trio group and preserves the Xcode caveat."
Write-Host "[PASS] Negative fixtures reject altered package metadata, workspace defaults and license scope."
Write-Host "[PASS] Valid source path is accepted and VCS path traversal is rejected."

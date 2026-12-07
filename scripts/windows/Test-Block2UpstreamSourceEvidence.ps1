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
function Assert-Block2LicenseScope {
    param([string]$Text)
    if ($Text -notmatch '(?is)crates.{0,180}block2.{0,180}MIT license') {
        throw "Pinned objc2 LICENSE.md does not explicitly identify block2 as MIT-licensed."
    }
    if ($Text -notmatch '(?i)Apple SDKs' -or $Text -notmatch '(?i)Xcode license') {
        throw "Pinned objc2 LICENSE.md is missing the Apple SDK-derived licensing caveat."
    }
}
function Assert-SafeVcsPath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe VCS source path: '$Path'."
    }
    return $normalized.Trim("/")
}

$manifestText = @(
    "[package]",
    'name = "block2"',
    'version = "0.6.2"',
    'license = "MIT"',
    'repository = "https://github.com/madsmtm/objc2"'
) -join [Environment]::NewLine
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText + [Environment]::NewLine)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$changedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText + "# modified" + [Environment]::NewLine)
if ((Get-GitBlobSha1FromBytes -Bytes $changedBytes) -ceq $blobA) { throw "Negative source mutation did not change the Git blob identity." }

$sourcePackageManifest = @(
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
$repositoryInherited = [regex]::IsMatch($sourcePackageManifest, '(?m)^\s*repository\.workspace\s*=\s*true\s*$')
$workspaceRepository = Get-TomlString -Text $workspaceManifest -Section "workspace.package" -Key "repository"
$workspaceLicense = Get-TomlString -Text $workspaceManifest -Section "workspace.package" -Key "license"
$packageLicense = Get-TomlString -Text $sourcePackageManifest -Section "package" -Key "license"
if (-not $repositoryInherited -or $workspaceRepository -cne "https://github.com/madsmtm/objc2" -or $packageLicense -cne "MIT" -or [string]::IsNullOrWhiteSpace($workspaceLicense)) {
    throw "Positive package-to-workspace repository/license inheritance fixture failed."
}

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
$missingWorkspaceRepository = $workspaceManifest -replace '(?m)^repository\s*=.*$', ''
if ((Get-TomlString -Text $missingWorkspaceRepository -Section "workspace.package" -Key "repository") -cne "") {
    throw "Negative workspace repository fixture did not remove the inherited repository URL."
}

$licenseText = @(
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
Assert-Block2LicenseScope -Text $licenseText
$missingBlock2 = $licenseText -replace '(?im)^- The crates.*(?:\r?\n\s*currently licensed under.*)?$', ''
$rejected = $false
try { Assert-Block2LicenseScope -Text $missingBlock2 } catch { $rejected = $true }
if (-not $rejected) { throw "Negative license fixture did not reject LICENSE.md without the block2 MIT classification." }

$path = Assert-SafeVcsPath -Path "."
if ($path -ne "") { throw "Repository-root Cargo VCS path should normalize to empty." }
$path = Assert-SafeVcsPath -Path "crates/block2"
if ($path -cne "crates/block2") { throw "Valid repository-relative Cargo VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative VCS path fixture did not reject path traversal." }

Write-Host "[PASS] Git blob SHA-1 is stable for identical bytes and changes after source mutation."
Write-Host "[PASS] block2 0.6.x repository inheritance resolves through pinned workspace metadata."
Write-Host "[PASS] block2 0.5.x explicit repository declaration is accepted without requiring workspace metadata."
Write-Host "[PASS] objc2 LICENSE.md explicitly maps block2 to MIT."
Write-Host "[PASS] Apple SDK and Xcode licensing caveat remains visible in source evidence."
Write-Host "[PASS] Repository-root and nested Cargo VCS paths are normalized safely."
Write-Host "[PASS] Path traversal and missing block2 license classification are rejected."
)
if ($explicitRepository -cne "https://github.com/madsmtm/objc2" -or $explicitInherited) {
    throw "Positive explicit package repository fixture failed."
}
$missingRepositoryManifest = $explicitPackageManifest -replace '(?m)^repository\s*=.*$missingWorkspaceRepository = $workspaceManifest -replace '(?m)^repository\s*=.*$', ''
if ((Get-TomlString -Text $missingWorkspaceRepository -Section "workspace.package" -Key "repository") -cne "") {
    throw "Negative workspace repository fixture did not remove the inherited repository URL."
}

$licenseText = @(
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
Assert-Block2LicenseScope -Text $licenseText
$missingBlock2 = $licenseText -replace '(?im)^- The crates.*(?:\r?\n\s*currently licensed under.*)?$', ''
$rejected = $false
try { Assert-Block2LicenseScope -Text $missingBlock2 } catch { $rejected = $true }
if (-not $rejected) { throw "Negative license fixture did not reject LICENSE.md without the block2 MIT classification." }

$path = Assert-SafeVcsPath -Path "."
if ($path -ne "") { throw "Repository-root Cargo VCS path should normalize to empty." }
$path = Assert-SafeVcsPath -Path "crates/block2"
if ($path -cne "crates/block2") { throw "Valid repository-relative Cargo VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative VCS path fixture did not reject path traversal." }

Write-Host "[PASS] Git blob SHA-1 is stable for identical bytes and changes after source mutation."
Write-Host "[PASS] Upstream block2 package repository and MIT declaration resolve through the pinned workspace manifest."
Write-Host "[PASS] objc2 LICENSE.md explicitly maps block2 to MIT."
Write-Host "[PASS] Apple SDK and Xcode licensing caveat remains visible in source evidence."
Write-Host "[PASS] Repository-root and nested Cargo VCS paths are normalized safely."
Write-Host "[PASS] Path traversal and missing block2 license classification are rejected."
, ''
$missingRepository = Get-TomlString -Text $missingRepositoryManifest -Section "package" -Key "repository"
$missingInherited = [regex]::IsMatch($missingRepositoryManifest, '(?m)^\s*repository\.workspace\s*=\s*true\s*$missingWorkspaceRepository = $workspaceManifest -replace '(?m)^repository\s*=.*$', ''
if ((Get-TomlString -Text $missingWorkspaceRepository -Section "workspace.package" -Key "repository") -cne "") {
    throw "Negative workspace repository fixture did not remove the inherited repository URL."
}

$licenseText = @(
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
Assert-Block2LicenseScope -Text $licenseText
$missingBlock2 = $licenseText -replace '(?im)^- The crates.*(?:\r?\n\s*currently licensed under.*)?$', ''
$rejected = $false
try { Assert-Block2LicenseScope -Text $missingBlock2 } catch { $rejected = $true }
if (-not $rejected) { throw "Negative license fixture did not reject LICENSE.md without the block2 MIT classification." }

$path = Assert-SafeVcsPath -Path "."
if ($path -ne "") { throw "Repository-root Cargo VCS path should normalize to empty." }
$path = Assert-SafeVcsPath -Path "crates/block2"
if ($path -cne "crates/block2") { throw "Valid repository-relative Cargo VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative VCS path fixture did not reject path traversal." }

Write-Host "[PASS] Git blob SHA-1 is stable for identical bytes and changes after source mutation."
Write-Host "[PASS] Upstream block2 package repository and MIT declaration resolve through the pinned workspace manifest."
Write-Host "[PASS] objc2 LICENSE.md explicitly maps block2 to MIT."
Write-Host "[PASS] Apple SDK and Xcode licensing caveat remains visible in source evidence."
Write-Host "[PASS] Repository-root and nested Cargo VCS paths are normalized safely."
Write-Host "[PASS] Path traversal and missing block2 license classification are rejected."
)
if ($missingRepository -or $missingInherited) {
    throw "Negative package repository fixture did not remove both explicit and inherited repository declarations."
}
if ((Get-TomlString -Text $missingWorkspaceRepository -Section "workspace.package" -Key "repository") -cne "") {
    throw "Negative workspace repository fixture did not remove the inherited repository URL."
}

$licenseText = @(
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
Assert-Block2LicenseScope -Text $licenseText
$missingBlock2 = $licenseText -replace '(?im)^- The crates.*(?:\r?\n\s*currently licensed under.*)?$', ''
$rejected = $false
try { Assert-Block2LicenseScope -Text $missingBlock2 } catch { $rejected = $true }
if (-not $rejected) { throw "Negative license fixture did not reject LICENSE.md without the block2 MIT classification." }

$path = Assert-SafeVcsPath -Path "."
if ($path -ne "") { throw "Repository-root Cargo VCS path should normalize to empty." }
$path = Assert-SafeVcsPath -Path "crates/block2"
if ($path -cne "crates/block2") { throw "Valid repository-relative Cargo VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative VCS path fixture did not reject path traversal." }

Write-Host "[PASS] Git blob SHA-1 is stable for identical bytes and changes after source mutation."
Write-Host "[PASS] Upstream block2 package repository and MIT declaration resolve through the pinned workspace manifest."
Write-Host "[PASS] objc2 LICENSE.md explicitly maps block2 to MIT."
Write-Host "[PASS] Apple SDK and Xcode licensing caveat remains visible in source evidence."
Write-Host "[PASS] Repository-root and nested Cargo VCS paths are normalized safely."
Write-Host "[PASS] Path traversal and missing block2 license classification are rejected."

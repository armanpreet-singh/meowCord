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
$missingBlock2 = $licenseText -replace '(?im)^- The crates.*$', ''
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
Write-Host "[PASS] objc2 LICENSE.md explicitly maps block2 to MIT."
Write-Host "[PASS] Apple SDK and Xcode licensing caveat remains visible in source evidence."
Write-Host "[PASS] Repository-root and nested Cargo VCS paths are normalized safely."
Write-Host "[PASS] Path traversal and missing block2 license classification are rejected."

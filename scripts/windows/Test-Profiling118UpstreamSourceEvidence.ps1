[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$expectedChecksum = "3d595e54a326bc53c1c197b32d295e14b169e3cfeaa8dc82b529f947fba6bcf5"
$expectedPackageManifestBlobSha1 = "f1a1a97cfa6e3b1bcafc6f53c91671cecf319f43"
$expectedWorkspaceManifestBlobSha1 = "8e089ad85fc2ed9a59bad17a08fc10ab762a5251"
$expectedMitLicenseBlobSha1 = "6a84e059ad8b43e03c2b06bc2af4dc1d8442808d"
$expectedApacheLicenseBlobSha1 = "139dce95d473c201a8561ef17536314d8b8cda65"
$exporterPath = Join-Path $PSScriptRoot "Export-Profiling118UpstreamSourceEvidence.ps1"
$exporterText = Get-Content -LiteralPath $exporterPath -Raw
$expectedChecksumLiteral = '$expectedChecksum = "' + $expectedChecksum + '"'
if (-not $exporterText.Contains($expectedChecksumLiteral)) {
    throw "Source exporter checksum must match the immutable Slint Cargo.lock archive SHA-256."
}
$expectedBlobLiterals = @(
    '$expectedPackageManifestBlobSha1 = "' + $expectedPackageManifestBlobSha1 + '"',
    '$expectedWorkspaceManifestBlobSha1 = "' + $expectedWorkspaceManifestBlobSha1 + '"',
    '$expectedMitLicenseBlobSha1 = "' + $expectedMitLicenseBlobSha1 + '"',
    '$expectedApacheLicenseBlobSha1 = "' + $expectedApacheLicenseBlobSha1 + '"'
)
foreach ($literal in $expectedBlobLiterals) {
    if (-not $exporterText.Contains($literal)) {
        throw "Source exporter must pin package, workspace, LICENSE-MIT and LICENSE-APACHE Git blob identities."
    }
}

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
    $version = Get-TomlString -Text $Text -Section "package" -Key "version"
    $license = Get-TomlString -Text $Text -Section "package" -Key "license"
    $repository = Get-TomlString -Text $Text -Section "package" -Key "repository"
    $repositoryInherited = [regex]::IsMatch($Text, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
    $licenseInherited = [regex]::IsMatch($Text, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
    if ($name -cne "profiling" -or $version -cne "1.0.18" -or
        $license -cne "MIT OR Apache-2.0" -or $repository -cne "https://github.com/aclysma/profiling" -or
        $repositoryInherited -or $licenseInherited) {
        throw "profiling 1.0.18 manifest must directly declare its exact identity, full SPDX expression and repository."
    }
}
function Assert-WorkspaceMembership {
    param([string]$Text)
    $members = [regex]::IsMatch($Text, '(?m)"profiling"(?:\s*,|\s*$)')
    $workspacePackage = Get-TomlSection -Text $Text -Section "workspace.package"
    if (-not $members -or -not [string]::IsNullOrWhiteSpace($workspacePackage)) {
        throw "Workspace must include profiling and must not define inherited workspace package metadata."
    }
}
function Assert-MitLicense {
    param([string]$Text)
    if ($Text -notmatch '(?m)^MIT License\s*$' -or
        $Text -notmatch '(?is)Permission is hereby granted, free of charge') {
        throw "LICENSE-MIT is missing its MIT heading or grant."
    }
}
function Assert-ApacheLicense {
    param([string]$Text)
    if ($Text -notmatch '(?is)Apache License\s+Version 2\.0' -or
        $Text -notmatch '(?is)http://www\.apache\.org/licenses/LICENSE-2\.0') {
        throw "LICENSE-APACHE is missing the Apache License 2.0 designation."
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
function Get-PinnedRawSourceUrl {
    param([string]$Repository, [string]$Commit, [string]$Path)
    if ($Repository -cne "aclysma/profiling") { throw "Unexpected upstream repository." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Commit must be an immutable SHA." }
    $Path = Assert-SafeVcsPath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Source path must not be empty." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    return "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
}

$manifestText = @(
    "[package]",
    'name = "profiling"',
    'version = "1.0.18"',
    'repository = "https://github.com/aclysma/profiling"',
    'license = "MIT OR Apache-2.0"'
) -join [Environment]::NewLine
Assert-PackageManifest -Text $manifestText
$badManifest = $manifestText.Replace('license = "MIT OR Apache-2.0"', 'license = "MIT"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed or simplified SPDX expression." }
$badManifest = $manifestText.Replace('repository = "https://github.com/aclysma/profiling"', 'repository = "https://example.invalid/profiling"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject altered repository metadata." }
$badManifest = $manifestText.Replace('license = "MIT OR Apache-2.0"', 'license.workspace = true')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject inherited package licensing." }

$workspace = @(
    "[workspace]",
    "members = [",
    '    "profiling",',
    '    "profiling-procmacros",',
    '    ".",',
    "]",
    "exclude = [",
    '    "demo-puffin"',
    "]"
) -join [Environment]::NewLine
Assert-WorkspaceMembership -Text $workspace
$badWorkspace = $workspace.Replace('"profiling",', '"other-crate",')
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace membership that excludes profiling." }
$badWorkspace = $workspace + [Environment]::NewLine + "[workspace.package]" + [Environment]::NewLine + 'license = "MIT OR Apache-2.0"'
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject inherited workspace package metadata." }

$mitLicense = @(
    "MIT License",
    "",
    "Copyright (c) Example",
    "",
    "Permission is hereby granted, free of charge, to any person obtaining a copy",
    "of this software and associated documentation files (the ""Software""), to deal",
    "in the Software without restriction."
) -join [Environment]::NewLine
Assert-MitLicense -Text $mitLicense
$badMitLicense = $mitLicense.Replace("Permission is hereby granted, free of charge", "Permission is denied")
$rejected = $false
try { Assert-MitLicense -Text $badMitLicense } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject altered MIT grant text." }

$apacheLicense = @(
    "Apache License",
    "Version 2.0, January 2004",
    "http://www.apache.org/licenses/LICENSE-2.0",
    "",
    "TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION"
) -join [Environment]::NewLine
Assert-ApacheLicense -Text $apacheLicense
$badApacheLicense = $apacheLicense.Replace("Version 2.0, January 2004", "Version 1.0")
$rejected = $false
try { Assert-ApacheLicense -Text $badApacheLicense } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed Apache license version." }

$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText + [Environment]::NewLine)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText.Replace('license = "MIT OR Apache-2.0"', 'license = "Apache-2.0"') + [Environment]::NewLine)
if ((Get-GitBlobSha1FromBytes -Bytes $mutatedBytes) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }

$tempGit = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-profiling-git-blob-fixture-" + [guid]::NewGuid().ToString("N"))
try {
    New-Item -ItemType Directory -Path $tempGit -Force | Out-Null
    & git -C $tempGit init --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize local Git blob fixture." }
    & git -C $tempGit config core.autocrlf false
    if ($LASTEXITCODE -ne 0) { throw "Could not disable Git line-ending conversion in local Git fixture." }
    & git -C $tempGit config user.name "profiling fixture"
    if ($LASTEXITCODE -ne 0) { throw "Could not configure local Git fixture author." }
    & git -C $tempGit config user.email "fixture@example.invalid"
    if ($LASTEXITCODE -ne 0) { throw "Could not configure local Git fixture email." }
    $fixturePath = Join-Path $tempGit "Cargo.toml"
    [System.IO.File]::WriteAllBytes($fixturePath, $manifestBytes)
    & git -C $tempGit add -- Cargo.toml
    if ($LASTEXITCODE -ne 0) { throw "Could not stage local Git blob fixture." }
    & git -C $tempGit commit --quiet -m "fixture"
    if ($LASTEXITCODE -ne 0) { throw "Could not commit local Git blob fixture." }
    $fixtureCommit = (& git -C $tempGit rev-parse HEAD | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0) { throw "Could not resolve local Git fixture commit." }
    $treeBlob = & git -C $tempGit rev-parse --verify "${fixtureCommit}:Cargo.toml"
    if ($LASTEXITCODE -ne 0 -or ($treeBlob | Out-String).Trim().ToLowerInvariant() -cne $blobA) {
        throw "Local Git tree blob does not match the canonical Git blob SHA-1."
    }
    & git -C $tempGit rev-parse --verify "${fixtureCommit}:../outside" 2>$null | Out-Null
    $outsideExitCode = $LASTEXITCODE
    if ($outsideExitCode -eq 0) { throw "Local Git tree lookup did not reject path traversal." }
}
finally {
    if (Test-Path -LiteralPath $tempGit) { Remove-Item -LiteralPath $tempGit -Recurse -Force }
}

$validPath = Assert-SafeVcsPath -Path "profiling"
if ($validPath -cne "profiling") { throw "Valid profiling VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }
$rawUrl = Get-PinnedRawSourceUrl -Repository "aclysma/profiling" -Commit "8271551172eb6fa4cba47369aedd93790c623df9" -Path $validPath
$expectedRawUrl = "https://raw.githubusercontent.com/aclysma/profiling/8271551172eb6fa4cba47369aedd93790c623df9/profiling"
if ($rawUrl -cne $expectedRawUrl) { throw "Commit-pinned raw source URL fixture failed." }
$rejected = $false
try { [void](Get-PinnedRawSourceUrl -Repository "aclysma/other" -Commit "8271551172eb6fa4cba47369aedd93790c623df9" -Path $validPath) } catch { $rejected = $true }
if (-not $rejected) { throw "Pinned source URL fixture did not reject an unexpected repository." }
$rejected = $false
try { [void](Get-PinnedRawSourceUrl -Repository "aclysma/profiling" -Commit "main" -Path $validPath) } catch { $rejected = $true }
if (-not $rejected) { throw "Pinned source URL fixture did not reject a mutable branch name." }
Write-Host "[PASS] profiling 1.0.18 manifest explicitly declares MIT OR Apache-2.0 and its repository."
Write-Host "[PASS] Workspace includes the profiling crate and contains no inherited package license."
Write-Host "[PASS] Negative fixtures reject changed SPDX, repository and workspace metadata."
Write-Host "[PASS] Both MIT and Apache 2.0 license sources are independently checked."
Write-Host "[PASS] Git blob SHA-1 is stable, detects source mutation and matches a local Git tree object."
Write-Host "[PASS] Valid profiling path is accepted and traversal is rejected."
Write-Host "[PASS] Raw source URLs require the expected repository and immutable release commit."

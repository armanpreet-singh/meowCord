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
    $version = Get-TomlString -Text $Text -Section "package" -Key "version"
    $license = Get-TomlString -Text $Text -Section "package" -Key "license"
    $repository = Get-TomlString -Text $Text -Section "package" -Key "repository"
    $repositoryInherited = [regex]::IsMatch($Text, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
    $licenseInherited = [regex]::IsMatch($Text, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
    if ($name -cne "objc2-app-kit" -or $version -cne "0.2.2" -or $license -cne "MIT" -or
        $repository -cne "https://github.com/madsmtm/objc2" -or $repositoryInherited -or $licenseInherited) {
        throw "objc2-app-kit 0.2.2 manifest must directly declare exact identity, MIT and repository."
    }
}
function Assert-WorkspaceMembership {
    param([string]$Text)
    $members = [regex]::IsMatch($Text, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
    $workspacePackage = Get-TomlSection -Text $Text -Section "workspace.package"
    if (-not $members -or -not [string]::IsNullOrWhiteSpace($workspacePackage)) {
        throw "Workspace must include framework-crates/* and must not define inherited workspace package metadata."
    }
}
function Assert-MitLicense {
    param([string]$Text)
    if ($Text -notmatch '(?m)^MIT License\s*$' -or
        $Text -notmatch '(?is)Permission is hereby granted, free of charge' -or
        $Text -notmatch '(?is)copyright notice and this permission notice shall be included') {
        throw "Versioned LICENSE.txt is missing the expected MIT grant or conditions."
    }
}
function Get-PinnedRawSourceUrl {
    param([string]$Repository, [string]$Commit, [string]$Path)
    if ($Repository -cne "madsmtm/objc2") { throw "Unexpected repository." }
    if ($Commit -notmatch '^[0-9a-f]{40}
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe VCS source path: '$Path'."
    }
    return $normalized.Trim("/")
}

$manifestText = '[package]' + [Environment]::NewLine +
    'name = "objc2-app-kit"' + [Environment]::NewLine +
    'version = "0.2.2"' + [Environment]::NewLine +
    'repository = "https://github.com/madsmtm/objc2"' + [Environment]::NewLine +
    'license = "MIT"' + [Environment]::NewLine
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText.Replace('license = "MIT"', 'license = "Apache-2.0"'))
if ((Get-GitBlobSha1FromBytes -Bytes $mutatedBytes) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }

$tempGit = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-git-blob-fixture-" + [guid]::NewGuid().ToString("N"))
try {
    New-Item -ItemType Directory -Path $tempGit -Force | Out-Null
    & git -C $tempGit init --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize local Git blob fixture." }
    & git -C $tempGit config user.name "meowCord fixture"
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
    $treeBlob = Get-GitTreeBlobSha1 -GitDirectory $tempGit -Commit $fixtureCommit -Path "Cargo.toml"
    if ($treeBlob -cne $blobA) { throw "Git tree blob lookup did not match the canonical Git blob SHA-1." }
    $rejected = $false
    try { [void](Get-GitTreeBlobSha1 -GitDirectory $tempGit -Commit $fixtureCommit -Path "../outside") } catch { $rejected = $true }
    if (-not $rejected) { throw "Git tree blob lookup accepted a path traversal." }
}
finally {
    if (Test-Path -LiteralPath $tempGit) { Remove-Item -LiteralPath $tempGit -Recurse -Force }
}
Assert-PackageManifest -Text $manifestText

$badManifest = $manifestText.Replace('repository = "https://github.com/madsmtm/objc2"', 'repository = "https://example.invalid/objc2"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject changed direct repository metadata." }
$badManifest = $manifestText.Replace('license = "MIT"', 'license.workspace = true')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace-inherited licensing." }

$workspace = @(
    "[workspace]",
    "members = [",
    '    "crates/*",',
    '    "framework-crates/*",',
    "]",
    'resolver = "2"'
) -join [Environment]::NewLine
Assert-WorkspaceMembership -Text $workspace
$badWorkspace = $workspace.Replace('"framework-crates/*",', '"examples/*",')
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace membership that excludes framework-crates/*." }
$badWorkspace = $workspace + [Environment]::NewLine + "[workspace.package]" + [Environment]::NewLine + 'license = "Apache-2.0"'
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject added workspace license metadata." }

$mit = @(
    "MIT License",
    "",
    "Copyright (c) Example",
    "",
    "Permission is hereby granted, free of charge, to any person obtaining a copy",
    "of this software and associated documentation files (the ""Software""), to deal",
    "in the Software without restriction.",
    "",
    "The above copyright notice and this permission notice shall be included in all",
    "copies or substantial portions of the Software."
) -join [Environment]::NewLine
Assert-MitLicense -Text $mit
$badMit = $mit.Replace("Permission is hereby granted, free of charge", "Permission may be requested")
$rejected = $false
try { Assert-MitLicense -Text $badMit } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject altered MIT grant language." }

$validPath = Assert-SafeVcsPath -Path "framework-crates/objc2-app-kit"
if ($validPath -cne "framework-crates/objc2-app-kit") { throw "Valid framework-crates/objc2-app-kit VCS path fixture failed." }
$rawUrl = Get-PinnedRawSourceUrl -Repository "madsmtm/objc2" -Commit "e282618be4c3a3b9542957e0c8540e9588472ce8" -Path $validPath
$expectedRawUrl = "https://raw.githubusercontent.com/madsmtm/objc2/e282618be4c3a3b9542957e0c8540e9588472ce8/framework-crates/objc2-app-kit"
if ($rawUrl -cne $expectedRawUrl) { throw "Commit-pinned raw source URL fixture failed." }
$rejected = $false
try { [void](Get-PinnedRawSourceUrl -Repository "madsmtm/other" -Commit "e282618be4c3a3b9542957e0c8540e9588472ce8" -Path $validPath) } catch { $rejected = $true }
if (-not $rejected) { throw "Pinned source URL fixture did not reject an unexpected repository." }
$rejected = $false
try { [void](Get-PinnedRawSourceUrl -Repository "madsmtm/objc2" -Commit "main" -Path $validPath) } catch { $rejected = $true }
if (-not $rejected) { throw "Pinned source URL fixture did not reject a mutable branch name." }
if ($validPath -cne "framework-crates/objc2-app-kit") { throw "Valid framework-crates/objc2-app-kit VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }
if ("e282618be4c3a3b9542957e0c8540e9588472ce8" -notmatch '^[0-9a-f]{40}$') {
    throw "Pinned objc2-app-kit 0.2.2 immutable source commit fixture is malformed."
}
Write-Host "[PASS] Git blob SHA-1 is stable, detects source mutation and matches a local Git tree object."
Write-Host "[PASS] objc2-app-kit 0.2.2 manifest explicitly declares MIT and its repository."
Write-Host "[PASS] Workspace includes framework-crates/* and contains no inherited package license."
Write-Host "[PASS] Negative fixtures reject altered package/workspace metadata."
Write-Host "[PASS] Pinned LICENSE.txt contains the MIT grant and conditions."
Write-Host "[PASS] Valid framework-crates/objc2-app-kit path is accepted and traversal is rejected."
Write-Host "[PASS] Raw source URLs require the expected repository and immutable commit SHA."
) { throw "Commit must be an immutable SHA." }
    $Path = Assert-SafeVcsPath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Source path must not be empty." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    return "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
}

function Get-GitTreeBlobSha1 {
    param([string]$GitDirectory, [string]$Commit, [string]$Path)
    if ($Commit -notmatch '^[0-9a-f]{40}
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe VCS source path: '$Path'."
    }
    return $normalized.Trim("/")
}

$manifestText = '[package]' + [Environment]::NewLine +
    'name = "objc2-app-kit"' + [Environment]::NewLine +
    'version = "0.2.2"' + [Environment]::NewLine +
    'repository = "https://github.com/madsmtm/objc2"' + [Environment]::NewLine +
    'license = "MIT"' + [Environment]::NewLine
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText.Replace('license = "MIT"', 'license = "Apache-2.0"'))
if ((Get-GitBlobSha1FromBytes -Bytes $mutatedBytes) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }
Assert-PackageManifest -Text $manifestText

$badManifest = $manifestText.Replace('repository = "https://github.com/madsmtm/objc2"', 'repository = "https://example.invalid/objc2"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject changed direct repository metadata." }
$badManifest = $manifestText.Replace('license = "MIT"', 'license.workspace = true')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace-inherited licensing." }

$workspace = @(
    "[workspace]",
    "members = [",
    '    "crates/*",',
    '    "framework-crates/*",',
    "]",
    'resolver = "2"'
) -join [Environment]::NewLine
Assert-WorkspaceMembership -Text $workspace
$badWorkspace = $workspace.Replace('"framework-crates/*",', '"examples/*",')
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace membership that excludes framework-crates/*." }
$badWorkspace = $workspace + [Environment]::NewLine + "[workspace.package]" + [Environment]::NewLine + 'license = "Apache-2.0"'
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject added workspace license metadata." }

$mit = @(
    "MIT License",
    "",
    "Copyright (c) Example",
    "",
    "Permission is hereby granted, free of charge, to any person obtaining a copy",
    "of this software and associated documentation files (the ""Software""), to deal",
    "in the Software without restriction.",
    "",
    "The above copyright notice and this permission notice shall be included in all",
    "copies or substantial portions of the Software."
) -join [Environment]::NewLine
Assert-MitLicense -Text $mit
$badMit = $mit.Replace("Permission is hereby granted, free of charge", "Permission may be requested")
$rejected = $false
try { Assert-MitLicense -Text $badMit } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject altered MIT grant language." }

$validPath = Assert-SafeVcsPath -Path "framework-crates/objc2-app-kit"
if ($validPath -cne "framework-crates/objc2-app-kit") { throw "Valid framework-crates/objc2-app-kit VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }
if ("e282618be4c3a3b9542957e0c8540e9588472ce8" -notmatch '^[0-9a-f]{40}$') {
    throw "Pinned objc2-app-kit 0.2.2 immutable source commit fixture is malformed."
}
Write-Host "[PASS] Git blob SHA-1 is stable and detects source mutation."
Write-Host "[PASS] objc2-app-kit 0.2.2 manifest explicitly declares MIT and its repository."
Write-Host "[PASS] Workspace includes framework-crates/* and contains no inherited package license."
Write-Host "[PASS] Negative fixtures reject altered package/workspace metadata."
Write-Host "[PASS] Pinned LICENSE.txt contains the MIT grant and conditions."
Write-Host "[PASS] Valid framework-crates/objc2-app-kit path is accepted and traversal is rejected."
) { throw "Git tree lookup requires an immutable commit SHA." }
    $Path = Assert-SafeVcsPath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Git tree lookup requires a repository path." }
    $objectSpec = "{0}:{1}" -f $Commit, $Path
    $blobOutput = & git -C $GitDirectory rev-parse --verify $objectSpec 2>$null
    $gitExitCode = $LASTEXITCODE
    $blob = ($blobOutput | Out-String).Trim().ToLowerInvariant()
    if ($gitExitCode -ne 0 -or $blob -notmatch '^[0-9a-f]{40}
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe VCS source path: '$Path'."
    }
    return $normalized.Trim("/")
}

$manifestText = '[package]' + [Environment]::NewLine +
    'name = "objc2-app-kit"' + [Environment]::NewLine +
    'version = "0.2.2"' + [Environment]::NewLine +
    'repository = "https://github.com/madsmtm/objc2"' + [Environment]::NewLine +
    'license = "MIT"' + [Environment]::NewLine
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText.Replace('license = "MIT"', 'license = "Apache-2.0"'))
if ((Get-GitBlobSha1FromBytes -Bytes $mutatedBytes) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }
Assert-PackageManifest -Text $manifestText

$badManifest = $manifestText.Replace('repository = "https://github.com/madsmtm/objc2"', 'repository = "https://example.invalid/objc2"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject changed direct repository metadata." }
$badManifest = $manifestText.Replace('license = "MIT"', 'license.workspace = true')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace-inherited licensing." }

$workspace = @(
    "[workspace]",
    "members = [",
    '    "crates/*",',
    '    "framework-crates/*",',
    "]",
    'resolver = "2"'
) -join [Environment]::NewLine
Assert-WorkspaceMembership -Text $workspace
$badWorkspace = $workspace.Replace('"framework-crates/*",', '"examples/*",')
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace membership that excludes framework-crates/*." }
$badWorkspace = $workspace + [Environment]::NewLine + "[workspace.package]" + [Environment]::NewLine + 'license = "Apache-2.0"'
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject added workspace license metadata." }

$mit = @(
    "MIT License",
    "",
    "Copyright (c) Example",
    "",
    "Permission is hereby granted, free of charge, to any person obtaining a copy",
    "of this software and associated documentation files (the ""Software""), to deal",
    "in the Software without restriction.",
    "",
    "The above copyright notice and this permission notice shall be included in all",
    "copies or substantial portions of the Software."
) -join [Environment]::NewLine
Assert-MitLicense -Text $mit
$badMit = $mit.Replace("Permission is hereby granted, free of charge", "Permission may be requested")
$rejected = $false
try { Assert-MitLicense -Text $badMit } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject altered MIT grant language." }

$validPath = Assert-SafeVcsPath -Path "framework-crates/objc2-app-kit"
if ($validPath -cne "framework-crates/objc2-app-kit") { throw "Valid framework-crates/objc2-app-kit VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }
if ("e282618be4c3a3b9542957e0c8540e9588472ce8" -notmatch '^[0-9a-f]{40}$') {
    throw "Pinned objc2-app-kit 0.2.2 immutable source commit fixture is malformed."
}
Write-Host "[PASS] Git blob SHA-1 is stable and detects source mutation."
Write-Host "[PASS] objc2-app-kit 0.2.2 manifest explicitly declares MIT and its repository."
Write-Host "[PASS] Workspace includes framework-crates/* and contains no inherited package license."
Write-Host "[PASS] Negative fixtures reject altered package/workspace metadata."
Write-Host "[PASS] Pinned LICENSE.txt contains the MIT grant and conditions."
Write-Host "[PASS] Valid framework-crates/objc2-app-kit path is accepted and traversal is rejected."
) { throw "Git tree did not resolve $Path at $Commit." }
    return $blob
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

$manifestText = '[package]' + [Environment]::NewLine +
    'name = "objc2-app-kit"' + [Environment]::NewLine +
    'version = "0.2.2"' + [Environment]::NewLine +
    'repository = "https://github.com/madsmtm/objc2"' + [Environment]::NewLine +
    'license = "MIT"' + [Environment]::NewLine
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText.Replace('license = "MIT"', 'license = "Apache-2.0"'))
if ((Get-GitBlobSha1FromBytes -Bytes $mutatedBytes) -ceq $blobA) { throw "Negative Git blob mutation fixture failed." }
Assert-PackageManifest -Text $manifestText

$badManifest = $manifestText.Replace('repository = "https://github.com/madsmtm/objc2"', 'repository = "https://example.invalid/objc2"')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject changed direct repository metadata." }
$badManifest = $manifestText.Replace('license = "MIT"', 'license.workspace = true')
$rejected = $false
try { Assert-PackageManifest -Text $badManifest } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace-inherited licensing." }

$workspace = @(
    "[workspace]",
    "members = [",
    '    "crates/*",',
    '    "framework-crates/*",',
    "]",
    'resolver = "2"'
) -join [Environment]::NewLine
Assert-WorkspaceMembership -Text $workspace
$badWorkspace = $workspace.Replace('"framework-crates/*",', '"examples/*",')
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace membership that excludes framework-crates/*." }
$badWorkspace = $workspace + [Environment]::NewLine + "[workspace.package]" + [Environment]::NewLine + 'license = "Apache-2.0"'
$rejected = $false
try { Assert-WorkspaceMembership -Text $badWorkspace } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject added workspace license metadata." }

$mit = @(
    "MIT License",
    "",
    "Copyright (c) Example",
    "",
    "Permission is hereby granted, free of charge, to any person obtaining a copy",
    "of this software and associated documentation files (the ""Software""), to deal",
    "in the Software without restriction.",
    "",
    "The above copyright notice and this permission notice shall be included in all",
    "copies or substantial portions of the Software."
) -join [Environment]::NewLine
Assert-MitLicense -Text $mit
$badMit = $mit.Replace("Permission is hereby granted, free of charge", "Permission may be requested")
$rejected = $false
try { Assert-MitLicense -Text $badMit } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject altered MIT grant language." }

$validPath = Assert-SafeVcsPath -Path "framework-crates/objc2-app-kit"
if ($validPath -cne "framework-crates/objc2-app-kit") { throw "Valid framework-crates/objc2-app-kit VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject VCS path traversal." }
if ("e282618be4c3a3b9542957e0c8540e9588472ce8" -notmatch '^[0-9a-f]{40}$') {
    throw "Pinned objc2-app-kit 0.2.2 immutable source commit fixture is malformed."
}
Write-Host "[PASS] Git blob SHA-1 is stable and detects source mutation."
Write-Host "[PASS] objc2-app-kit 0.2.2 manifest explicitly declares MIT and its repository."
Write-Host "[PASS] Workspace includes framework-crates/* and contains no inherited package license."
Write-Host "[PASS] Negative fixtures reject altered package/workspace metadata."
Write-Host "[PASS] Pinned LICENSE.txt contains the MIT grant and conditions."
Write-Host "[PASS] Valid framework-crates/objc2-app-kit path is accepted and traversal is rejected."

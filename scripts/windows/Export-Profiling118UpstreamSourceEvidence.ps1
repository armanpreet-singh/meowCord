[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\profiling-1.0.18-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-profiling-1.0.18-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$expectedRepository = "aclysma/profiling"
$expectedLicense = "MIT OR Apache-2.0"
$expectedVersion = "1.0.18"
$expectedChecksum = "3d595e54a326bc53c1c197b32d295e14b169e3cfeaa8dc82b529f947fba6bcf5"
$expectedCommit = "8271551172eb6fa4cba47369aedd93790c623df9"
$expectedPath = "profiling"
$expectedPackageManifestBlobSha1 = "f1a1a97cfa6e3b1bcafc6f53c91671cecf319f43"
$expectedWorkspaceManifestBlobSha1 = "8e089ad85fc2ed9a59bad17a08fc10ab762a5251"
$expectedMitLicenseBlobSha1 = "6a84e059ad8b43e03c2b06bc2af4dc1d8442808d"
$expectedApacheLicenseBlobSha1 = "139dce95d473c201a8561ef17536314d8b8cda65"

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-GitBlobSha1 {
    param([Parameter(Mandatory = $true)][string]$Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $bytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($bytes, 0, $payload, $prefix.Length, $bytes.Length)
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
function Assert-SafeSourcePath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe upstream source path: '$Path'."
    }
    return $normalized.Trim("/")
}

$script:GitObjectDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-profiling-git-" + [guid]::NewGuid().ToString("N"))
$script:GitObjectCommit = ""

function Get-PinnedGitBlobSha1 {
    param([string]$Repository, [string]$Commit, [string]$Path)
    if ($Repository -cne $expectedRepository) { throw "Unexpected Git object repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Git object lookup requires an immutable 40-character commit SHA." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Git object lookup requires a non-empty repository path." }

    if ([string]::IsNullOrWhiteSpace($script:GitObjectCommit)) {
        New-Item -ItemType Directory -Path $script:GitObjectDirectory -Force | Out-Null
        & git -C $script:GitObjectDirectory init --quiet
        if ($LASTEXITCODE -ne 0) { throw "Could not initialize the temporary upstream Git object store." }
        & git -C $script:GitObjectDirectory fetch --quiet --no-tags --depth=1 "https://github.com/$Repository.git" $Commit
        if ($LASTEXITCODE -ne 0) { throw "Could not fetch immutable upstream commit $Commit from $Repository using Git transport." }
        $script:GitObjectCommit = $Commit
    }
    elseif ($script:GitObjectCommit -cne $Commit) {
        throw "One source-evidence export cannot mix upstream Git commits."
    }

    $objectSpec = "{0}:{1}" -f $Commit, $Path
    $blobOutput = & git -C $script:GitObjectDirectory rev-parse --verify $objectSpec 2>$null
    $gitExitCode = $LASTEXITCODE
    $blob = ($blobOutput | Out-String).Trim().ToLowerInvariant()
    if ($gitExitCode -ne 0 -or $blob -notmatch '^[0-9a-f]{40}$') {
        throw "Pinned upstream Git tree has no regular blob for $Repository/$Path at commit $Commit."
    }
    return $blob
}

function Get-SourceFile {
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected profiling upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }

    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

try {
    $archiveCsv = Join-Path $ArchiveEvidenceDirectory "profiling-1.0.18-crate-archives.csv"
    if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) {
        throw "profiling 1.0.18 archive evidence CSV not found: $archiveCsv"
    }
    $archives = @(Import-Csv -LiteralPath $archiveCsv)
    if ($archives.Count -ne 1) { throw "Expected exactly one unique profiling 1.0.18 archive row; found $($archives.Count)." }
    $archive = $archives[0]
    if ($archive.Package -cne "profiling" -or $archive.Version -cne $expectedVersion -or
        $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
        $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
        $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
        $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
        $archive.VcsPathInRepository -cne $expectedPath -or
        $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
        throw "profiling 1.0.18 archive row does not match the exact Slint-only P0.56 scope and dual-license expression."
    }

    $packageKey = "profiling-$expectedVersion"
    $vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
    if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
    $vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
    $vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
    $vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
    if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
        $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
        throw "profiling 1.0.18 archive VCS provenance does not match the immutable upstream release pin. Commit '$vcsCommit', path '$vcsPath'."
    }

    $sourceRoot = Join-Path $OutputDirectory "profiling-1.0.18-source-evidence"
    $safeGroup = "profiling-aclysma-profiling-$vcsCommit"
    $records = New-Object System.Collections.Generic.List[object]

    $packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/profiling-1.0.18/Cargo.toml"
    $packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "profiling/Cargo.toml" -Destination $packageManifestPath
    if ($packageResult.ExpectedGitBlobSha1 -cne $expectedPackageManifestBlobSha1) {
        throw "Pinned profiling Cargo.toml Git blob does not match the 1.0.18 release source."
    }
    $packageText = Get-Content -LiteralPath $packageManifestPath -Raw
    $packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
    $packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
    $packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
    $packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
    $repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
    $licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
    if ($packageName -cne "profiling" -or $packageVersion -cne $expectedVersion -or
        $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/aclysma/profiling" -or
        $repositoryInherited -or $licenseInherited) {
        throw "Pinned profiling 1.0.18 manifest must declare the exact MIT OR Apache-2.0 expression and repository directly without workspace inheritance."
    }
    $records.Add([pscustomobject]@{
        Projects = [string]$archive.Projects
        Package = "profiling"
        Version = $expectedVersion
        SourceRepository = $expectedRepository
        SourceCommit = $vcsCommit
        SourcePath = "profiling/Cargo.toml"
        SourceUrl = $packageResult.RawUrl
        EvidenceType = "PACKAGE_MANIFEST"
        ExpectedLicenseExpression = $expectedLicense
        DeclaredLicenseExpression = 'license = "MIT OR Apache-2.0"'
        RepositoryDeclaration = $packageRepository
        LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_OR_APACHE_2_0_AND_REPOSITORY"
        ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
        ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
        SizeBytes = $packageResult.SizeBytes
        Sha256 = $packageResult.Sha256
        RelativePath = "profiling-1.0.18-source-evidence/$safeGroup/package-source/profiling-1.0.18/Cargo.toml"
    })

    $workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
    $workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
    if ($workspaceResult.ExpectedGitBlobSha1 -cne $expectedWorkspaceManifestBlobSha1) {
        throw "Pinned profiling workspace Cargo.toml Git blob does not match the 1.0.18 release source."
    }
    $workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
    $workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"profiling"(?:\s*,|\s*$)')
    $workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
    if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
        throw "Pinned profiling 1.0.18 workspace must include the profiling member and must not supply inherited workspace package metadata."
    }
    $records.Add([pscustomobject]@{
        Projects = [string]$archive.Projects
        Package = "profiling"
        Version = $expectedVersion
        SourceRepository = $expectedRepository
        SourceCommit = $vcsCommit
        SourcePath = "Cargo.toml"
        SourceUrl = $workspaceResult.RawUrl
        EvidenceType = "WORKSPACE_MEMBERSHIP"
        ExpectedLicenseExpression = $expectedLicense
        DeclaredLicenseExpression = "No workspace.package.license field"
        RepositoryDeclaration = ""
        LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
        ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
        ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
        SizeBytes = $workspaceResult.SizeBytes
        Sha256 = $workspaceResult.Sha256
        RelativePath = "profiling-1.0.18-source-evidence/$safeGroup/workspace-source/Cargo.toml"
    })

    $mitLicenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE-MIT"
    $mitLicenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE-MIT" -Destination $mitLicenseDestination
    if ($mitLicenseResult.ExpectedGitBlobSha1 -cne $expectedMitLicenseBlobSha1) {
        throw "Pinned profiling LICENSE-MIT Git blob does not match the 1.0.18 release source."
    }
    $mitLicenseText = Get-Content -LiteralPath $mitLicenseDestination -Raw
    if ($mitLicenseText -notmatch '(?m)^MIT License\s*$' -or
        $mitLicenseText -notmatch '(?is)Permission is hereby granted, free of charge') {
        throw "Pinned profiling LICENSE-MIT does not contain the expected MIT grant."
    }
    $records.Add([pscustomobject]@{
        Projects = [string]$archive.Projects
        Package = "profiling"
        Version = $expectedVersion
        SourceRepository = $expectedRepository
        SourceCommit = $vcsCommit
        SourcePath = "LICENSE-MIT"
        SourceUrl = $mitLicenseResult.RawUrl
        EvidenceType = "LICENSE_MIT_SOURCE"
        ExpectedLicenseExpression = $expectedLicense
        DeclaredLicenseExpression = "MIT License text"
        RepositoryDeclaration = ""
        LicenseEvidenceKind = "VERSIONED_MIT_LICENSE_TEXT"
        ExpectedGitBlobSha1 = $mitLicenseResult.ExpectedGitBlobSha1
        ActualGitBlobSha1 = $mitLicenseResult.ActualGitBlobSha1
        SizeBytes = $mitLicenseResult.SizeBytes
        Sha256 = $mitLicenseResult.Sha256
        RelativePath = "profiling-1.0.18-source-evidence/$safeGroup/license-scope/LICENSE-MIT"
    })

    $apacheLicenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE-APACHE"
    $apacheLicenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE-APACHE" -Destination $apacheLicenseDestination
    if ($apacheLicenseResult.ExpectedGitBlobSha1 -cne $expectedApacheLicenseBlobSha1) {
        throw "Pinned profiling LICENSE-APACHE Git blob does not match the 1.0.18 release source."
    }
    $apacheLicenseText = Get-Content -LiteralPath $apacheLicenseDestination -Raw
    if ($apacheLicenseText -notmatch '(?is)Apache License\s+Version 2\.0' -or
        $apacheLicenseText -notmatch '(?is)http://www\.apache\.org/licenses/LICENSE-2\.0') {
        throw "Pinned profiling LICENSE-APACHE does not identify Apache License 2.0."
    }
    $records.Add([pscustomobject]@{
        Projects = [string]$archive.Projects
        Package = "profiling"
        Version = $expectedVersion
        SourceRepository = $expectedRepository
        SourceCommit = $vcsCommit
        SourcePath = "LICENSE-APACHE"
        SourceUrl = $apacheLicenseResult.RawUrl
        EvidenceType = "LICENSE_APACHE_SOURCE"
        ExpectedLicenseExpression = $expectedLicense
        DeclaredLicenseExpression = "Apache License 2.0 text"
        RepositoryDeclaration = ""
        LicenseEvidenceKind = "VERSIONED_APACHE_2_0_LICENSE_TEXT"
        ExpectedGitBlobSha1 = $apacheLicenseResult.ExpectedGitBlobSha1
        ActualGitBlobSha1 = $apacheLicenseResult.ActualGitBlobSha1
        SizeBytes = $apacheLicenseResult.SizeBytes
        Sha256 = $apacheLicenseResult.Sha256
        RelativePath = "profiling-1.0.18-source-evidence/$safeGroup/license-scope/LICENSE-APACHE"
    })

    if ($records.Count -ne 4 -or
        @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
        @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
        @($records | Where-Object EvidenceType -eq "LICENSE_MIT_SOURCE").Count -ne 1 -or
        @($records | Where-Object EvidenceType -eq "LICENSE_APACHE_SOURCE").Count -ne 1) {
        throw "Expected one package manifest, one workspace membership manifest, one MIT license source and one Apache license source."
    }

    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    $recordsPath = Join-Path $OutputDirectory "profiling-1.0.18-upstream-source-evidence.csv"
    $manifestPath = Join-Path $OutputDirectory "profiling-1.0.18-upstream-source-sha256.csv"
    $summaryPath = Join-Path $OutputDirectory "profiling-1.0.18-upstream-source-summary.md"
    $records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
    $manifestRows = New-Object System.Collections.Generic.List[object]
    foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
        $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
        $manifestRows.Add([pscustomobject]@{
            RelativePath = $relative
            SizeBytes = [int64]$file.Length
            Sha256 = Get-Sha256 -Path $file.FullName
        })
    }
    $manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
    $verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
    if ($verifiedBlobCount -ne 4) { throw "One or more profiling 1.0.18 source files failed Git blob identity verification." }
    $summary = @(
        "# P0.56 profiling 1.0.18 Pinned Source Evidence",
        "",
        "- Package manifests: 1",
        "- Workspace membership manifests: 1",
        "- License scope sources: 2",
        "- Archive-derived immutable commit: $vcsCommit",
        "- Source path in repository: $vcsPath",
        "- Package license declaration: MIT OR Apache-2.0 (explicit in the package manifest)",
        "- Package repository declaration: $packageRepository (explicit in the package manifest)",
        "- Workspace package license inheritance: none",
        "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
        "- SHA-256/size manifest entries: $($manifestRows.Count)",
        "",
        "The version-pinned LICENSE-MIT and LICENSE-APACHE files were captured separately. The full MIT OR Apache-2.0 expression is preserved, and no option is selected. This source capture does not approve redistribution. The P0.17 slint-tokio profiling 1.0.18 record remains OPEN."
    )
    Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
    Write-Host "[PASS] Captured profiling 1.0.18 package manifest at the archive-derived immutable commit."
    Write-Host "[PASS] Verified the full MIT OR Apache-2.0 package expression and repository metadata are direct, not workspace-inherited."
    Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
    Write-Host "[PASS] Captured MIT and Apache License 2.0 source files separately."
    Write-Host "[PASS] Verified all four source files against Git blob SHA-1, byte size and SHA-256."
    Write-Host "[PASS] The P0.17 slint-tokio profiling 1.0.18 record remains OPEN."
}
finally {
    if (Test-Path -LiteralPath $script:GitObjectDirectory) {
        Remove-Item -LiteralPath $script:GitObjectDirectory -Recurse -Force
    }
}

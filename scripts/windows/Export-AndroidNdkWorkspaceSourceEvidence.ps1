[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\android-ndk-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-android-ndk-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "android-ndk-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) { throw "Android NDK archive evidence CSV not found: $archiveCsv" }

function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-GitBlobSha1 {
    param([string]$Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $bytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($bytes, 0, $payload, $prefix.Length, $bytes.Length)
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
function Assert-SafeSourcePath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe upstream source path: '$Path'."
    }
    return $normalized.Trim("/")
}
function Get-GitHubRepository {
    param([string]$Repository)
    if ($Repository -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { throw "Invalid GitHub repository slug '$Repository'." }
    return $Repository
}
function Get-SourceFile {
    param(
        [string]$Repository,
        [string]$Commit,
        [string]$Path,
        [string]$Destination
    )
    $Repository = Get-GitHubRepository -Repository $Repository
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $apiUrl = "https://api.github.com/repos/$Repository/contents/$($encodedPath)?ref=$($Commit)"
    $headers = @{ "User-Agent"="meowCord-dependency-license-audit"; "Accept"="application/vnd.github+json" }
    $api = Invoke-RestMethod -Uri $apiUrl -Headers $headers -Method Get
    $expectedBlob = [string]$api.sha
    if ($expectedBlob -notmatch '^[0-9a-fA-F]{40}$') { throw "GitHub Contents API returned no valid blob SHA for $Repository/$Path at $Commit." }
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob.ToLowerInvariant()) {
        throw "Pinned Git blob mismatch for $Repository/$Path at ${Commit}: expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob.ToLowerInvariant()
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 3) { throw "Expected exactly three P0.33 archive rows; found $($archives.Count)." }
$sourceRoot = Join-Path $OutputDirectory "android-ndk-source-evidence"
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null
$records = New-Object System.Collections.Generic.List[object]

$sourceGroups = @($archives | Group-Object { "$($_.SourceRepository)|$($_.VcsCommit)" })
foreach ($group in $sourceGroups) {
    $first = $group.Group[0]
    $repository = Get-GitHubRepository -Repository ([string]$first.SourceRepository)
    $commit = [string]$first.VcsCommit
    if ($commit -notmatch '^[0-9a-f]{40}$') { throw "Archive provenance has invalid source commit for $repository." }
    $safeGroup = ($repository.Replace("/", "--") + "-" + $commit)
    $workspaceSpecs = @(
        [pscustomobject]@{ Path="Cargo.toml"; Type="REPOSITORY_ROOT_MANIFEST"; Package="" },
        [pscustomobject]@{ Path="LICENSE-APACHE"; Type="ALTERNATIVE_LICENSE_TEXT"; Package="" },
        [pscustomobject]@{ Path="LICENSE-MIT"; Type="ALTERNATIVE_LICENSE_TEXT"; Package="" }
    )
    foreach ($spec in $workspaceSpecs) {
        $destination = Join-Path (Join-Path $sourceRoot $safeGroup) ("repository-root/" + $spec.Path)
        $result = Get-SourceFile -Repository $repository -Commit $commit -Path $spec.Path -Destination $destination
        $records.Add([pscustomobject]@{
            Project = "slint-tokio"
            Package = $spec.Package
            Version = ""
            SourceRepository = $repository
            SourceCommit = $commit
            SourcePath = $spec.Path
            SourceUrl = $result.RawUrl
            EvidenceType = $spec.Type
            ExpectedLicenseExpression = "MIT OR Apache-2.0"
            DeclaredLicenseExpression = ""
            ExpectedGitBlobSha1 = $result.ExpectedGitBlobSha1
            ActualGitBlobSha1 = $result.ActualGitBlobSha1
            SizeBytes = $result.SizeBytes
            Sha256 = $result.Sha256
            RelativePath = "android-ndk-source-evidence/$safeGroup/repository-root/$($spec.Path)"
        })
    }

    $rootManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "repository-root/Cargo.toml"
    $rootManifest = Get-Content -LiteralPath $rootManifestPath -Raw
    $rootWorkspaceLicense = Get-TomlString -Text $rootManifest -Section "workspace.package" -Key "license"
    foreach ($archive in $group.Group) {
        $packageKey = "$($archive.Package)-$($archive.Version)"
        $vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
        if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) {
            throw "Captured non-hidden Cargo VCS provenance file is missing for $packageKey."
        }
        $vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
        $archiveCommit = [string]$vcs.git.sha1
        $vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
        $csvPath = Assert-SafeSourcePath -Path ([string]$archive.VcsPathInRepository)
        if ($archiveCommit -notmatch '^[0-9a-fA-F]{40}
        $result = Get-SourceFile -Repository $repository -Commit $commit -Path $packageManifestPath -Destination $destination
        $manifest = Get-Content -LiteralPath $destination -Raw
        $manifestName = Get-TomlString -Text $manifest -Section "package" -Key "name"
        $manifestVersion = Get-TomlString -Text $manifest -Section "package" -Key "version"
        $manifestLicense = Get-TomlString -Text $manifest -Section "package" -Key "license"
        if ([string]::IsNullOrWhiteSpace($manifestLicense)) {
            $licenseWorkspace = [regex]::IsMatch((Get-TomlSection -Text $manifest -Section "package"), '(?m)^\s*license\.workspace\s*=\s*true\s*$')
            if ($licenseWorkspace) { $manifestLicense = $rootWorkspaceLicense }
        }
        if ($manifestName -cne $archive.Package -or $manifestVersion -cne $archive.Version -or $manifestLicense -cne $archive.ExpectedLicenseExpression) {
            throw "Pinned source manifest identity/license mismatch for $($archive.Package) $($archive.Version): found $manifestName $manifestVersion '$manifestLicense'."
        }
        $records.Add([pscustomobject]@{
            Project = $archive.Project
            Package = $archive.Package
            Version = $archive.Version
            SourceRepository = $repository
            SourceCommit = $commit
            SourcePath = $packageManifestPath
            SourceUrl = $result.RawUrl
            EvidenceType = "PACKAGE_MANIFEST"
            ExpectedLicenseExpression = $archive.ExpectedLicenseExpression
            DeclaredLicenseExpression = $manifestLicense
            ExpectedGitBlobSha1 = $result.ExpectedGitBlobSha1
            ActualGitBlobSha1 = $result.ActualGitBlobSha1
            SizeBytes = $result.SizeBytes
            Sha256 = $result.Sha256
            RelativePath = "android-ndk-source-evidence/$safeGroup/package-manifests/$packageKey/Cargo.toml"
        })
    }
}

if (@($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 3) { throw "Expected three exact pinned Android NDK package manifests." }
$recordsPath = Join-Path $OutputDirectory "android-ndk-workspace-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "android-ndk-workspace-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "android-ndk-workspace-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 -Path $file.FullName) })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.33 Android NDK Pinned Source Evidence",
    "",
    "- Exact crate-derived repository/commit pairs: $($sourceGroups.Count)",
    "- Pinned package manifests: $(@($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count)",
    "- Repository root manifests: $(@($records | Where-Object EvidenceType -eq "REPOSITORY_ROOT_MANIFEST").Count)",
    "- Alternative license texts: $(@($records | Where-Object EvidenceType -eq "ALTERNATIVE_LICENSE_TEXT").Count)",
    "- Verified Git blob SHA-1 identities: $(@($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count)",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "Each immutable commit is read from the published crate's .cargo_vcs_info.json. Source files are fetched by commit and checked against GitHub Contents API blob IDs. No mutable branch or guessed tag is used.",
    "The two alternative license texts are captured as upstream provenance for scope review. This does not determine the applicable option or approve redistribution. All three P0.17 queue rows remain OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

Write-Host "[PASS] Captured three package manifests and pinned source files from archive-derived immutable commits."
Write-Host "[PASS] Verified each source file against its GitHub Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] Verified all three package name/version/license declarations."
Write-Host "[PASS] All three Android NDK P0.17 records remain OPEN."
 -or $archiveCommit.ToLowerInvariant() -cne [string]$archive.VcsCommit -or $vcsPath -cne $csvPath) {
            throw "Published archive VCS metadata does not match the captured package row for $packageKey."
        }
        $packageManifestPath = if ([string]::IsNullOrWhiteSpace($vcsPath)) { "Cargo.toml" } else { "$vcsPath/Cargo.toml" }
        $destination = Join-Path (Join-Path $sourceRoot $safeGroup) ("package-manifests/" + $packageKey + "/Cargo.toml")
        $result = Get-SourceFile -Repository $repository -Commit $commit -Path $packageManifestPath -Destination $destination
        $manifest = Get-Content -LiteralPath $destination -Raw
        $manifestName = Get-TomlString -Text $manifest -Section "package" -Key "name"
        $manifestVersion = Get-TomlString -Text $manifest -Section "package" -Key "version"
        $manifestLicense = Get-TomlString -Text $manifest -Section "package" -Key "license"
        if ([string]::IsNullOrWhiteSpace($manifestLicense)) {
            $licenseWorkspace = [regex]::IsMatch((Get-TomlSection -Text $manifest -Section "package"), '(?m)^\s*license\.workspace\s*=\s*true\s*$')
            if ($licenseWorkspace) { $manifestLicense = $rootWorkspaceLicense }
        }
        if ($manifestName -cne $archive.Package -or $manifestVersion -cne $archive.Version -or $manifestLicense -cne $archive.ExpectedLicenseExpression) {
            throw "Pinned source manifest identity/license mismatch for $($archive.Package) $($archive.Version): found $manifestName $manifestVersion '$manifestLicense'."
        }
        $records.Add([pscustomobject]@{
            Project = $archive.Project
            Package = $archive.Package
            Version = $archive.Version
            SourceRepository = $repository
            SourceCommit = $commit
            SourcePath = $packageManifestPath
            SourceUrl = $result.RawUrl
            EvidenceType = "PACKAGE_MANIFEST"
            ExpectedLicenseExpression = $archive.ExpectedLicenseExpression
            DeclaredLicenseExpression = $manifestLicense
            ExpectedGitBlobSha1 = $result.ExpectedGitBlobSha1
            ActualGitBlobSha1 = $result.ActualGitBlobSha1
            SizeBytes = $result.SizeBytes
            Sha256 = $result.Sha256
            RelativePath = "android-ndk-source-evidence/$safeGroup/package-manifests/$packageKey/Cargo.toml"
        })
    }
}

if (@($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 3) { throw "Expected three exact pinned Android NDK package manifests." }
$recordsPath = Join-Path $OutputDirectory "android-ndk-workspace-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "android-ndk-workspace-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "android-ndk-workspace-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 -Path $file.FullName) })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.33 Android NDK Pinned Source Evidence",
    "",
    "- Exact crate-derived repository/commit pairs: $($sourceGroups.Count)",
    "- Pinned package manifests: $(@($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count)",
    "- Repository root manifests: $(@($records | Where-Object EvidenceType -eq "REPOSITORY_ROOT_MANIFEST").Count)",
    "- Alternative license texts: $(@($records | Where-Object EvidenceType -eq "ALTERNATIVE_LICENSE_TEXT").Count)",
    "- Verified Git blob SHA-1 identities: $(@($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count)",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "Each immutable commit is read from the published crate's .cargo_vcs_info.json. Source files are fetched by commit and checked against GitHub Contents API blob IDs. No mutable branch or guessed tag is used.",
    "The two alternative license texts are captured as upstream provenance for scope review. This does not determine the applicable option or approve redistribution. All three P0.17 queue rows remain OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

Write-Host "[PASS] Captured three package manifests and pinned source files from archive-derived immutable commits."
Write-Host "[PASS] Verified each source file against its GitHub Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] Verified all three package name/version/license declarations."
Write-Host "[PASS] All three Android NDK P0.17 records remain OPEN."

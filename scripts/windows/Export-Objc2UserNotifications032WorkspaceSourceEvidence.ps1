[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\objc2-user-notifications-0.3.2-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-objc2-user-notifications-0.3.2-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$expectedRepository = "madsmtm/objc2"
$expectedLicense = "Zlib OR Apache-2.0 OR MIT"
$expectedWorkspaceLicense = "Zlib OR Apache-2.0 OR MIT"
$expectedVersion = "0.3.2"
$expectedChecksum = "9df9128cbbfef73cda168416ccf7f837b62737d748333bfe9ab71c245d76613e"
$expectedPackageManifestBlobSha1 = "2b511a77a5a411ed2bb57ffbad60f27c893aad7f"
$expectedWorkspaceManifestBlobSha1 = "2ebd2c878fc38565ec58ee7593352319344d3c37"
$expectedLicenseBlobSha1 = "540ae4c81adb5f64a9f61e222b688880da24300e"
$expectedCommit = "7b1abfd750a2cacaea71d6a56ecfb83cb7de560b"
$expectedPath = "framework-crates/objc2-user-notifications"
$expectedLicenseFileDefault = "LICENSE.md"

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
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe upstream source path: '$Path'."
    }
    return $normalized.Trim("/")
}
function Get-SourceFile {
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -cne $expectedCommit) { throw "Unexpected objc2 upstream source commit: '$Commit'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    return Get-PinnedGitSourceFile -Repository $Repository -Commit $Commit -Path $Path -Destination $Destination
}
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "objc2-user-notifications-0.3.2-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) {
    throw "objc2-user-notifications 0.3.2 archive evidence CSV not found: $archiveCsv"
}
$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-user-notifications 0.3.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-user-notifications" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "livekit-windows" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-user-notifications 0.3.2 archive row does not match the single-project P0.17 scope."
}
$packageKey = "objc2-user-notifications-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne $archive.VcsPathInRepository) {
    throw "objc2-user-notifications 0.3.2 archive VCS provenance does not match the pinned release commit/path."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-user-notifications-0.3.2-source-evidence"
$safeGroup = "objc2-user-notifications-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-user-notifications-0.3.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-user-notifications/Cargo.toml" -Destination $packageManifestPath
if ($packageResult.ExpectedGitBlobSha1 -cne $expectedPackageManifestBlobSha1) { throw "Pinned objc2-user-notifications package manifest Git blob changed." }
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$packageLicenseFile = Get-TomlString -Text $packageText -Section "package" -Key "license-file"
$versionInherited = [regex]::IsMatch($packageText, '(?m)^\s*version\.workspace\s*=\s*true\s*(?:#.*)?$')
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseFileInherited = [regex]::IsMatch($packageText, '(?m)^\s*license-file\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-user-notifications" -or -not $versionInherited -or -not $repositoryInherited -or
    -not $licenseInherited -or -not [string]::IsNullOrWhiteSpace($packageVersion) -or
    -not [string]::IsNullOrWhiteSpace($packageRepository) -or -not [string]::IsNullOrWhiteSpace($packageLicense) -or
    $licenseFileInherited -or -not [string]::IsNullOrWhiteSpace($packageLicenseFile)) {
    throw "Pinned objc2-user-notifications 0.3.2 manifest must inherit version, repository and workspace SPDX license, without inheriting license-file."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-user-notifications"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-user-notifications/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "license.workspace = true; version.workspace = true; repository.workspace = true"
    RepositoryDeclaration = "workspace inherited"
    WorkspaceVersion = ""
    LicenseFileInheritedByPackage = "False"
    WorkspaceLicenseFileDefault = ""
    WorkspaceLicenseFileInheritedByPackage = "False"
    LicenseEvidenceKind = "PACKAGE_INHERITS_WORKSPACE_TRIO_LICENSE"
    FutureContributionsLicenseComment = ""
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-user-notifications-0.3.2-source-evidence/$safeGroup/package-source/objc2-user-notifications-0.3.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
if ($workspaceResult.ExpectedGitBlobSha1 -cne $expectedWorkspaceManifestBlobSha1) { throw "Pinned objc2 workspace manifest Git blob changed." }
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
$workspaceVersion = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "version"
$workspaceRepository = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "repository"
$workspaceLicense = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "license"
$workspaceLicenseFile = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "license-file"
if (-not $workspaceMembers -or [string]::IsNullOrWhiteSpace($workspacePackageSection) -or
    $workspaceVersion -cne $expectedVersion -or $workspaceRepository -cne "https://github.com/madsmtm/objc2" -or
    $workspaceLicense -cne $expectedWorkspaceLicense -or $workspaceLicenseFile -cne $expectedLicenseFileDefault) {
    throw "Pinned objc2-user-notifications 0.3.2 workspace membership or package defaults mismatch."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-user-notifications"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_LICENSE_SCOPE"
    ExpectedLicenseExpression = $expectedWorkspaceLicense
    DeclaredLicenseExpression = $workspaceLicense
    RepositoryDeclaration = $workspaceRepository
    WorkspaceVersion = $workspaceVersion
    WorkspaceLicenseFileDefault = $workspaceLicenseFile
    WorkspaceLicenseFileInheritedByPackage = "False"
    LicenseEvidenceKind = "WORKSPACE_TRIO_LICENSE_INHERITED_BY_PACKAGE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-user-notifications-0.3.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.md"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.md" -Destination $licenseDestination
if ($licenseResult.ExpectedGitBlobSha1 -cne $expectedLicenseBlobSha1) { throw "Pinned objc2 root LICENSE.md Git blob changed." }
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?im)^- All other crates are trio-licensed under the \[Zlib\], \[Apache-2\.0\] or \[MIT\]' -or
    $licenseText -notmatch '(?is)unclear whether distributing derived works') {
    throw "Pinned objc2-user-notifications 0.3.2 LICENSE.md must preserve the all-other-crates trio license and Apple SDK/Xcode caveat."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-user-notifications"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.md"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "Root LICENSE.md places objc2-user-notifications in the all-other-crates Zlib OR Apache-2.0 OR MIT group"
    RepositoryDeclaration = ""
    WorkspaceVersion = ""
    LicenseFileInheritedByPackage = "False"
    WorkspaceLicenseFileDefault = ""
    WorkspaceLicenseFileInheritedByPackage = "False"
    LicenseEvidenceKind = "VERSIONED_USER_NOTIFICATIONS_TRIO_SCOPE_AND_XCODE_CAVEAT"
    FutureContributionsLicenseComment = "Zlib OR Apache-2.0 OR MIT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-user-notifications-0.3.2-source-evidence/$safeGroup/license-scope/LICENSE.md"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_LICENSE_SCOPE").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace license-scope manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-user-notifications-0.3.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-user-notifications-0.3.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-user-notifications-0.3.2-upstream-source-summary.md"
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
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-user-notifications 0.3.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.68 objc2-user-notifications 0.3.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace license-scope manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license, version and repository are inherited from the workspace",
    "- Package repository declaration: workspace-inherited https://github.com/madsmtm/objc2",
    "- Package inherits version 0.3.2, repository and the Zlib OR Apache-2.0 OR MIT SPDX license from the workspace. The workspace LICENSE.md default is not inherited as package license-file metadata.",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.md places objc2-user-notifications in the all-other-crates Zlib OR Apache-2.0 OR MIT group and preserves the Apple SDK/Xcode caveat. This source capture does not establish the full scope of generated/native materials or approve redistribution. The livekit-windows P0.17 objc2-user-notifications 0.3.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-user-notifications 0.3.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified inherited package version, repository and workspace trio SPDX license."
Write-Host "[PASS] Verified the root workspace trio-license default and separate, non-inherited license-file default."
Write-Host "[PASS] Captured LICENSE.md's all-other-crates trio classification and Apple SDK/Xcode caveat."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The livekit-windows P0.17 objc2-user-notifications 0.3.2 record remains OPEN."

Clear-PinnedGitSourceStores

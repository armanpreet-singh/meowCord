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
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\drm-fourcc-2.2.0-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-drm-fourcc-2.2.0-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$expectedRepository = "dzfranklin/drm-fourcc-rs"
$expectedCommit = "7b9f80060ffd4b35cd236437e65a17fb517d163c"
$expectedCargoLockChecksum = "0aafbcdb8afc29c1a7ee5fbe53b5d62f4565b35a042a662ca9fecd0b54dae6f4"
$expectedPackageBlob = "19673bcf72542828104d46d585929ae428798768"
$expectedReadmeBlob = "d679abcc4dd7d6cc62f13bc9f0335afec78a1aa8"
$expectedVersion = "2.2.0"
$expectedLicense = "MIT"
$licenseTextProbePaths = @("LICENSE", "LICENSE-MIT", "LICENSE.txt", "COPYING", "COPYRIGHT", "NOTICE", "UNLICENSE")

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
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
    $match = [regex]::Match($body, "(?m)^\s*$escapedKey\s*=\s*""(?<value>[^""]*)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}
function Assert-SafeRelativePath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or $normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe pinned drm-fourcc source path '$Path'."
    }
    return $normalized
}
function Get-DrmFourccSourceFile {
    param([string]$Path, [string]$Destination)
    $Path = Assert-SafeRelativePath -Path $Path
    return Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path $Path -Destination $Destination
}

$archiveCsv = Join-Path $ArchiveEvidenceDirectory "drm-fourcc-2.2.0-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) {
    throw "drm-fourcc 2.2.0 archive evidence CSV is missing: $archiveCsv"
}
$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one drm-fourcc 2.2.0 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "drm-fourcc" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedCargoLockChecksum -or
    $archive.ArchiveSha256 -cne $expectedCargoLockChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or
    -not [string]::IsNullOrEmpty([string]$archive.NormalizedManifestLicenseFile) -or
    $archive.SourceRepository -cne $expectedRepository -or
    $archive.VcsCommit -cne $expectedCommit -or
    -not [string]::IsNullOrEmpty([string]$archive.VcsPathInRepository) -or
    $archive.NativeBuildSignal -cne "YES_P0_17_SIGNAL_RECORDED") {
    throw "drm-fourcc 2.2.0 archive row does not match the Slint lockfile, checksum, MIT metadata, source repository or root VCS scope."
}
$vcsPath = Join-Path (Join-Path $ArchiveEvidenceDirectory "package-evidence") "drm-fourcc-2.2.0\vcs-provenance\cargo-vcs-info.json"
if (-not (Test-Path -LiteralPath $vcsPath -PathType Leaf)) { throw "drm-fourcc Cargo VCS provenance is missing." }
$vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
$vcsPathProperty = $vcs.PSObject.Properties["path_in_vcs"]
$vcsPathValue = if ($null -ne $vcsPathProperty) { [string]$vcsPathProperty.Value } else { "" }
if (([string]$vcs.git.sha1).ToLowerInvariant() -cne $expectedCommit -or
    -not [string]::IsNullOrEmpty($vcsPathValue)) {
    throw "drm-fourcc Cargo VCS metadata does not identify the pinned root release commit."
}

$sourceRoot = Join-Path $OutputDirectory "drm-fourcc-2.2.0-source-evidence"
$group = "drm-fourcc-dzfranklin-drm-fourcc-rs-$expectedCommit"
$records = New-Object System.Collections.Generic.List[object]

$manifestPath = Join-Path (Join-Path $sourceRoot $group) "package-source\Cargo.toml"
$manifestResult = Get-DrmFourccSourceFile -Path "Cargo.toml" -Destination $manifestPath
if ($manifestResult.ExpectedGitBlobSha1 -cne $expectedPackageBlob) { throw "drm-fourcc Cargo.toml Git blob changed." }
$manifestText = Get-Content -LiteralPath $manifestPath -Raw
$name = Get-TomlString -Text $manifestText -Section "package" -Key "name"
$version = Get-TomlString -Text $manifestText -Section "package" -Key "version"
$license = Get-TomlString -Text $manifestText -Section "package" -Key "license"
$repository = Get-TomlString -Text $manifestText -Section "package" -Key "repository"
$licenseFile = Get-TomlString -Text $manifestText -Section "package" -Key "license-file"
$readme = Get-TomlString -Text $manifestText -Section "package" -Key "readme"
$resolvedReadme = if ([string]::IsNullOrWhiteSpace($readme)) { "README.md" } else { $readme }
$readmeFieldExplicit = -not [string]::IsNullOrWhiteSpace($readme)
if ($name -cne "drm-fourcc" -or $version -cne $expectedVersion -or $license -cne $expectedLicense -or
    $repository -cne "https://github.com/danielzfranklin/drm-fourcc-rs" -or
    $resolvedReadme -cne "README.md" -or -not [string]::IsNullOrEmpty($licenseFile)) {
    throw ("Pinned drm-fourcc Cargo.toml metadata mismatch. Parsed name='{0}', version='{1}', license='{2}', repository='{3}', readme='{4}', resolvedReadme='{5}', license-file='{6}'. Expected name='drm-fourcc', version='{7}', license='MIT', repository='https://github.com/danielzfranklin/drm-fourcc-rs', resolvedReadme='README.md', license-file=''.") -f $name, $version, $license, $repository, $readme, $resolvedReadme, $licenseFile, $expectedVersion
}
$records.Add([pscustomobject]@{
    Project = "slint-tokio"; Package = "drm-fourcc"; Version = $expectedVersion
    SourceRepository = $expectedRepository; SourceCommit = $expectedCommit; SourcePath = "Cargo.toml"
    SourceUrl = $manifestResult.RawUrl; EvidenceType = "PACKAGE_MANIFEST"
    DeclaredLicenseExpression = $license; ExpectedLicenseExpression = $expectedLicense
    RepositoryDeclaration = $repository; ReadmeDeclaration = $resolvedReadme; ReadmeFieldExplicit = [string]$readmeFieldExplicit; LicenseFileDeclared = "False"; BuildScriptPresent = ""; NativeFeature = ""; DefaultFeatures = ""; NativeToolchain = ""; LicenseAbsenceStatus = ""; CheckedPaths = ""
    ExpectedGitBlobSha1 = $manifestResult.ExpectedGitBlobSha1; ActualGitBlobSha1 = $manifestResult.ActualGitBlobSha1
    SizeBytes = $manifestResult.SizeBytes; Sha256 = $manifestResult.Sha256
    RelativePath = "drm-fourcc-2.2.0-source-evidence/$group/package-source/Cargo.toml"
})

$readmePath = Join-Path (Join-Path $sourceRoot $group) "readme\README.md"
$readmeResult = Get-DrmFourccSourceFile -Path "README.md" -Destination $readmePath
if ($readmeResult.ExpectedGitBlobSha1 -cne $expectedReadmeBlob) { throw "drm-fourcc README Git blob changed." }
$buildScriptPath = Join-Path (Join-Path $sourceRoot $group) "build-script/build.rs"
$buildScriptResult = Get-DrmFourccSourceFile -Path "build.rs" -Destination $buildScriptPath
$expectedBuildScriptBlob = "61fce854f2fa5c7fef85c4fbf7dcf14f16e8362b"
if ($buildScriptResult.ExpectedGitBlobSha1 -cne $expectedBuildScriptBlob) { throw "drm-fourcc build.rs Git blob changed." }
$buildScriptText = Get-Content -LiteralPath $buildScriptPath -Raw
if ($buildScriptText -notmatch '(?s)#\[cfg\(not\(feature = "build_bindings"\)\)\].*?fn main\(\)' -or
    $buildScriptText -notmatch '(?s)#\[cfg\(feature = "build_bindings"\)\].*?fn main\(\).*?generate::generate\(\)' -or
    $buildScriptText -notmatch 'Command::new\("clang"\)' -or
    -not ($buildScriptText.Contains('bindgen::builder()'))) {
    throw "drm-fourcc build.rs no longer matches the pinned optional native-generation path."
}
$records.Add([pscustomobject]@{
    Project = "slint-tokio"; Package = "drm-fourcc"; Version = $expectedVersion
    SourceRepository = $expectedRepository; SourceCommit = $expectedCommit; SourcePath = "build.rs"
    SourceUrl = $buildScriptResult.RawUrl; EvidenceType = "BUILD_SCRIPT"
    DeclaredLicenseExpression = ""; ExpectedLicenseExpression = $expectedLicense
    BuildScriptPresent = "True"; NativeFeature = "build_bindings"; DefaultFeatures = "std"
    NativeToolchain = "clang and bindgen (optional feature)"
    LicenseAbsenceStatus = ""; CheckedPaths = ""
    ExpectedGitBlobSha1 = $buildScriptResult.ExpectedGitBlobSha1; ActualGitBlobSha1 = $buildScriptResult.ActualGitBlobSha1
    SizeBytes = $buildScriptResult.SizeBytes; Sha256 = $buildScriptResult.Sha256
    RelativePath = "drm-fourcc-2.2.0-source-evidence/$group/build-script/build.rs"
})

$records.Add([pscustomobject]@{
    Project = "slint-tokio"; Package = "drm-fourcc"; Version = $expectedVersion
    SourceRepository = $expectedRepository; SourceCommit = $expectedCommit; SourcePath = "README.md"
    SourceUrl = $readmeResult.RawUrl; EvidenceType = "README_CONTEXT"
    DeclaredLicenseExpression = ""; ExpectedLicenseExpression = $expectedLicense
    BuildScriptPresent = ""; NativeFeature = ""; DefaultFeatures = ""; NativeToolchain = ""
    LicenseAbsenceStatus = ""; CheckedPaths = ""
    ExpectedGitBlobSha1 = $readmeResult.ExpectedGitBlobSha1; ActualGitBlobSha1 = $readmeResult.ActualGitBlobSha1
    SizeBytes = $readmeResult.SizeBytes; Sha256 = $readmeResult.Sha256
    RelativePath = "drm-fourcc-2.2.0-source-evidence/$group/readme/README.md"
})

$foundLicensePaths = New-Object System.Collections.Generic.List[string]
$missingLicensePaths = New-Object System.Collections.Generic.List[string]
foreach ($candidatePath in $licenseTextProbePaths) {
    try {
        $blob = Get-PinnedGitBlobSha1 -Repository $expectedRepository -Commit $expectedCommit -Path $candidatePath
        if ([string]::IsNullOrWhiteSpace($blob)) {
            throw "Pinned upstream Git lookup returned an empty blob identity for $expectedRepository/$candidatePath at commit $expectedCommit."
        }
        $foundLicensePaths.Add($candidatePath)
    }
    catch {
        $errorText = [string]$_.Exception.Message
        $expectedAbsentMessage = "Pinned upstream Git tree has no regular blob for $expectedRepository/$candidatePath at commit $expectedCommit."
        if ($errorText -ceq $expectedAbsentMessage) {
            $missingLicensePaths.Add($candidatePath)
            continue
        }
        throw "Unable to verify pinned upstream license path '$candidatePath'; refusing to classify a lookup failure as absence. $errorText"
    }
}
if ($foundLicensePaths.Count -gt 0) {
    throw "The pinned upstream release contains a license/notice path not expected by the absence evidence: $($foundLicensePaths -join ', ')."
}
if ($missingLicensePaths.Count -ne $licenseTextProbePaths.Count) {
    throw "The pinned upstream license/notice probe did not confirm every expected path as absent."
}
$records.Add([pscustomobject]@{
    Project = "slint-tokio"; Package = "drm-fourcc"; Version = $expectedVersion
    SourceRepository = $expectedRepository; SourceCommit = $expectedCommit
    SourcePath = [string]::Join(";", [string[]]$licenseTextProbePaths)
    SourceUrl = "https://github.com/$expectedRepository/tree/$expectedCommit"
    EvidenceType = "REPOSITORY_LICENSE_TEXT_ABSENT"
    DeclaredLicenseExpression = $expectedLicense; ExpectedLicenseExpression = $expectedLicense
    LicenseAbsenceStatus = "ALL_PROBED_PATHS_ABSENT"
    CheckedPaths = [string]::Join(";", [string[]]$missingLicensePaths.ToArray())
    BuildScriptPresent = ""; NativeFeature = ""; DefaultFeatures = ""; NativeToolchain = ""
    ExpectedGitBlobSha1 = ""; ActualGitBlobSha1 = ""; SizeBytes = 0; Sha256 = ""
    RelativePath = ""
})

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "drm-fourcc-2.2.0-source-evidence.csv"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestOutputPath = Join-Path $OutputDirectory "drm-fourcc-2.2.0-source-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $sourceRoot -File -Recurse | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 -Path $file.FullName })
}
$manifestRows.Add([pscustomobject]@{ RelativePath = "drm-fourcc-2.2.0-source-evidence.csv"; SizeBytes = [int64](Get-Item -LiteralPath $recordsPath).Length; Sha256 = Get-Sha256 -Path $recordsPath })
$manifestRows | Export-Csv -LiteralPath $manifestOutputPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Verified the drm-fourcc 2.2.0 manifest, README and build.rs against the pinned upstream release commit."
Write-Host "[PASS] Verified the package declares MIT directly and does not declare a separate license-file."
Write-Host "[PASS] Probed the pinned upstream tree for repository license/notice text; no known license-text path exists."
Write-Host "[PASS] The missing upstream license text remains an evidence gap, not a license clearance."
Clear-PinnedGitSourceStores
exit 0

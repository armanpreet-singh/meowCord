[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-ForeignTypes050SourceEvidence.ps1"
$git = Get-Command git.exe -ErrorAction SilentlyContinue
if ($null -eq $git) { $git = Get-Command git -ErrorAction SilentlyContinue }
if ($null -eq $git) { throw "Git is required for foreign-types source crosswalk fixtures." }

function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-SourceFixture([string]$Root) {
    New-Item -ItemType Directory -Path $Root -Force | Out-Null
    & $git.Source -C $Root init | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize local foreign-types source fixture repository." }
    & $git.Source -C $Root config core.autocrlf false
    if ($LASTEXITCODE -ne 0) { throw "Could not disable Git line-ending conversion for foreign-types fixture." }
    & $git.Source -C $Root config user.email "fixture@example.invalid"
    & $git.Source -C $Root config user.name "foreign-types fixture"

    Write-Utf8 (Join-Path $Root "Cargo.toml") @"
[workspace]
members = ["foreign-types"]
resolver = "2"
"@
    Write-Utf8 (Join-Path $Root "LICENSE-APACHE") "Workspace Apache license fixture."
    Write-Utf8 (Join-Path $Root "LICENSE-MIT") "Workspace MIT license fixture."

    $packageRoot = Join-Path $Root "foreign-types"
    New-Item -ItemType Directory -Path (Join-Path $packageRoot "src") -Force | Out-Null
    $manifest = @(
        "[package]",
        'name = "foreign-types"',
        'version = "0.5.0"',
        'repository = "https://github.com/sfackler/foreign-types"',
        'license = "MIT/Apache-2.0"',
        "",
        "[features]",
        'default = ["std"]',
        'std = []',
        "",
        "[dependencies]",
        'foreign-types-macros = { version = "0.2", path = "../foreign-types-macros" }',
        'foreign-types-shared = { version = "0.3", path = "../foreign-types-shared" }'
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $packageRoot "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $packageRoot "LICENSE-APACHE") "Apache license fixture candidate."
    Write-Utf8 (Join-Path $packageRoot "LICENSE-MIT") "MIT license fixture candidate."
    Write-Utf8 (Join-Path $packageRoot "README.md") "# foreign-types fixture"
    Write-Utf8 (Join-Path $packageRoot "src\lib.rs") "pub fn fixture() {}"
    & $git.Source -C $Root add .
    if ($LASTEXITCODE -ne 0) { throw "Could not add local foreign-types source fixture files." }
    # Model the upstream workspace's package-local license symlinks in the Git tree.
    # Keep the working-tree files materialized so the offline archive fixture can copy
    # the same bytes that Cargo publishes after dereferencing those links.
    foreach ($licenseName in @("LICENSE-APACHE","LICENSE-MIT")) {
        $linkTargetFile = Join-Path $Root ("symlink-target-" + $licenseName + ".txt")
        Write-Utf8 $linkTargetFile ("../" + $licenseName)
        $linkBlob = (& $git.Source -C $Root hash-object -w -- $linkTargetFile | Out-String).Trim().ToLowerInvariant()
        if ($LASTEXITCODE -ne 0 -or $linkBlob -notmatch '^[0-9a-f]{40}
    if ($LASTEXITCODE -ne 0) { throw "Could not commit local foreign-types source fixture files." }
    $commit = (& $git.Source -C $Root rev-parse HEAD | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0 -or $commit -notmatch '^[0-9a-f]{40}$') { throw "Could not resolve local foreign-types fixture commit." }
    & $git.Source -C $Root tag v0.5.0
    if ($LASTEXITCODE -ne 0) { throw "Could not tag local foreign-types fixture version." }
    return $commit
}
function New-ArchiveEvidenceFixture([string]$Root,[string]$SourceRoot,[string]$Commit,[bool]$IncludeVcs=$true,[bool]$IncludeVcsPath=$true,[string]$ExpectedPackagePath="foreign-types") {
    $archiveRoot = Join-Path $Root "archive-evidence"
    $packageRoot = Join-Path $archiveRoot "package-tree\foreign-types-0.5.0"
    New-Item -ItemType Directory -Path (Join-Path $packageRoot "src") -Force | Out-Null
    $sourcePaths = @("Cargo.toml","Cargo.toml.orig","LICENSE-APACHE","LICENSE-MIT","README.md","src/lib.rs")
    foreach ($relative in $sourcePaths) {
        $destination = Join-Path $packageRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $source = Join-Path (Join-Path $SourceRoot "foreign-types") ($sourceRelative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        Copy-Item -LiteralPath $source -Destination $destination -Force
    }
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = $Commit } }
        if ($IncludeVcsPath) { $vcs["path_in_vcs"] = $ExpectedPackagePath }
        Write-Utf8 (Join-Path $packageRoot ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $files = [System.Collections.Generic.List[object]]::new()
    foreach ($relative in $sourcePaths) {
        $path = Join-Path $packageRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $role = if ($relative -like "LICENSE-*") { "PACKAGE_LICENSE_TEXT_CANDIDATE" } else { "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT" }
        $files.Add([pscustomobject]@{Package="foreign-types";Version="0.5.0";RelativePath=$relative;Role=$role;SizeBytes=[int64](Get-Item -LiteralPath $path).Length;Sha256=(Get-Sha256 $path)})
    }
    if ($IncludeVcs) {
        $vcsMetadataFilePath = Join-Path $packageRoot ".cargo_vcs_info.json"
        $files.Add([pscustomobject]@{Package="foreign-types";Version="0.5.0";RelativePath=".cargo_vcs_info.json";Role="GENERATED_CARGO_PACKAGE_METADATA";SizeBytes=[int64](Get-Item -LiteralPath $vcsMetadataFilePath).Length;Sha256=(Get-Sha256 $vcsMetadataFilePath)})
    }
    $files | Export-Csv -LiteralPath (Join-Path $archiveRoot "foreign-types-package-files.csv") -NoTypeInformation -Encoding UTF8
    $archiveRow = [pscustomobject]@{
        Project="slint-tokio";Package="foreign-types";Version="0.5.0"
        CargoLockSha256="d737d9aa519fb7b749cbc3b962edcf310a8dd1f4b67c91c4f83975dbdd17d965"
        ArchiveChecksumMatchesCargoLock="True";LicenseExpressionOriginal="MIT/Apache-2.0"
        LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH";SourceRepository="sfackler/foreign-types"
        SourceCommit=if ($IncludeVcs) { $Commit } else { "" }
        CargoVcsMetadataPresent=$IncludeVcs.ToString()
        VcsCommit=if ($IncludeVcs) { $Commit } else { "" }
        VcsPathInRepository=if ($IncludeVcs -and $IncludeVcsPath) { $ExpectedPackagePath } else { "" }
        LicenseNoticeCandidateCount="2"
        LicenseNoticeCandidatePaths="LICENSE-APACHE;LICENSE-MIT"
    }
    @($archiveRow) | Export-Csv -LiteralPath (Join-Path $archiveRoot "foreign-types-crate-archive.csv") -NoTypeInformation -Encoding UTF8
    [pscustomobject]@{
        Project="slint-tokio";Package="foreign-types";Version="0.5.0"
        CargoLockSha256=$archiveRow.CargoLockSha256;ArchiveChecksumMatchesCargoLock="True"
    } | Export-Csv -LiteralPath (Join-Path $archiveRoot "foreign-types-lock-verification.csv") -NoTypeInformation -Encoding UTF8
    return $archiveRoot
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative foreign-types source fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-foreign-types-050-source-test-" + [guid]::NewGuid().ToString("N"))
try {
    $repoRoot = Join-Path $temp "source-repo"
    $commit = New-SourceFixture $repoRoot
    Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
    $apacheEntry = Get-PinnedGitTreeEntry -Repository "fixture/foreign-types" -Commit $commit -Path "foreign-types/LICENSE-APACHE" -GitRemoteUrl $repoRoot
    $mitEntry = Get-PinnedGitTreeEntry -Repository "fixture/foreign-types" -Commit $commit -Path "foreign-types/LICENSE-MIT" -GitRemoteUrl $repoRoot
    if ($apacheEntry.Mode -cne "120000" -or $mitEntry.Mode -cne "120000") {
        throw "Local foreign-types fixture did not preserve package license symlinks in the immutable Git tree."
    }
    $resolvedApache = Resolve-PinnedGitSymlinkTargetPath -LinkPath "foreign-types/LICENSE-APACHE" -Target "../LICENSE-APACHE"
    $resolvedMit = Resolve-PinnedGitSymlinkTargetPath -LinkPath "foreign-types/LICENSE-MIT" -Target "../LICENSE-MIT"
    if ($resolvedApache -cne "LICENSE-APACHE" -or $resolvedMit -cne "LICENSE-MIT") {
        throw "Pinned workspace license symlink target resolution produced an unexpected repository path."
    }
    $archiveRoot = New-ArchiveEvidenceFixture $temp $repoRoot $commit $true
    $output = Join-Path $temp "vcs-output"
    & $exporter -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $output -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "foreign-types Cargo VCS source identity fixture failed." }
    $identity = @(Import-Csv -LiteralPath (Join-Path $output "foreign-types-source-identity.csv"))
    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "foreign-types-source-crosswalk.csv"))
    $matched = @($crosswalk | Where-Object Result -ceq "True")
    $generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
    if ($identity.Count -ne 1 -or $identity[0].Commit -cne $commit -or
        $identity[0].IdentityBasis -cne "PUBLISHED_CARGO_VCS_METADATA" -or
        $identity[0].PackagePathInRepository -cne "foreign-types" -or
        $matched.Count -ne 5 -or $generated.Count -ne 2 -or
        @($crosswalk | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") -and $_.Result -ceq "True" }).Count -ne 2) {
        throw "foreign-types VCS-based source crosswalk did not preserve the workspace package path, full fixture source and both license candidates."
    }

    # Published Cargo VCS metadata can contain the exact commit while omitting
    # the optional path_in_vcs field. Resolve only to the known workspace member,
    # then require the complete package-file crosswalk.
    $pathlessArchive = New-ArchiveEvidenceFixture (Join-Path $temp "pathless-vcs-fixture") $repoRoot $commit $true $false
    $pathlessOutput = Join-Path $temp "pathless-vcs-output"
    & $exporter -ArchiveEvidenceDirectory $pathlessArchive -OutputDirectory $pathlessOutput -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "foreign-types VCS metadata without path_in_vcs fixture failed." }
    $pathlessIdentity = @(Import-Csv -LiteralPath (Join-Path $pathlessOutput "foreign-types-source-identity.csv"))
    $pathlessCrosswalk = @(Import-Csv -LiteralPath (Join-Path $pathlessOutput "foreign-types-source-crosswalk.csv"))
    if ($pathlessIdentity.Count -ne 1 -or
        $pathlessIdentity[0].Commit -cne $commit -or
        $pathlessIdentity[0].PackagePathInRepository -cne "foreign-types" -or
        $pathlessIdentity[0].IdentityBasis -cne "PUBLISHED_CARGO_VCS_METADATA_WITH_VERIFIED_WORKSPACE_PACKAGE_PATH" -or
        @($pathlessCrosswalk | Where-Object Result -ceq "True").Count -ne 5 -or
        @($pathlessCrosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count -ne 2 -or
        @($pathlessCrosswalk | Where-Object { $_.ArchivePath -ceq "LICENSE-APACHE" -and $_.ResolvedSourcePath -ceq "LICENSE-APACHE" -and $_.UpstreamEntryMode -ceq "120000" -and $_.SymlinkTarget -ceq "../LICENSE-APACHE" -and -not [string]::IsNullOrWhiteSpace($_.SymlinkGitBlobSha1) }).Count -ne 1 -or
        @($pathlessCrosswalk | Where-Object { $_.ArchivePath -ceq "LICENSE-MIT" -and $_.ResolvedSourcePath -ceq "LICENSE-MIT" -and $_.UpstreamEntryMode -ceq "120000" -and $_.SymlinkTarget -ceq "../LICENSE-MIT" -and -not [string]::IsNullOrWhiteSpace($_.SymlinkGitBlobSha1) }).Count -ne 1) {
        throw "foreign-types VCS metadata without path_in_vcs did not preserve and fully validate the workspace package path."
    }

    $traversalRejected = $false
    try {
        [void](Resolve-PinnedGitSymlinkTargetPath -LinkPath "foreign-types/LICENSE-APACHE" -Target "../../outside")
    }
    catch { $traversalRejected = $true }
    if (-not $traversalRejected) { throw "Pinned Git symlink resolver accepted a target that escapes the repository root." }

    $wrongPathArchive = New-ArchiveEvidenceFixture (Join-Path $temp "wrong-vcs-path-fixture") $repoRoot $commit $true $true "foreign-types-macros"
    Expect-Failure {
        & $exporter -ArchiveEvidenceDirectory $wrongPathArchive -OutputDirectory (Join-Path $temp "wrong-vcs-path-output") -GitRemoteUrl $repoRoot
    } "a conflicting non-empty Cargo VCS workspace path"

    $tagArchive = New-ArchiveEvidenceFixture (Join-Path $temp "tag-fixture") $repoRoot $commit $false
    $tagOutput = Join-Path $temp "tag-output"
    & $exporter -ArchiveEvidenceDirectory $tagArchive -OutputDirectory $tagOutput -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "foreign-types version-tag fallback fixture failed." }
    $tagIdentity = @(Import-Csv -LiteralPath (Join-Path $tagOutput "foreign-types-source-identity.csv"))
    if ($tagIdentity.Count -ne 1 -or
        $tagIdentity[0].Commit -cne $commit -or
        $tagIdentity[0].PackagePathInRepository -cne "foreign-types" -or
        $tagIdentity[0].ReleaseTag -notmatch '(^|;)v0\.5\.0($|;)' -or
        $tagIdentity[0].IdentityBasis -cne "VERSION_TAG_CANDIDATE_VALIDATED_BY_COMPLETE_PUBLISHED_FILE_CROSSWALK") {
        throw "foreign-types version-tag fallback did not record its workspace package path, exact version tag and validated commit."
    }

    $badArchive = New-ArchiveEvidenceFixture (Join-Path $temp "bad-crosswalk-fixture") $repoRoot $commit $true
    $badMember = Join-Path $badArchive "package-tree\foreign-types-0.5.0\LICENSE-MIT"
    Write-Utf8 $badMember "mutated published license bytes."
    Expect-Failure {
        & $exporter -ArchiveEvidenceDirectory $badArchive -OutputDirectory (Join-Path $temp "bad-crosswalk-output") -GitRemoteUrl $repoRoot
    } "a published license member that differs from its pinned workspace Git blob"

    Write-Host "[PASS] foreign-types source identity uses exact published Cargo VCS metadata with package path foreign-types."
    Write-Host "[PASS] VCS metadata without path_in_vcs resolves only to the verified workspace member and crosswalks every published source file."
    Write-Host "[PASS] Package license symlinks are resolved within the pinned commit, with link blobs and target paths retained separately."
    Write-Host "[PASS] A conflicting non-empty Cargo VCS package path is rejected."
    Write-Host "[PASS] Without embedded VCS metadata, exact v0.5.0 is accepted only after the full workspace-package source crosswalk."
    Write-Host "[PASS] Every fixture member and both package-local license candidates match the pinned Git tree."
    Write-Host "[PASS] Negative fixture rejects a mutated published license member."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
) { throw "Could not create the Git symlink blob for $licenseName." }
        Remove-Item -LiteralPath $linkTargetFile -Force
        & $git.Source -C $Root update-index --add --cacheinfo ("120000," + $linkBlob + ",foreign-types/" + $licenseName)
        if ($LASTEXITCODE -ne 0) { throw "Could not stage the pinned workspace symlink for $licenseName." }
    }
    & $git.Source -C $Root commit -m "foreign-types source fixture" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not commit local foreign-types source fixture files." }
    $commit = (& $git.Source -C $Root rev-parse HEAD | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0 -or $commit -notmatch '^[0-9a-f]{40}$') { throw "Could not resolve local foreign-types fixture commit." }
    & $git.Source -C $Root tag v0.5.0
    if ($LASTEXITCODE -ne 0) { throw "Could not tag local foreign-types fixture version." }
    return $commit
}
function New-ArchiveEvidenceFixture([string]$Root,[string]$SourceRoot,[string]$Commit,[bool]$IncludeVcs=$true,[bool]$IncludeVcsPath=$true,[string]$ExpectedPackagePath="foreign-types") {
    $archiveRoot = Join-Path $Root "archive-evidence"
    $packageRoot = Join-Path $archiveRoot "package-tree\foreign-types-0.5.0"
    New-Item -ItemType Directory -Path (Join-Path $packageRoot "src") -Force | Out-Null
    $sourcePaths = @("Cargo.toml","Cargo.toml.orig","LICENSE-APACHE","LICENSE-MIT","README.md","src/lib.rs")
    foreach ($relative in $sourcePaths) {
        $destination = Join-Path $packageRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $source = Join-Path (Join-Path $SourceRoot "foreign-types") ($sourceRelative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        Copy-Item -LiteralPath $source -Destination $destination -Force
    }
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = $Commit } }
        if ($IncludeVcsPath) { $vcs["path_in_vcs"] = $ExpectedPackagePath }
        Write-Utf8 (Join-Path $packageRoot ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $files = [System.Collections.Generic.List[object]]::new()
    foreach ($relative in $sourcePaths) {
        $path = Join-Path $packageRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $role = if ($relative -like "LICENSE-*") { "PACKAGE_LICENSE_TEXT_CANDIDATE" } else { "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT" }
        $files.Add([pscustomobject]@{Package="foreign-types";Version="0.5.0";RelativePath=$relative;Role=$role;SizeBytes=[int64](Get-Item -LiteralPath $path).Length;Sha256=(Get-Sha256 $path)})
    }
    if ($IncludeVcs) {
        $vcsMetadataFilePath = Join-Path $packageRoot ".cargo_vcs_info.json"
        $files.Add([pscustomobject]@{Package="foreign-types";Version="0.5.0";RelativePath=".cargo_vcs_info.json";Role="GENERATED_CARGO_PACKAGE_METADATA";SizeBytes=[int64](Get-Item -LiteralPath $vcsMetadataFilePath).Length;Sha256=(Get-Sha256 $vcsMetadataFilePath)})
    }
    $files | Export-Csv -LiteralPath (Join-Path $archiveRoot "foreign-types-package-files.csv") -NoTypeInformation -Encoding UTF8
    $archiveRow = [pscustomobject]@{
        Project="slint-tokio";Package="foreign-types";Version="0.5.0"
        CargoLockSha256="d737d9aa519fb7b749cbc3b962edcf310a8dd1f4b67c91c4f83975dbdd17d965"
        ArchiveChecksumMatchesCargoLock="True";LicenseExpressionOriginal="MIT/Apache-2.0"
        LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH";SourceRepository="sfackler/foreign-types"
        SourceCommit=if ($IncludeVcs) { $Commit } else { "" }
        CargoVcsMetadataPresent=$IncludeVcs.ToString()
        VcsCommit=if ($IncludeVcs) { $Commit } else { "" }
        VcsPathInRepository=if ($IncludeVcs -and $IncludeVcsPath) { $ExpectedPackagePath } else { "" }
        LicenseNoticeCandidateCount="2"
        LicenseNoticeCandidatePaths="LICENSE-APACHE;LICENSE-MIT"
    }
    @($archiveRow) | Export-Csv -LiteralPath (Join-Path $archiveRoot "foreign-types-crate-archive.csv") -NoTypeInformation -Encoding UTF8
    [pscustomobject]@{
        Project="slint-tokio";Package="foreign-types";Version="0.5.0"
        CargoLockSha256=$archiveRow.CargoLockSha256;ArchiveChecksumMatchesCargoLock="True"
    } | Export-Csv -LiteralPath (Join-Path $archiveRoot "foreign-types-lock-verification.csv") -NoTypeInformation -Encoding UTF8
    return $archiveRoot
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative foreign-types source fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-foreign-types-050-source-test-" + [guid]::NewGuid().ToString("N"))
try {
    $repoRoot = Join-Path $temp "source-repo"
    $commit = New-SourceFixture $repoRoot
    $archiveRoot = New-ArchiveEvidenceFixture $temp $repoRoot $commit $true
    $output = Join-Path $temp "vcs-output"
    & $exporter -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $output -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "foreign-types Cargo VCS source identity fixture failed." }
    $identity = @(Import-Csv -LiteralPath (Join-Path $output "foreign-types-source-identity.csv"))
    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "foreign-types-source-crosswalk.csv"))
    $matched = @($crosswalk | Where-Object Result -ceq "True")
    $generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
    if ($identity.Count -ne 1 -or $identity[0].Commit -cne $commit -or
        $identity[0].IdentityBasis -cne "PUBLISHED_CARGO_VCS_METADATA" -or
        $identity[0].PackagePathInRepository -cne "foreign-types" -or
        $matched.Count -ne 5 -or $generated.Count -ne 2 -or
        @($crosswalk | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") -and $_.Result -ceq "True" }).Count -ne 2) {
        throw "foreign-types VCS-based source crosswalk did not preserve the workspace package path, full fixture source and both license candidates."
    }

    # Published Cargo VCS metadata can contain the exact commit while omitting
    # the optional path_in_vcs field. Resolve only to the known workspace member,
    # then require the complete package-file crosswalk.
    $pathlessArchive = New-ArchiveEvidenceFixture (Join-Path $temp "pathless-vcs-fixture") $repoRoot $commit $true $false
    $pathlessOutput = Join-Path $temp "pathless-vcs-output"
    & $exporter -ArchiveEvidenceDirectory $pathlessArchive -OutputDirectory $pathlessOutput -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "foreign-types VCS metadata without path_in_vcs fixture failed." }
    $pathlessIdentity = @(Import-Csv -LiteralPath (Join-Path $pathlessOutput "foreign-types-source-identity.csv"))
    $pathlessCrosswalk = @(Import-Csv -LiteralPath (Join-Path $pathlessOutput "foreign-types-source-crosswalk.csv"))
    if ($pathlessIdentity.Count -ne 1 -or
        $pathlessIdentity[0].Commit -cne $commit -or
        $pathlessIdentity[0].PackagePathInRepository -cne "foreign-types" -or
        $pathlessIdentity[0].IdentityBasis -cne "PUBLISHED_CARGO_VCS_METADATA_WITH_VERIFIED_WORKSPACE_PACKAGE_PATH" -or
        @($pathlessCrosswalk | Where-Object Result -ceq "True").Count -ne 5 -or
        @($pathlessCrosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count -ne 2) {
        throw "foreign-types VCS metadata without path_in_vcs did not preserve and fully validate the workspace package path."
    }

    $wrongPathArchive = New-ArchiveEvidenceFixture (Join-Path $temp "wrong-vcs-path-fixture") $repoRoot $commit $true $true "foreign-types-macros"
    Expect-Failure {
        & $exporter -ArchiveEvidenceDirectory $wrongPathArchive -OutputDirectory (Join-Path $temp "wrong-vcs-path-output") -GitRemoteUrl $repoRoot
    } "a conflicting non-empty Cargo VCS workspace path"

    $tagArchive = New-ArchiveEvidenceFixture (Join-Path $temp "tag-fixture") $repoRoot $commit $false
    $tagOutput = Join-Path $temp "tag-output"
    & $exporter -ArchiveEvidenceDirectory $tagArchive -OutputDirectory $tagOutput -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "foreign-types version-tag fallback fixture failed." }
    $tagIdentity = @(Import-Csv -LiteralPath (Join-Path $tagOutput "foreign-types-source-identity.csv"))
    if ($tagIdentity.Count -ne 1 -or
        $tagIdentity[0].Commit -cne $commit -or
        $tagIdentity[0].PackagePathInRepository -cne "foreign-types" -or
        $tagIdentity[0].ReleaseTag -notmatch '(^|;)v0\.5\.0($|;)' -or
        $tagIdentity[0].IdentityBasis -cne "VERSION_TAG_CANDIDATE_VALIDATED_BY_COMPLETE_PUBLISHED_FILE_CROSSWALK") {
        throw "foreign-types version-tag fallback did not record its workspace package path, exact version tag and validated commit."
    }

    $badArchive = New-ArchiveEvidenceFixture (Join-Path $temp "bad-crosswalk-fixture") $repoRoot $commit $true
    $badMember = Join-Path $badArchive "package-tree\foreign-types-0.5.0\LICENSE-MIT"
    Write-Utf8 $badMember "mutated published license bytes."
    Expect-Failure {
        & $exporter -ArchiveEvidenceDirectory $badArchive -OutputDirectory (Join-Path $temp "bad-crosswalk-output") -GitRemoteUrl $repoRoot
    } "a published license member that differs from its pinned workspace Git blob"

    Write-Host "[PASS] foreign-types source identity uses exact published Cargo VCS metadata with package path foreign-types."
    Write-Host "[PASS] VCS metadata without path_in_vcs resolves only to the verified workspace member and crosswalks every published source file."
    Write-Host "[PASS] A conflicting non-empty Cargo VCS package path is rejected."
    Write-Host "[PASS] Without embedded VCS metadata, exact v0.5.0 is accepted only after the full workspace-package source crosswalk."
    Write-Host "[PASS] Every fixture member and both package-local license candidates match the pinned Git tree."
    Write-Host "[PASS] Negative fixture rejects a mutated published license member."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

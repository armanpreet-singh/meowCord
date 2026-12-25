[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-Cgl032SourceEvidence.ps1"
$git = Get-Command git.exe -ErrorAction SilentlyContinue
if ($null -eq $git) { $git = Get-Command git -ErrorAction SilentlyContinue }
if ($null -eq $git) { throw "Git is required for cgl source crosswalk fixtures." }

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
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize local cgl source fixture repository." }
    # The archive fixture is compared byte-for-byte with Git blobs. Keep the
    # exact CRLF/LF bytes written by Write-Utf8 instead of Git normalizing them.
    & $git.Source -C $Root config core.autocrlf false
    if ($LASTEXITCODE -ne 0) { throw "Could not disable Git line-ending conversion for the cgl fixture." }
    & $git.Source -C $Root config user.email "fixture@example.invalid"
    & $git.Source -C $Root config user.name "cgl fixture"
    $manifest = @(
        "[package]",
        'name = "cgl"',
        'version = "0.3.2"',
        'repository = "https://github.com/servo/cgl-rs"',
        'license = "MIT / Apache-2.0"',
        "",
        "[dependencies]",
        'libc = "0.2"'
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $Root "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $Root "COPYING") "CGL package notice fixture."
    Write-Utf8 (Join-Path $Root "LICENSE-APACHE") "Apache license fixture candidate."
    Write-Utf8 (Join-Path $Root "LICENSE-MIT") "MIT license fixture candidate."
    Write-Utf8 (Join-Path $Root "src\lib.rs") "pub fn fixture() {}"
    & $git.Source -C $Root add .
    if ($LASTEXITCODE -ne 0) { throw "Could not add local cgl source fixture files." }
    & $git.Source -C $Root commit -m "cgl source fixture" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not commit local cgl source fixture files." }
    $commit = (& $git.Source -C $Root rev-parse HEAD | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0 -or $commit -notmatch '^[0-9a-f]{40}$') { throw "Could not resolve local cgl fixture commit." }
    & $git.Source -C $Root tag v0.3.2
    if ($LASTEXITCODE -ne 0) { throw "Could not tag the local cgl fixture version." }
    return $commit
}
function New-ArchiveEvidenceFixture(
    [string]$Root,
    [string]$SourceRoot,
    [string]$Commit,
    [bool]$IncludeVcs = $true
) {
    $archiveRoot = Join-Path $Root "archive-evidence"
    $packageRoot = Join-Path $archiveRoot "package-tree\cgl-0.3.2"
    New-Item -ItemType Directory -Path (Join-Path $packageRoot "src") -Force | Out-Null
    $sourcePaths = @("Cargo.toml","Cargo.toml.orig","COPYING","LICENSE-APACHE","LICENSE-MIT","src/lib.rs")
    foreach ($relative in $sourcePaths) {
        $destination = Join-Path $packageRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $source = Join-Path $SourceRoot ($sourceRelative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        Copy-Item -LiteralPath $source -Destination $destination -Force
    }
    if ($IncludeVcs) {
        $vcs = @{ git = @{ sha1 = $Commit }; path_in_vcs = "" }
        Write-Utf8 (Join-Path $packageRoot ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    }
    $files = [System.Collections.Generic.List[object]]::new()
    foreach ($relative in $sourcePaths) {
        $path = Join-Path $packageRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $role = if ($relative -eq "COPYING") { "PACKAGE_LICENSE_AND_NOTICE_CONTEXT" } elseif ($relative -like "LICENSE-*") { "PACKAGE_LICENSE_TEXT_CANDIDATE" } else { "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT" }
        $files.Add([pscustomobject]@{Package="cgl";Version="0.3.2";RelativePath=$relative;Role=$role;SizeBytes=[int64](Get-Item -LiteralPath $path).Length;Sha256=(Get-Sha256 $path)})
    }
    if ($IncludeVcs) {
        $vcsPath = Join-Path $packageRoot ".cargo_vcs_info.json"
        $files.Add([pscustomobject]@{Package="cgl";Version="0.3.2";RelativePath=".cargo_vcs_info.json";Role="GENERATED_CARGO_PACKAGE_METADATA";SizeBytes=[int64](Get-Item -LiteralPath $vcsPath).Length;Sha256=(Get-Sha256 $vcsPath)})
    }
    $files | Export-Csv -LiteralPath (Join-Path $archiveRoot "cgl-package-files.csv") -NoTypeInformation -Encoding UTF8
    $archiveRow = [pscustomobject]@{
        Project="slint-tokio";Package="cgl";Version="0.3.2"
        CargoLockSha256="0ced0551234e87afee12411d535648dd89d2e7f34c78b753395567aff3d447ff"
        ArchiveChecksumMatchesCargoLock="True"
        LicenseExpressionOriginal="MIT / Apache-2.0"
        LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH"
        SourceRepository="servo/cgl-rs"
        SourceCommit=if ($IncludeVcs) { $Commit } else { "" }
        CargoVcsMetadataPresent=$IncludeVcs.ToString()
        VcsCommit=if ($IncludeVcs) { $Commit } else { "" }
        VcsPathInRepository=""
        LicenseNoticeCandidateCount="3"
        LicenseNoticeCandidatePaths="COPYING;LICENSE-APACHE;LICENSE-MIT"
    }
    @($archiveRow) | Export-Csv -LiteralPath (Join-Path $archiveRoot "cgl-crate-archive.csv") -NoTypeInformation -Encoding UTF8
    [pscustomobject]@{
        Project="slint-tokio";Package="cgl";Version="0.3.2"
        CargoLockSha256=$archiveRow.CargoLockSha256;ArchiveChecksumMatchesCargoLock="True"
    } | Export-Csv -LiteralPath (Join-Path $archiveRoot "cgl-lock-verification.csv") -NoTypeInformation -Encoding UTF8
    return $archiveRoot
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative cgl source fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-cgl-032-source-test-" + [guid]::NewGuid().ToString("N"))
try {
    $repoRoot = Join-Path $temp "source-repo"
    $commit = New-SourceFixture $repoRoot
    $archiveRoot = New-ArchiveEvidenceFixture $temp $repoRoot $commit $true
    $output = Join-Path $temp "vcs-output"
    & $exporter -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $output -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "cgl Cargo VCS source identity fixture failed." }
    $identity = @(Import-Csv -LiteralPath (Join-Path $output "cgl-source-identity.csv"))
    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "cgl-source-crosswalk.csv"))
    $matched = @($crosswalk | Where-Object Result -ceq "True")
    $generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
    if ($identity.Count -ne 1 -or $identity[0].Commit -cne $commit -or
        $identity[0].IdentityBasis -cne "PUBLISHED_CARGO_VCS_METADATA" -or
        $matched.Count -ne 5 -or $generated.Count -ne 2 -or
        @($crosswalk | Where-Object { $_.ArchivePath -in @("COPYING","LICENSE-APACHE","LICENSE-MIT") -and $_.Result -ceq "True" }).Count -ne 3) {
        throw "cgl VCS-based source crosswalk did not preserve the full fixture source and candidate set."
    }

    # Exercise the no-embedded-VCS fallback. The exact version tag is resolved from
    # the local Git remote; the full archive-source crosswalk must still pass.
    $tagArchive = New-ArchiveEvidenceFixture (Join-Path $temp "tag-fixture") $repoRoot $commit $false
    $tagOutput = Join-Path $temp "tag-output"
    & $exporter -ArchiveEvidenceDirectory $tagArchive -OutputDirectory $tagOutput -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "cgl version-tag fallback fixture failed." }
    $tagIdentity = @(Import-Csv -LiteralPath (Join-Path $tagOutput "cgl-source-identity.csv"))
    if ($tagIdentity.Count -ne 1 -or
        $tagIdentity[0].Commit -cne $commit -or
        $tagIdentity[0].ReleaseTag -notmatch '(^|;)v0\.3\.2($|;)' -or
        $tagIdentity[0].IdentityBasis -cne "VERSION_TAG_CANDIDATE_VALIDATED_BY_COMPLETE_PUBLISHED_FILE_CROSSWALK") {
        throw "cgl version-tag fallback did not record the exact tag candidate and validated commit."
    }

    # A single changed published member must invalidate the source crosswalk.
    $badArchive = New-ArchiveEvidenceFixture (Join-Path $temp "bad-crosswalk-fixture") $repoRoot $commit $true
    $badMember = Join-Path $badArchive "package-tree\cgl-0.3.2\COPYING"
    Write-Utf8 $badMember "mutated published notice bytes."
    Expect-Failure {
        & $exporter -ArchiveEvidenceDirectory $badArchive -OutputDirectory (Join-Path $temp "bad-crosswalk-output") -GitRemoteUrl $repoRoot
    } "a published member that differs from its pinned Git blob"

    Write-Host "[PASS] cgl source identity uses exact archive Cargo VCS metadata when present."
    Write-Host "[PASS] Without embedded VCS metadata, the exact 0.3.2 tag is only accepted after complete source crosswalk."
    Write-Host "[PASS] Every fixture member and all three candidate files match the pinned Git tree."
    Write-Host "[PASS] Negative fixture rejects a mutated published source/notice member."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

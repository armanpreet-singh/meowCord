[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-DowncastRs121SourceEvidence.ps1"
$git = Get-Command git.exe -ErrorAction SilentlyContinue
if ($null -eq $git) { $git = Get-Command git -ErrorAction SilentlyContinue }
if ($null -eq $git) { throw "Git is required for downcast-rs source crosswalk fixtures." }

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
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize local downcast-rs source fixture repository." }
    & $git.Source -C $Root config core.autocrlf false
    if ($LASTEXITCODE -ne 0) { throw "Could not disable Git line-ending conversion for downcast-rs fixture." }
    & $git.Source -C $Root config user.email "fixture@example.invalid"
    & $git.Source -C $Root config user.name "downcast-rs fixture"
    $manifest = @(
        "[package]",
        'name = "downcast-rs"',
        'version = "1.2.1"',
        'repository = "https://github.com/marcianx/downcast-rs"',
        'license = "MIT/Apache-2.0"',
        "",
        "[features]",
        'default = ["std"]',
        "std = []"
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $Root "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $Root "LICENSE-APACHE") "Apache license fixture candidate."
    Write-Utf8 (Join-Path $Root "LICENSE-MIT") "MIT license fixture candidate."
    Write-Utf8 (Join-Path $Root "README.md") "# downcast-rs fixture"
    Write-Utf8 (Join-Path $Root "src\lib.rs") "pub fn fixture() {}"
    & $git.Source -C $Root add .
    if ($LASTEXITCODE -ne 0) { throw "Could not add local downcast-rs source fixture files." }
    & $git.Source -C $Root commit -m "downcast-rs source fixture" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not commit local downcast-rs source fixture files." }
    $commit = (& $git.Source -C $Root rev-parse HEAD | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0 -or $commit -notmatch '^[0-9a-f]{40}$') { throw "Could not resolve local downcast-rs fixture commit." }
    & $git.Source -C $Root tag v1.2.1
    if ($LASTEXITCODE -ne 0) { throw "Could not tag local downcast-rs fixture version." }
    return $commit
}
function New-ArchiveEvidenceFixture([string]$Root,[string]$SourceRoot,[string]$Commit,[bool]$IncludeVcs=$true) {
    $archiveRoot = Join-Path $Root "archive-evidence"
    $packageRoot = Join-Path $archiveRoot "package-tree\downcast-rs-1.2.1"
    New-Item -ItemType Directory -Path (Join-Path $packageRoot "src") -Force | Out-Null
    $sourcePaths = @("Cargo.toml","Cargo.toml.orig","LICENSE-APACHE","LICENSE-MIT","README.md","src/lib.rs")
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
        $role = if ($relative -like "LICENSE-*") { "PACKAGE_LICENSE_TEXT_CANDIDATE" } else { "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT" }
        $files.Add([pscustomobject]@{Package="downcast-rs";Version="1.2.1";RelativePath=$relative;Role=$role;SizeBytes=[int64](Get-Item -LiteralPath $path).Length;Sha256=(Get-Sha256 $path)})
    }
    if ($IncludeVcs) {
        $vcsPath = Join-Path $packageRoot ".cargo_vcs_info.json"
        $files.Add([pscustomobject]@{Package="downcast-rs";Version="1.2.1";RelativePath=".cargo_vcs_info.json";Role="GENERATED_CARGO_PACKAGE_METADATA";SizeBytes=[int64](Get-Item -LiteralPath $vcsPath).Length;Sha256=(Get-Sha256 $vcsPath)})
    }
    $files | Export-Csv -LiteralPath (Join-Path $archiveRoot "downcast-rs-package-files.csv") -NoTypeInformation -Encoding UTF8
    $archiveRow = [pscustomobject]@{
        Project="slint-tokio";Package="downcast-rs";Version="1.2.1"
        CargoLockSha256="75b325c5dbd37f80359721ad39aca5a29fb04c89279657cffdda8736d0c0b9d2"
        ArchiveChecksumMatchesCargoLock="True";LicenseExpressionOriginal="MIT/Apache-2.0"
        LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH";SourceRepository="marcianx/downcast-rs"
        SourceCommit=if ($IncludeVcs) { $Commit } else { "" }
        CargoVcsMetadataPresent=$IncludeVcs.ToString()
        VcsCommit=if ($IncludeVcs) { $Commit } else { "" }
        VcsPathInRepository="";LicenseNoticeCandidateCount="2"
        LicenseNoticeCandidatePaths="LICENSE-APACHE;LICENSE-MIT"
    }
    @($archiveRow) | Export-Csv -LiteralPath (Join-Path $archiveRoot "downcast-rs-crate-archive.csv") -NoTypeInformation -Encoding UTF8
    [pscustomobject]@{
        Project="slint-tokio";Package="downcast-rs";Version="1.2.1"
        CargoLockSha256=$archiveRow.CargoLockSha256;ArchiveChecksumMatchesCargoLock="True"
    } | Export-Csv -LiteralPath (Join-Path $archiveRoot "downcast-rs-lock-verification.csv") -NoTypeInformation -Encoding UTF8
    return $archiveRoot
}
function Expect-Failure([scriptblock]$Action,[string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative downcast-rs source fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-downcast-rs-121-source-test-" + [guid]::NewGuid().ToString("N"))
try {
    $repoRoot = Join-Path $temp "source-repo"
    $commit = New-SourceFixture $repoRoot
    $archiveRoot = New-ArchiveEvidenceFixture $temp $repoRoot $commit $true
    $output = Join-Path $temp "vcs-output"
    & $exporter -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $output -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "downcast-rs Cargo VCS source identity fixture failed." }
    $identity = @(Import-Csv -LiteralPath (Join-Path $output "downcast-rs-source-identity.csv"))
    $crosswalk = @(Import-Csv -LiteralPath (Join-Path $output "downcast-rs-source-crosswalk.csv"))
    $matched = @($crosswalk | Where-Object Result -ceq "True")
    $generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
    if ($identity.Count -ne 1 -or $identity[0].Commit -cne $commit -or
        $identity[0].IdentityBasis -cne "PUBLISHED_CARGO_VCS_METADATA" -or
        $matched.Count -ne 5 -or $generated.Count -ne 2 -or
        @($crosswalk | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") -and $_.Result -ceq "True" }).Count -ne 2) {
        throw "downcast-rs VCS-based source crosswalk did not preserve the full fixture source and both license candidates."
    }

    $tagArchive = New-ArchiveEvidenceFixture (Join-Path $temp "tag-fixture") $repoRoot $commit $false
    $tagOutput = Join-Path $temp "tag-output"
    & $exporter -ArchiveEvidenceDirectory $tagArchive -OutputDirectory $tagOutput -GitRemoteUrl $repoRoot
    if ($LASTEXITCODE -ne 0) { throw "downcast-rs version-tag fallback fixture failed." }
    $tagIdentity = @(Import-Csv -LiteralPath (Join-Path $tagOutput "downcast-rs-source-identity.csv"))
    if ($tagIdentity.Count -ne 1 -or
        $tagIdentity[0].Commit -cne $commit -or
        $tagIdentity[0].ReleaseTag -notmatch '(^|;)v1\.2\.1($|;)' -or
        $tagIdentity[0].IdentityBasis -cne "VERSION_TAG_CANDIDATE_VALIDATED_BY_COMPLETE_PUBLISHED_FILE_CROSSWALK") {
        throw "downcast-rs version-tag fallback did not record the exact version tag and validated commit."
    }

    $badArchive = New-ArchiveEvidenceFixture (Join-Path $temp "bad-crosswalk-fixture") $repoRoot $commit $true
    $badMember = Join-Path $badArchive "package-tree\downcast-rs-1.2.1\LICENSE-MIT"
    Write-Utf8 $badMember "mutated published license bytes."
    Expect-Failure {
        & $exporter -ArchiveEvidenceDirectory $badArchive -OutputDirectory (Join-Path $temp "bad-crosswalk-output") -GitRemoteUrl $repoRoot
    } "a published license member that differs from its pinned Git blob"

    Write-Host "[PASS] downcast-rs source identity uses exact published Cargo VCS metadata when present."
    Write-Host "[PASS] Without embedded VCS metadata, exact v1.2.1 is accepted only after full source crosswalk."
    Write-Host "[PASS] Every fixture member and both candidate license files match the pinned Git tree."
    Write-Host "[PASS] Negative fixture rejects a mutated published license member."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}

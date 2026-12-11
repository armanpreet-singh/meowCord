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
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\dispatch-0.2.0-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-dispatch-0.2.0-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$expectedRepository = "SSheldon/rust-dispatch"
$expectedLicense = "MIT"
$expectedVersion = "0.2.0"
$expectedChecksum = "bd0c93bb4b0c6d9b77f4435b0ae98c24d17f1c45b2ff844c6151a07256ca923b"
$expectedCommit = "f540a2d8ccaebf0e87f5805033b9e287e8d01ba5"
$expectedRootTreeSha = "6bd26acc457aa3054b5608abc4e685fd614b916a"
$expectedRepositoryUrl = "http://github.com/SSheldon/rust-dispatch"
$expectedTreePaths = @(
    ".gitignore",
    ".travis.yml",
    "Cargo.toml",
    "README.md",
    "examples/main.rs",
    "src/ffi.rs",
    "src/group.rs",
    "src/lib.rs",
    "src/once.rs",
    "src/queue.rs",
    "src/sem.rs",
    "tests-ios/prelude.rs",
    "travis_install.sh",
    "travis_test.sh"
)
$sourceFiles = @(
    [pscustomobject]@{ Path="Cargo.toml"; Blob="8cc82a81526484217820b15c59af4bae8fb924fd"; Kind="PACKAGE_MANIFEST" },
    [pscustomobject]@{ Path="README.md"; Blob="42bda2e1210a5871243830c4a59254ced898b766"; Kind="README_CONTEXT" },
    [pscustomobject]@{ Path="src/lib.rs"; Blob="c5cd981fa25dba443e6a661475709da7d2d9a0b5"; Kind="RUST_SOURCE" },
    [pscustomobject]@{ Path="src/ffi.rs"; Blob="91dad6f6b02197103c30271540091ea01310f63f"; Kind="RUST_SOURCE" },
    [pscustomobject]@{ Path="src/group.rs"; Blob="6ba6c5be4a6cb138d37395056d3aa500f869bf22"; Kind="RUST_SOURCE" },
    [pscustomobject]@{ Path="src/once.rs"; Blob="c1dbfa8718a5f26af6a7af2726e0b7ef8c4b211e"; Kind="RUST_SOURCE" },
    [pscustomobject]@{ Path="src/queue.rs"; Blob="46ed9cd552c1a90b0ecbb6c126d0456a4546531b"; Kind="RUST_SOURCE" },
    [pscustomobject]@{ Path="src/sem.rs"; Blob="b6faa242d9a81fb0f9cd7bf004c1127f686e34bd"; Kind="RUST_SOURCE" },
    [pscustomobject]@{ Path="examples/main.rs"; Blob="c92dcf16baf9824855957481bb871591d80a21ca"; Kind="RUST_EXAMPLE" }
)

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-TomlValue {
    param([string]$Text, [string]$Key)
    $escaped = [regex]::Escape($Key)
    $match = [regex]::Match($Text, "(?m)^\s*$escaped\s*=\s*""(?<value>[^""]+)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}

$archiveCsv = Join-Path $ArchiveEvidenceDirectory "dispatch-0.2.0-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) {
    throw "dispatch 0.2.0 archive evidence CSV not found: $archiveCsv"
}
$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected one exact dispatch 0.2.0 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "dispatch" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne "" -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "dispatch archive row does not match the exact 0.2.0 Slint-only P0.17 scope."
}

$vcsFile = Join-Path $ArchiveEvidenceDirectory "package-evidence\dispatch-0.2.0\vcs-provenance\cargo-vcs-info.json"
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured dispatch Cargo VCS provenance is missing." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = [string]$vcs.path_in_vcs
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne "" -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or
    $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "dispatch Cargo VCS provenance does not match the pinned release commit and root package path."
}

$sourceRoot = Join-Path $OutputDirectory "dispatch-0.2.0-source-evidence"
$group = "dispatch-SSheldon-rust-dispatch-$vcsCommit"
$packageRoot = Join-Path $sourceRoot $group
$records = New-Object System.Collections.Generic.List[object]
New-Item -ItemType Directory -Path $packageRoot -Force | Out-Null

$manifestResult = $null
foreach ($item in $sourceFiles) {
    $destination = Join-Path (Join-Path $packageRoot "source-files") ($item.Path.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
    $result = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $vcsCommit -Path $item.Path -Destination $destination
    if ($result.ExpectedGitBlobSha1 -cne $item.Blob -or $result.ActualGitBlobSha1 -cne $item.Blob) {
        throw "dispatch pinned Git blob mismatch for $($item.Path)."
    }
    if ($item.Path -ceq "Cargo.toml") { $manifestResult = $result }
    $records.Add([pscustomobject]@{
        Project = "slint-tokio"
        Package = "dispatch"
        Version = $expectedVersion
        SourceRepository = $expectedRepository
        SourceCommit = $vcsCommit
        SourcePath = $item.Path
        SourceUrl = $result.RawUrl
        EvidenceType = $item.Kind
        DeclaredLicenseExpression = "license = ""MIT"""
        RepositoryDeclaration = $expectedRepositoryUrl
        RootTreeSha = $expectedRootTreeSha
        RootLicenseStatus = "NOT_PRESENT_IN_PINNED_REPOSITORY_TREE"
        ExpectedGitBlobSha1 = $item.Blob
        ActualGitBlobSha1 = $result.ActualGitBlobSha1
        SizeBytes = $result.SizeBytes
        Sha256 = $result.Sha256
        RelativePath = "dispatch-0.2.0-source-evidence/$group/source-files/$($item.Path)"
    })
}
if ($null -eq $manifestResult) { throw "Pinned dispatch Cargo.toml was not captured." }
$manifestText = Get-Content -LiteralPath (Join-Path (Join-Path $packageRoot "source-files") "Cargo.toml") -Raw
$name = Get-TomlValue -Text $manifestText -Key "name"
$version = Get-TomlValue -Text $manifestText -Key "version"
$license = Get-TomlValue -Text $manifestText -Key "license"
$repository = Get-TomlValue -Text $manifestText -Key "repository"
if ($name -cne "dispatch" -or $version -cne $expectedVersion -or $license -cne $expectedLicense -or $repository -cne $expectedRepositoryUrl) {
    throw "Pinned dispatch Cargo.toml must directly declare dispatch 0.2.0, MIT and the upstream repository."
}

# Verify the complete upstream Git tree, not just a failed raw-file lookup for LICENSE.
$treeStore = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-dispatch-tree-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $treeStore -Force | Out-Null
try {
    & git -C $treeStore init --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize the pinned dispatch repository-tree store." }
    & git -C $treeStore fetch --quiet --no-tags --depth=1 "https://github.com/$expectedRepository.git" $vcsCommit
    if ($LASTEXITCODE -ne 0) { throw "Could not fetch the immutable dispatch repository tree at $vcsCommit." }
    $fetchedCommit = (& git -C $treeStore rev-parse FETCH_HEAD 2>$null | Out-String).Trim().ToLowerInvariant()
    $treeSha = (& git -C $treeStore rev-parse "$fetchedCommit^{tree}" 2>$null | Out-String).Trim().ToLowerInvariant()
    if ($fetchedCommit -cne $expectedCommit -or $treeSha -cne $expectedRootTreeSha) {
        throw "Pinned dispatch source tree commit or root tree SHA does not match the reviewed identity."
    }
    $treePaths = @(& git -C $treeStore ls-tree -r --name-only $fetchedCommit 2>$null | ForEach-Object { $_.ToString() } | Sort-Object)
    if ($LASTEXITCODE -ne 0) { throw "Could not enumerate the pinned dispatch repository tree." }
    $diff = @(Compare-Object -ReferenceObject $expectedTreePaths -DifferenceObject $treePaths)
    if ($diff.Count -ne 0) { throw "Pinned dispatch repository path inventory differs from the reviewed tree snapshot: $($diff | Out-String)" }
    $licenseCandidates = @($treePaths | Where-Object { $_ -match '(?i)(^|/)(LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE)(?:[._-].*)?$' })
    if ($licenseCandidates.Count -ne 0) { throw "Pinned dispatch repository tree unexpectedly contains license/notice paths: $($licenseCandidates -join ', ')" }
    if ($treePaths -notcontains "Cargo.toml" -or $treePaths -notcontains "README.md" -or $treePaths -notcontains "src/lib.rs") {
        throw "Pinned dispatch repository tree is missing expected package evidence paths."
    }
    $treePathsPath = Join-Path $packageRoot "repository-tree-paths.txt"
    $treePaths | Set-Content -LiteralPath $treePathsPath -Encoding UTF8
    $records.Add([pscustomobject]@{
        Project = "slint-tokio"
        Package = "dispatch"
        Version = $expectedVersion
        SourceRepository = $expectedRepository
        SourceCommit = $vcsCommit
        SourcePath = ""
        SourceUrl = "https://github.com/$expectedRepository/tree/$vcsCommit"
        EvidenceType = "REPOSITORY_TREE_SNAPSHOT"
        DeclaredLicenseExpression = "No root LICENSE/NOTICE file in pinned source tree"
        RepositoryDeclaration = $expectedRepositoryUrl
        RootTreeSha = $treeSha
        RootLicenseStatus = "NOT_PRESENT_IN_PINNED_REPOSITORY_TREE"
        ExpectedGitBlobSha1 = ""
        ActualGitBlobSha1 = ""
        SizeBytes = [int64](Get-Item -LiteralPath $treePathsPath).Length
        Sha256 = Get-Sha256 -Path $treePathsPath
        RelativePath = "dispatch-0.2.0-source-evidence/$group/repository-tree-paths.txt"
    })
}
finally {
    if (Test-Path -LiteralPath $treeStore) { Remove-Item -LiteralPath $treeStore -Recurse -Force }
}

if ($records.Count -ne 10 -or @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "README_CONTEXT").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "REPOSITORY_TREE_SNAPSHOT").Count -ne 1) {
    throw "Expected nine pinned source files and one exact repository-tree snapshot record."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "dispatch-0.2.0-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "dispatch-0.2.0-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "dispatch-0.2.0-source-summary.md"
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
$summary = @(
    "# P0.71 dispatch 0.2.0 Pinned Source Evidence",
    "",
    "- Repository: $expectedRepository",
    "- Immutable commit: $expectedCommit",
    "- Root Git tree SHA: $expectedRootTreeSha",
    "- Direct package SPDX: MIT",
    "- Pinned source files with matching Git blob SHA-1: 9",
    "- Exact tracked source-tree paths: $($treePaths.Count)",
    "- Repository root LICENSE/NOTICE candidates: 0",
    "- Cargo.lock checksum: $expectedChecksum",
    "",
    "The pinned package manifest directly declares MIT. The complete root tree was enumerated at the immutable commit and contains no LICENSE/LICENCE/COPYING/NOTICE file. No substitute license file was inferred or fabricated. This source evidence is not legal clearance or redistribution approval; the P0.17 row remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Verified dispatch 0.2.0 manifest, direct MIT and repository metadata against immutable Git blobs."
Write-Host "[PASS] Verified nine pinned source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] Verified immutable commit and complete repository root tree SHA/path inventory."
Write-Host "[PASS] Confirmed no root LICENSE/LICENCE/COPYING/NOTICE path exists in the pinned repository tree."
Write-Host "[PASS] The P0.17 slint-tokio dispatch 0.2.0 record remains OPEN."
Clear-PinnedGitSourceStores

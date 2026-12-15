[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-spirv-0.4.0-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$archiveCsv = Join-Path $ArchiveEvidenceDirectory "spirv-0.4.0-crate-archives.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "spirv-0.4.0-package-files.csv"
foreach ($requiredPath in @($archiveCsv, $packageCsv)) {
    if (-not (Test-Path -LiteralPath $requiredPath -PathType Leaf)) {
        throw "Required spirv archive evidence is missing: $requiredPath"
    }
}

$expectedRepository = "gfx-rs/rspirv"
$expectedCommit = "8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4"
$expectedPackagePath = "spirv"
$expectedChecksum = "d9571ea910ebd84c86af4b3ed27f9dbdc6ad06f17c5f96146b2b671e2976744f"
$khronosRepository = "KhronosGroup/SPIRV-Headers"
$khronosCommit = "04f10f650d514df88b76d25e83db360142c7b174"

$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
if ($archiveRows.Count -ne 1 -or
    $archiveRows[0].Package -cne "spirv" -or
    $archiveRows[0].Version -cne "0.4.0+sdk-1.4.341.0" -or
    $archiveRows[0].LicenseExpression -cne "Apache-2.0" -or
    $archiveRows[0].CargoLockChecksumSha256 -cne $expectedChecksum -or
    $archiveRows[0].ArchiveSha256 -cne $expectedChecksum -or
    $archiveRows[0].VcsCommit -cne $expectedCommit -or
    $archiveRows[0].VcsPathInRepository -cne $expectedPackagePath) {
    throw "P0.81 archive identity does not match the exact spirv lockfile and release-source checkpoint."
}
if ($packageRows.Count -eq 0) {
    throw "Published spirv package member inventory is empty."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$publishedSourceRoot = Join-Path $OutputDirectory "upstream-source"
$rspirvContextRoot = Join-Path $OutputDirectory "upstream-context"
$khronosContextRoot = Join-Path $OutputDirectory "khronos-submodule-context"
foreach ($directory in @($publishedSourceRoot, $rspirvContextRoot, $khronosContextRoot)) {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
}

$crosswalkRows = [System.Collections.Generic.List[object]]::new()
$evidenceRows = [System.Collections.Generic.List[object]]::new()
$packageContextRows = [System.Collections.Generic.List[object]]::new()
$gitProbeRoot = Join-Path $OutputDirectory "gitlink-verification"

try {
    foreach ($row in $packageRows) {
        $archiveRelativePath = ([string]$row.ArchiveRelativePath).Replace("\", "/")
        if ([string]::IsNullOrWhiteSpace($archiveRelativePath) -or
            $archiveRelativePath.StartsWith("/") -or
            $archiveRelativePath -match '(^|/)\.\.?(/|$)' -or
            $archiveRelativePath.Contains(":")) {
            throw "Unsafe archive-relative source path: $archiveRelativePath"
        }

        if ($row.Role -in @("CARGO_MANIFEST_NORMALIZED", "CARGO_VCS_METADATA", "PACKAGE_GENERATED_LOCKFILE_CONTEXT")) {
            $contextStatus = if ($row.Role -eq "PACKAGE_GENERATED_LOCKFILE_CONTEXT") {
                "GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE"
            } else {
                "GENERATED_PACKAGE_METADATA"
            }
            $packageContextRows.Add([pscustomobject]@{
                Package = "spirv"
                Version = "0.4.0+sdk-1.4.341.0"
                ArchivePath = $archiveRelativePath
                Role = $row.Role
                Status = $contextStatus
                SourceRepository = $expectedRepository
                SourceCommit = $expectedCommit
                PackagePathInRepository = $expectedPackagePath
                SourcePath = ""
                GitBlobSha1 = ""
                ArchiveSizeBytes = [int64]$row.SizeBytes
                ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
            })
            continue
        }

        $sourceRelativePath = if ($archiveRelativePath -eq "Cargo.toml.orig") {
            "Cargo.toml"
        } else {
            $archiveRelativePath
        }
        $sourcePath = "$expectedPackagePath/$sourceRelativePath"
        $safeName = $archiveRelativePath -replace '[^A-Za-z0-9_.-]', '_'
        $destination = Join-Path $publishedSourceRoot $safeName
        $source = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path $sourcePath -Destination $destination
        if ($source.Sha256 -cne ([string]$row.Sha256).ToLowerInvariant() -or
            $source.SizeBytes -ne [int64]$row.SizeBytes) {
            throw "Published spirv archive member '$archiveRelativePath' differs from pinned source '$sourcePath'."
        }
        if ($source.ExpectedGitBlobSha1 -cne $source.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for pinned spirv source '$sourcePath'."
        }

        $crosswalkRows.Add([pscustomobject]@{
            Package = "spirv"
            Version = "0.4.0+sdk-1.4.341.0"
            ArchivePath = $archiveRelativePath
            SourceRepository = $expectedRepository
            SourceCommit = $expectedCommit
            PackagePathInRepository = $expectedPackagePath
            SourcePath = $sourcePath
            SizeBytes = $source.SizeBytes
            Sha256 = $source.Sha256
            ExpectedGitBlobSha1 = $source.ExpectedGitBlobSha1
            ActualGitBlobSha1 = $source.ActualGitBlobSha1
            ArchiveMatchesPinnedSource = "True"
        })
        $evidenceRows.Add([pscustomobject]@{
            EvidenceType = "PUBLISHED_SOURCE_CROSSWALK"
            Repository = $expectedRepository
            Commit = $expectedCommit
            Path = $sourcePath
            RelativePath = "upstream-source/$safeName"
            SizeBytes = $source.SizeBytes
            Sha256 = $source.Sha256
            GitBlobSha1 = $source.ActualGitBlobSha1
        })
    }

    if ($crosswalkRows.Count -eq 0 -or
        @($crosswalkRows | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
        throw "Published spirv package source did not produce a complete exact Git crosswalk."
    }

    $rspirvContextFiles = @(
        [pscustomobject]@{ Path = "LICENSE"; Role = "RSPIRV_REPOSITORY_LICENSE_CONTEXT" },
        [pscustomobject]@{ Path = "Cargo.toml"; Role = "RSPIRV_WORKSPACE_MANIFEST_CONTEXT" },
        [pscustomobject]@{ Path = ".gitmodules"; Role = "RSPIRV_SUBMODULE_DECLARATION" },
        [pscustomobject]@{ Path = "autogen/Cargo.toml"; Role = "RSPIRV_GENERATOR_MANIFEST_CONTEXT" },
        [pscustomobject]@{ Path = "autogen/external/README.md"; Role = "KHRONOS_GRAMMAR_PROVENANCE_DESCRIPTION" },
        [pscustomobject]@{ Path = "autogen/src/main.rs"; Role = "SPIRV_GENERATOR_SOURCE" },
        [pscustomobject]@{ Path = "autogen/src/structs.rs"; Role = "SPIRV_GENERATOR_SOURCE" },
        [pscustomobject]@{ Path = "autogen/src/header.rs"; Role = "SPIRV_GENERATOR_SOURCE" },
        [pscustomobject]@{ Path = "autogen/src/binary.rs"; Role = "SPIRV_GENERATOR_SOURCE" },
        [pscustomobject]@{ Path = "autogen/src/dr.rs"; Role = "SPIRV_GENERATOR_SOURCE" },
        [pscustomobject]@{ Path = "autogen/src/sr.rs"; Role = "SPIRV_GENERATOR_SOURCE" },
        [pscustomobject]@{ Path = "autogen/src/table.rs"; Role = "SPIRV_GENERATOR_SOURCE" },
        [pscustomobject]@{ Path = "autogen/src/utils.rs"; Role = "SPIRV_GENERATOR_SOURCE" }
    )

    $gitmodulesFile = $null
    foreach ($item in $rspirvContextFiles) {
        $safeName = $item.Path -replace '[^A-Za-z0-9_.-]', '_'
        $destination = Join-Path $rspirvContextRoot $safeName
        $source = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path $item.Path -Destination $destination
        if ($item.Path -eq ".gitmodules") {
            $gitmodulesFile = $destination
        }
        $evidenceRows.Add([pscustomobject]@{
            EvidenceType = $item.Role
            Repository = $expectedRepository
            Commit = $expectedCommit
            Path = $item.Path
            RelativePath = "upstream-context/$safeName"
            SizeBytes = $source.SizeBytes
            Sha256 = $source.Sha256
            GitBlobSha1 = $source.ActualGitBlobSha1
        })
    }

    $gitmodulesText = Get-Content -LiteralPath $gitmodulesFile -Raw
    if ($gitmodulesText -notmatch 'url\s*=\s*https://github\.com/KhronosGroup/SPIRV-Headers\.git') {
        throw "Pinned RSPIRV .gitmodules does not name the expected Khronos SPIRV-Headers repository."
    }

    New-Item -ItemType Directory -Path $gitProbeRoot -Force | Out-Null
    & git -C $gitProbeRoot init --quiet
    if ($LASTEXITCODE -ne 0) {
        throw "Could not initialize the RSPIRV gitlink verification repository."
    }
    & git -C $gitProbeRoot fetch --quiet --no-tags --depth 1 "https://github.com/gfx-rs/rspirv.git" $expectedCommit
    if ($LASTEXITCODE -ne 0) {
        throw "Could not fetch the exact RSPIRV source commit for gitlink verification."
    }
    $gitlinkLines = @(& git -C $gitProbeRoot ls-tree $expectedCommit -- "autogen/external/SPIRV-Headers")
    if ($LASTEXITCODE -ne 0 -or $gitlinkLines.Count -ne 1) {
        throw "Could not read the SPIRV-Headers gitlink from the exact RSPIRV release commit."
    }
    $gitlink = [regex]::Match([string]$gitlinkLines[0], '^160000 commit (?<sha>[0-9a-f]{40})\s+autogen/external/SPIRV-Headers$')
    if (-not $gitlink.Success -or $gitlink.Groups["sha"].Value -cne $khronosCommit) {
        throw "RSPIRV release gitlink does not match the pinned Khronos SPIRV-Headers commit."
    }
    Remove-Item -LiteralPath $gitProbeRoot -Recurse -Force

    $khronosPaths = @(
        "LICENSE",
        "include/spirv/unified1/spirv.core.grammar.json",
        "include/spirv/unified1/extinst.arm.motion-engine.100.grammar.json",
        "include/spirv/unified1/extinst.debuginfo.grammar.json",
        "include/spirv/unified1/extinst.glsl.std.450.grammar.json",
        "include/spirv/unified1/extinst.nonsemantic.clspvreflection.grammar.json",
        "include/spirv/unified1/extinst.nonsemantic.debugbreak.grammar.json",
        "include/spirv/unified1/extinst.nonsemantic.debugprintf.grammar.json",
        "include/spirv/unified1/extinst.nonsemantic.shader.debuginfo.100.grammar.json",
        "include/spirv/unified1/extinst.nonsemantic.vkspreflection.grammar.json",
        "include/spirv/unified1/extinst.opencl.debuginfo.100.grammar.json",
        "include/spirv/unified1/extinst.opencl.std.100.grammar.json",
        "include/spirv/unified1/extinst.spv-amd-gcn-shader.grammar.json",
        "include/spirv/unified1/extinst.spv-amd-shader-ballot.grammar.json",
        "include/spirv/unified1/extinst.spv-amd-shader-explicit-vertex-parameter.grammar.json",
        "include/spirv/unified1/extinst.spv-amd-shader-trinary-minmax.grammar.json",
        "include/spirv/unified1/extinst.tosa.001000.1.grammar.json"
    )
    foreach ($khronosPath in $khronosPaths) {
        $safeName = $khronosPath -replace '[^A-Za-z0-9_.-]', '_'
        $destination = Join-Path $khronosContextRoot $safeName
        $source = Get-PinnedGitSourceFile -Repository $khronosRepository -Commit $khronosCommit -Path $khronosPath -Destination $destination
        $role = if ($khronosPath -eq "LICENSE") {
            "KHRONOS_SUBMODULE_LICENSE_CONTEXT"
        } else {
            "KHRONOS_GENERATOR_INPUT_CONTEXT"
        }
        $evidenceRows.Add([pscustomobject]@{
            EvidenceType = $role
            Repository = $khronosRepository
            Commit = $khronosCommit
            Path = $khronosPath
            RelativePath = "khronos-submodule-context/$safeName"
            SizeBytes = $source.SizeBytes
            Sha256 = $source.Sha256
            GitBlobSha1 = $source.ActualGitBlobSha1
        })
    }

    $packageContextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "spirv-0.4.0-package-context.csv") -NoTypeInformation -Encoding UTF8
    $crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "spirv-0.4.0-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
    $evidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "spirv-0.4.0-upstream-evidence.csv") -NoTypeInformation -Encoding UTF8

    $summary = @(
        "# P0.81 spirv 0.4.0+sdk-1.4.341.0 Pinned Source Evidence",
        "",
        "- Published source members crosswalked to gfx-rs/rspirv@$expectedCommit by byte size, SHA-256 and Git blob SHA-1: $($crosswalkRows.Count).",
        "- Exact package manifest declares Apache-2.0 and repository gfx-rs/rspirv.",
        "- RSPIRV repository license, generator sources and submodule declaration are captured as separate context.",
        "- SPIRV-Headers gitlink matches $khronosCommit; its LICENSE and unified1 grammar inputs are captured separately.",
        "- Generated Rust source is crosswalked to RSPIRV source and is not represented as a byte-for-byte copy of the Khronos grammar.",
        "- Evidence capture is not a legal conclusion about all generated material or redistribution approval."
    )
    Set-Content -LiteralPath (Join-Path $OutputDirectory "spirv-0.4.0-source-summary.md") -Value $summary -Encoding UTF8

    $manifestPath = Join-Path $OutputDirectory "spirv-0.4.0-source-evidence-sha256.csv"
    $manifestRows = [System.Collections.Generic.List[object]]::new()
    foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
        $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
        $sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        $manifestRows.Add([pscustomobject]@{
            RelativePath = $relative
            SizeBytes = [int64]$file.Length
            Sha256 = $sha256
        })
    }
    $manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
    Write-Host "[PASS] Every published spirv source member matches the immutable gfx-rs/rspirv release source."
    Write-Host "[PASS] RSPIRV generator, repository license, Khronos submodule gitlink, license and grammar inputs are captured separately."
}
finally {
    Clear-PinnedGitSourceStores
    if (Test-Path -LiteralPath $gitProbeRoot -PathType Container) {
        Remove-Item -LiteralPath $gitProbeRoot -Recurse -Force
    }
}

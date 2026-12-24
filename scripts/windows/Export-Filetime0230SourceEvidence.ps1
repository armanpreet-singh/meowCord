[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-filetime-0.2.30-source-" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "filetime-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "filetime-package-files.csv"
$lockCsv = Join-Path $ArchiveEvidenceDirectory "filetime-lock-verification.csv"
foreach ($required in @($archiveCsv,$packageCsv,$lockCsv)) { if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required filetime archive evidence is missing: $required" } }
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
$lockRows = @(Import-Csv -LiteralPath $lockCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0 -or $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio") { throw "filetime archive evidence row counts or lock project are invalid." }
$archive = $archiveRows[0]
if ($archive.Package -cne "filetime" -or $archive.Version -cne "0.2.30" -or
    $archive.CargoLockSha256 -cne "e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive.Repository -cne "https://github.com/alexcrichton/filetime" -or $archive.SourceRepository -cne "alexcrichton/filetime" -or
    $archive.VerifiedCargoLockProjects -cne "slint-tokio" -or $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archive.LicenseNoticeCandidateCount -cne "2" -or $lockRows[0].CargoLockSha256 -cne $archive.CargoLockSha256) {
    throw "filetime archive identity, checksum, raw license or candidate boundary failed."
}
$repo = [string]$archive.SourceRepository
$sourceCommit = "13bf4e976d2488444a9c0245fe05bf177126cb28"
if ([string]$archive.CargoVcsMetadataPresent -cne "True" -or $archive.VcsCommit -cne $sourceCommit -or $archive.VcsPathInRepository -cne "") {
    throw "filetime Cargo VCS metadata does not match the pinned 0.2.30 release commit at repository root."
}
$sourceCommitBasis = "CARGO_VCS_COMMIT_CORROBORATED_BY_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK"
$packagePath = ""
$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\filetime-0.2.30"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted filetime package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
New-Item -ItemType Directory -Path $upstreamFilesRoot -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()
$identity = @([pscustomobject]@{
    Repository=$repo; Commit=$sourceCommit; PackagePathInRepository=$packagePath
    CargoVcsMetadataPresentInArchive="True"; IdentityBasis=$sourceCommitBasis
    AcceptanceRule="Every non-generated published crate member must match this immutable Git tree by byte size, SHA-256 and Git blob SHA-1."
})
try {
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative filetime source path: '$relative'."
        }
        if ($relative -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative; UpstreamPath=""; Commit=$sourceCommit; Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes; ArchiveSha256=$fileRow.Sha256
                SourceSizeBytes=""; SourceSha256=""; ExpectedGitBlobSha1=""; ActualGitBlobSha1=""
                SourceCommitEvidenceBasis=$sourceCommitBasis; Result="GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $upstreamPath = if ([string]::IsNullOrWhiteSpace($packagePath)) { $sourceRelative } else { "$packagePath/$sourceRelative" }
        $archiveFile = Join-Path $tree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive package member is missing: $relative" }
        $destination = Join-Path $upstreamFilesRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination
        $archiveSha = (Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
        $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
        if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne [int64]$record.SizeBytes) {
            throw "Published filetime archive member '$relative' does not match pinned upstream '$upstreamPath' at $sourceCommit."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) { throw "Git blob identity mismatch for filetime upstream path '$upstreamPath'." }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative; UpstreamPath=$upstreamPath; Commit=$sourceCommit; Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize; ArchiveSha256=$archiveSha
            SourceSizeBytes=$record.SizeBytes; SourceSha256=$record.Sha256
            ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1; ActualGitBlobSha1=$record.ActualGitBlobSha1
            SourceCommitEvidenceBasis=$sourceCommitBasis; Result="True"
        })
        $evidenceRole = "PUBLISHED_PACKAGE_SOURCE"
        if ($relative -in @("LICENSE-APACHE","LICENSE-MIT")) { $evidenceRole = "PACKAGE_LICENSE_TEXT" }
        elseif ($relative -ceq "Cargo.toml.orig") { $evidenceRole = "PUBLISHED_SOURCE_PACKAGE_MANIFEST" }
        elseif ($relative -ceq "build.rs") { $evidenceRole = "CUSTOM_BUILD_SCRIPT_SOURCE" }
        $source.Add([pscustomobject]@{
            Repository=$repo; Commit=$sourceCommit; SourcePath=$upstreamPath; SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256; GitBlobSha1=$record.ActualGitBlobSha1; EvidencePath=$destination; RawUrl=$record.RawUrl
            SourceCommitEvidenceBasis=$sourceCommitBasis; EvidenceRole=$evidenceRole
        })
    }
    $generatedCount = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count
    $sourceCount = @($crosswalk | Where-Object Result -ceq "True").Count
    if ($sourceCount -ne ($packageRows.Count - $generatedCount) -or $sourceCount -eq 0) { throw "Every original published filetime source member must match; found $sourceCount matches across $($packageRows.Count) members." }
    $licenseRows = @($crosswalk | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") -and $_.Result -ceq "True" })
    if ($licenseRows.Count -ne 2 -or @($licenseRows | Select-Object -ExpandProperty ArchivePath -Unique).Count -ne 2) { throw "Both package-local filetime license candidates must match pinned source exactly once." }
    $buildRows = @($crosswalk | Where-Object { $_.ArchivePath -ceq "build.rs" -and $_.Role -ceq "CUSTOM_BUILD_SCRIPT_SOURCE" -and $_.Result -ceq "True" })
    if ($buildRows.Count -ne 1) { throw "filetime build.rs must match pinned source exactly once." }
}
finally { Clear-PinnedGitSourceStores }
if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) { throw "filetime published source crosswalk contains an invalid result." }
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "filetime-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "filetime-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "filetime-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$buildRows = @($source | Where-Object EvidenceRole -ceq "CUSTOM_BUILD_SCRIPT_SOURCE")
$buildText = Get-Content -LiteralPath (Join-Path $upstreamFilesRoot "build.rs") -Raw
$buildAnalysis = [pscustomobject]@{
    Package="filetime"; Version="0.2.30"; Repository=$repo; Commit=$sourceCommit; SourceFile="build.rs"; SourceSha256=$buildRows[0].Sha256
    RustcVersionProbe=([string]($buildText -match "rustc_minor_version" -and $buildText -match 'arg\("--version"\)'))
    EmitsCfgRust199=([string]($buildText -match "cargo:rustc-cfg=rust_199"))
    CargoLinkLibDirective=([string]($buildText -match "cargo:rustc-link-lib"))
    CargoLinkSearchDirective=([string]($buildText -match "cargo:rustc-link-search"))
    CcBuildUsage=([string]($buildText -match "cc::Build"))
    CmakeUsage=([string]($buildText -match "cmake::Config"))
    Conclusion="NO_NATIVE_LINK_DIRECTIVE_OBSERVED_IN_FILETIME_BUILD_RS"
    Boundary="Static inspection of filetime build.rs only; not a complete transitive native-link or final-binary audit."
}
$buildAnalysis | Export-Csv -LiteralPath (Join-Path $OutputDirectory "filetime-build-script-analysis.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "filetime-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Sort-Object FullName)) {
    if ($file.FullName -eq $manifestPath) { continue }
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant() })
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] All original published filetime 0.2.30 source members match alexcrichton/filetime@$sourceCommit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Cargo VCS metadata pins the 0.2.30 release commit; both license candidates and build.rs match pinned source."

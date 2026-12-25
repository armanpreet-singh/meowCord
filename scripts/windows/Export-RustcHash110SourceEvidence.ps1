[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-rustc-hash-1.1.0-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$archiveCsv = Join-Path $ArchiveEvidenceDirectory "rustc-hash-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "rustc-hash-package-files.csv"
$lockCsv = Join-Path $ArchiveEvidenceDirectory "rustc-hash-lock-verification.csv"
foreach ($required in @($archiveCsv,$packageCsv,$lockCsv)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required rustc-hash archive evidence missing: $required" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
$lockRows = @(Import-Csv -LiteralPath $lockCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0 -or $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio") {
    throw "rustc-hash archive evidence row counts or lock project are invalid."
}
$archive = $archiveRows[0]
$sourceCommit = ([string]$archive.VcsCommit).ToLowerInvariant()
$declaredRepository = [string]$archive.DeclaredSourceRepository
$mirrorBaseUrl = [string]$archive.SourceMirrorRemoteUrl
$mirrorRef = [string]$archive.SourceMirrorRef
$packagePath = ([string]$archive.VcsPathInRepository).Replace("\", "/").Trim("/")
if ($archive.Package -cne "rustc-hash" -or $archive.Version -cne "1.1.0" -or
    $archive.CargoLockSha256 -cne "08d43f7aa6b08d49f382cde6a7982047c3426db949b1424bc4b7ec9ae12c6ce2" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseExpressionOriginal -cne "Apache-2.0/MIT" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $declaredRepository -cne "rust-lang-nursery/rustc-hash" -or
    $mirrorBaseUrl -cne "https://android.googlesource.com/platform/external/rust/crates/rustc-hash" -or
    $mirrorRef -cne "refs/tags/aml_sdk_311710000" -or
    $sourceCommit -cne "6fc9a706a9312ee801c7e77ca06c0782fa9eadef" -or
    $archive.CargoVcsMetadataPresent -cne "True" -or
    $packagePath -cne "" -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archive.LicenseNoticeCandidateCount -ne "2" -or
    $lockRows[0].CargoLockSha256 -cne $archive.CargoLockSha256) {
    throw "rustc-hash archive identity, checksum, raw license string, source identity or candidate boundary failed."
}

$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\rustc-hash-1.1.0"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted rustc-hash package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
$mirrorMetadataRoot = Join-Path $OutputDirectory "mirror-source-identity"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot,$mirrorMetadataRoot -Force | Out-Null

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-GitBlobSha1([string]$Path) {
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $bytes.Length)
    [System.Buffer]::BlockCopy($prefix,0,$payload,0,$prefix.Length)
    [System.Buffer]::BlockCopy($bytes,0,$payload,$prefix.Length,$bytes.Length)
    $sha = [System.Security.Cryptography.SHA1]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-","").ToLowerInvariant()
    }
    finally { $sha.Dispose() }
}
function Assert-SafeRelativePath([string]$Path) {
    $normalized = ([string]$Path).Replace("\","/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or $normalized.StartsWith("/") -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe Gitiles source path: '$Path'."
    }
    return $normalized.Trim("/")
}
function Get-GitilesSourceFile([string]$Path,[string]$Destination) {
    $safePath = Assert-SafeRelativePath $Path
    $encodedPath = (($safePath -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $url = "${mirrorBaseUrl}/+/${mirrorRef}/${encodedPath}?format=TEXT"
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    $downloadSucceeded = $false
    $lastError = ""
    for ($attempt = 1; $attempt -le 4; $attempt++) {
        try {
            $response = Invoke-WebRequest -Uri $url -UseBasicParsing -MaximumRedirection 5 -ErrorAction Stop
            $encoded = ([string]$response.Content).Trim()
            $bytes = [Convert]::FromBase64String($encoded)
            [System.IO.File]::WriteAllBytes($Destination,$bytes)
            $downloadSucceeded = $true
            break
        }
        catch {
            $lastError = $_.Exception.Message
            $transient = $lastError -match '(?i)429|502|503|504|timed out|timeout|connection reset|remote name could not be resolved|temporarily unavailable'
            if (-not $transient -or $attempt -eq 4) { throw "Could not retrieve pinned Gitiles file '$safePath' from $url. $lastError" }
            $delay = 5 * $attempt
            Write-Warning "Transient Gitiles fetch failure for $safePath (attempt $attempt/4); retrying in $delay seconds."
            Start-Sleep -Seconds $delay
        }
    }
    if (-not $downloadSucceeded) { throw "Could not retrieve pinned Gitiles file '$safePath'. $lastError" }
    return [pscustomobject]@{
        SourcePath=$safePath
        SourceUrl=$url
        SizeBytes=[int64](Get-Item -LiteralPath $Destination).Length
        Sha256=Get-Sha256 $Destination
        GitBlobSha1=Get-GitBlobSha1 $Destination
        EvidencePath=$Destination
    }
}

# The mirror's .cargo_vcs_info.json must repeat the exact immutable upstream commit
# embedded in the published archive before any mirrored file is accepted.
$mirrorVcsPath = Join-Path $mirrorMetadataRoot "cargo-vcs-info.json"
$mirrorVcs = Get-GitilesSourceFile ".cargo_vcs_info.json" $mirrorVcsPath
$mirrorVcsObject = Get-Content -LiteralPath $mirrorVcsPath -Raw | ConvertFrom-Json
$mirrorVcsCommit = ([string]$mirrorVcsObject.git.sha1).ToLowerInvariant()
if ($mirrorVcsCommit -cne $sourceCommit) {
    throw "Gitiles mirror snapshot VCS commit '$mirrorVcsCommit' does not match the published archive commit '$sourceCommit'."
}
$mirrorVcsRecord = [pscustomobject]@{
    MirrorBaseUrl=$mirrorBaseUrl
    MirrorRef=$mirrorRef
    MirrorVcsMetadataPath=".cargo_vcs_info.json"
    MirrorVcsMetadataSha256=$mirrorVcs.Sha256
    MirrorVcsMetadataGitBlobSha1=$mirrorVcs.GitBlobSha1
    PublishedArchiveVcsCommit=$sourceCommit
    MirrorVcsCommit=$mirrorVcsCommit
    Match="True"
}
$mirrorVcsRecord | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $mirrorMetadataRoot "mirror-vcs-identity.json") -Encoding UTF8

$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()
$identity = @([pscustomobject]@{
    DeclaredRepositoryUrl=[string]$archive.RepositoryUrl
    DeclaredRepository=$declaredRepository
    SourceIdentityCommit=$sourceCommit
    SourceIdentityBasis="PUBLISHED_CARGO_VCS_METADATA_CORROBORATED_BY_GITILES_SNAPSHOT_CARGO_VCS_METADATA_AND_COMPLETE_FILE_CONTENT_CROSSWALK"
    MirrorBaseUrl=$mirrorBaseUrl
    MirrorRef=$mirrorRef
    MirrorVcsMetadataCommit=$mirrorVcsCommit
    MirrorVcsMetadataSha256=$mirrorVcs.Sha256
    PackagePathInRepository=$packagePath
    SourceIdentityMethod="The published crate pins commit $sourceCommit in .cargo_vcs_info.json. The selected Gitiles snapshot's own .cargo_vcs_info.json repeats that exact commit, and every original archive file is fetched from this same snapshot and compared by byte size, SHA-256 and Git blob SHA-1."
})
try {
    $hasOriginalManifest = @($packageRows | Where-Object RelativePath -ceq "Cargo.toml.orig").Count -eq 1
    foreach ($fileRow in $packageRows) {
        $relative = Assert-SafeRelativePath ([string]$fileRow.RelativePath)
        if ($relative -in @("Cargo.lock",".cargo_vcs_info.json") -or ($relative -ceq "Cargo.toml" -and $hasOriginalManifest)) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative;MirrorPath="";Commit=$sourceCommit;Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                ArchiveGitBlobSha1="";MirrorSizeBytes="";MirrorSha256="";MirrorGitBlobSha1=""
                SourceSnapshotRef=$mirrorRef;Result="GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $mirrorPath = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $archiveFile = Join-Path $tree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive package member is missing: $relative" }
        $destination = Join-Path $upstreamFilesRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $record = Get-GitilesSourceFile $mirrorPath $destination
        $archiveSha = Get-Sha256 $archiveFile
        $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
        $archiveBlob = Get-GitBlobSha1 $archiveFile
        if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne $record.SizeBytes -or $archiveBlob -cne $record.GitBlobSha1) {
            throw "Published rustc-hash archive member '$relative' does not match Gitiles snapshot path '$mirrorPath'."
        }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative;MirrorPath=$mirrorPath;Commit=$sourceCommit;Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha;ArchiveGitBlobSha1=$archiveBlob
            MirrorSizeBytes=$record.SizeBytes;MirrorSha256=$record.Sha256;MirrorGitBlobSha1=$record.GitBlobSha1
            SourceSnapshotRef=$mirrorRef;Result="True"
        })
        $evidenceRole = "PUBLISHED_PACKAGE_SOURCE"
        if ($relative -in @("LICENSE-APACHE","LICENSE-MIT")) { $evidenceRole = "PACKAGE_LICENSE_TEXT_CANDIDATE" }
        elseif ($relative -ceq "Cargo.toml.orig") { $evidenceRole = "PUBLISHED_SOURCE_PACKAGE_MANIFEST" }
        $source.Add([pscustomobject]@{
            DeclaredRepository=$declaredRepository
            DeclaredRepositoryUrl=[string]$archive.RepositoryUrl
            SourceVcsCommit=$sourceCommit
            MirrorBaseUrl=$mirrorBaseUrl
            MirrorRef=$mirrorRef
            SourcePath=$mirrorPath
            SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256
            GitBlobSha1=$record.GitBlobSha1
            EvidencePath=$record.EvidencePath
            SourceUrl=$record.SourceUrl
            EvidenceRole=$evidenceRole
        })
    }
    $generatedCount = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count
    $sourceCount = @($crosswalk | Where-Object Result -ceq "True").Count
    if ($sourceCount -ne ($packageRows.Count - $generatedCount) -or $sourceCount -eq 0) {
        throw "Every original published rustc-hash file must match the Gitiles snapshot; found $sourceCount matches across $($packageRows.Count) archive members."
    }
    foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT")) {
        $matches = @($crosswalk | Where-Object { $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" })
        if ($matches.Count -ne 1) { throw "Package candidate $candidate must match the Gitiles snapshot exactly once." }
    }

    $probeNames = @("LICENSE-APACHE","LICENSE-MIT","LICENSE","README.md","Cargo.toml")
    $probes = [System.Collections.Generic.List[object]]::new()
    foreach ($relative in $probeNames) {
        $destination = Join-Path $upstreamContextRoot $relative
        $record = Get-GitilesSourceFile $relative $destination
        $probes.Add([pscustomobject]@{
            Scope="GITILES_SNAPSHOT_ROOT";Path=$relative;Exists="True";SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256;GitBlobSha1=$record.GitBlobSha1;EvidencePath=$destination
            SourceSnapshotRef=$mirrorRef;PublishedArchiveVcsCommit=$sourceCommit
        })
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rustc-hash-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    # Gitiles files are independently downloaded and hash-checked; no temporary Git object store is created.
}
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rustc-hash-source-identity.csv") -NoTypeInformation -Encoding UTF8
$mirrorVcsRecord | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rustc-hash-mirror-vcs-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rustc-hash-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rustc-hash-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "rustc-hash-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Gitiles snapshot .cargo_vcs_info.json repeats the published rustc-hash VCS commit $sourceCommit."
Write-Host "[PASS] Every original published rustc-hash file matches the Gitiles snapshot by byte size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] LICENSE-APACHE and LICENSE-MIT are separately retained and match the mirror snapshot."
Write-Host "[PASS] The historical Cargo repository URL, embedded VCS commit and separate Gitiles snapshot source are recorded distinctly."

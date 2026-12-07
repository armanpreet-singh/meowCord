[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ArchiveEvidenceDirectory,
    [Parameter(Mandatory = $true)][string]$WorkspaceEvidenceDirectory,
    [Parameter(Mandatory = $true)][string]$CrosswalkCsvPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

foreach ($required in @($ArchiveEvidenceDirectory, $WorkspaceEvidenceDirectory, $CrosswalkCsvPath)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "Required P0.29 crosswalk input is missing: $required"
    }
}

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Description)
    if ([string]$Actual -cne [string]$Expected) {
        throw "$Description failed. Expected '$Expected'; got '$Actual'."
    }
}

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

$archiveCsv = Join-Path $ArchiveEvidenceDirectory "livekit-standard-spdx-crate-archives.csv"
$workspaceRecordsCsv = Join-Path $WorkspaceEvidenceDirectory "livekit-workspace-source-evidence-files.csv"

foreach ($required in @($archiveCsv, $workspaceRecordsCsv)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Expected P0.27/P0.28 evidence CSV is missing: $required"
    }
}

$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$workspaceRows = @(Import-Csv -LiteralPath $workspaceRecordsCsv)
$crosswalkRows = @(Import-Csv -LiteralPath $CrosswalkCsvPath)

Assert-Equal $archiveRows.Count 12 "P0.27 package archive row count"
Assert-Equal $crosswalkRows.Count 12 "P0.29 crosswalk row count"

$archiveIndex = @{}
foreach ($row in $archiveRows) {
    $key = "$($row.Package)|$($row.Version)"
    if ($archiveIndex.ContainsKey($key)) {
        throw "P0.27 archive evidence contains a duplicate package/version key: $key"
    }
    $archiveIndex[$key] = $row
}
$workspaceIndex = @{}
foreach ($row in $workspaceRows | Where-Object { $_.EvidenceType -eq "PACKAGE_MANIFEST" }) {
    $key = "$($row.PackageName)|$($row.PackageVersion)"
    if ($workspaceIndex.ContainsKey($key)) {
        throw "P0.28 workspace evidence contains a duplicate member manifest key: $key"
    }
    $workspaceIndex[$key] = $row
}

$workspaceManifest = @($workspaceRows | Where-Object { $_.EvidenceType -eq "WORKSPACE_MANIFEST" })
$workspaceLicense = @($workspaceRows | Where-Object { $_.EvidenceType -eq "WORKSPACE_LICENSE" })
$workspaceNotice = @($workspaceRows | Where-Object { $_.EvidenceType -eq "WORKSPACE_NOTICE" })
Assert-Equal $workspaceManifest.Count 1 "P0.28 root workspace manifest record count"
Assert-Equal $workspaceLicense.Count 1 "P0.28 root workspace LICENSE record count"
Assert-Equal $workspaceNotice.Count 1 "P0.28 root workspace NOTICE record count"

$rootManifestPath = Join-Path (Join-Path $WorkspaceEvidenceDirectory "livekit-workspace-source-evidence") "Cargo.toml"
$rootLicensePath = Join-Path (Join-Path $WorkspaceEvidenceDirectory "livekit-workspace-source-evidence") "LICENSE"
$rootNoticePath = Join-Path (Join-Path $WorkspaceEvidenceDirectory "livekit-workspace-source-evidence") "NOTICE"
foreach ($path in @($rootManifestPath, $rootLicensePath, $rootNoticePath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "A required P0.28 workspace root file is missing: $path"
    }
}
$rootManifestText = Get-Content -LiteralPath $rootManifestPath -Raw
if (-not [regex]::IsMatch($rootManifestText, '(?ms)^\[workspace\.package\]\s*.*?^\s*license\s*=\s*"Apache-2\.0"\s*$')) {
    throw "Pinned root workspace Cargo.toml does not declare Apache-2.0."
}

$seen = @{}
foreach ($row in $crosswalkRows) {
    $key = "$($row.Package)|$($row.Version)"
    if ($seen.ContainsKey($key)) {
        throw "P0.29 crosswalk contains a duplicate package/version key: $key"
    }
    $seen[$key] = $true
    if (-not $archiveIndex.ContainsKey($key)) {
        throw "P0.29 crosswalk has a package/version absent from P0.27 archive evidence: $key"
    }
    if (-not $workspaceIndex.ContainsKey($key)) {
        throw "P0.29 crosswalk has a package/version absent from P0.28 workspace provenance: $key"
    }

    $archive = $archiveIndex[$key]
    $member = $workspaceIndex[$key]
    Assert-Equal $row.PackageId $archive.PackageId "$key package ID"
    Assert-Equal $row.CargoLockChecksumSha256 $archive.CargoLockChecksumSha256 "$key Cargo.lock checksum"
    Assert-Equal $row.ArchiveSha256 $archive.ArchiveSha256 "$key archive SHA-256"
    Assert-Equal $row.NormalizedArchiveLicense $archive.NormalizedManifestLicense "$key normalized archive license"
    Assert-Equal $row.PublishedArchiveCandidateCount $archive.CandidateLicenseNoticeFileCount "$key archive candidate count"
    Assert-Equal $row.PublishedArchiveCandidatePaths $archive.CandidatePaths "$key archive candidate paths"
    Assert-Equal $row.WorkspaceMemberManifestPath $member.SourcePath "$key workspace member manifest path"
    Assert-Equal $row.WorkspaceMemberGitBlobSha1 $member.ActualGitBlobSha1 "$key workspace member Git blob"
    Assert-Equal $row.WorkspaceMemberSha256 $member.Sha256 "$key workspace member SHA-256"
    Assert-Equal $row.WorkspaceLicenseInherited $member.WorkspaceLicenseInherited "$key workspace license inheritance"
    Assert-Equal $row.WorkspaceLicenseInherited "True" "$key workspace inheritance must remain explicit"

    Assert-Equal $row.RootWorkspaceManifestGitBlobSha1 $workspaceManifest[0].ActualGitBlobSha1 "$key root workspace manifest blob"
    Assert-Equal $row.RootWorkspaceLicenseSha256 $workspaceLicense[0].Sha256 "$key root workspace LICENSE SHA-256"
    Assert-Equal $row.RootWorkspaceNoticeSha256 $workspaceNotice[0].Sha256 "$key root workspace NOTICE SHA-256"

    if ($row.NormalizedArchiveLicense -ne "Apache-2.0") {
        throw "$key has an unexpected normalized archive license expression: $($row.NormalizedArchiveLicense)"
    }
    if (-not $row.ReviewDisposition.StartsWith("OPEN", [System.StringComparison]::Ordinal)) {
        throw "$key has a non-OPEN review disposition: $($row.ReviewDisposition)"
    }
}

$withoutCandidates = @($crosswalkRows | Where-Object { [int]$_.PublishedArchiveCandidateCount -eq 0 })
$withCandidates = @($crosswalkRows | Where-Object { [int]$_.PublishedArchiveCandidateCount -gt 0 })
Assert-Equal $withoutCandidates.Count 11 "Packages with no published archive license/notice candidate"
Assert-Equal $withCandidates.Count 1 "Packages with published archive license/notice candidates"
Assert-Equal $withCandidates[0].Package "livekit-protocol" "Only package with published archive license/notice candidates"
Assert-Equal $withCandidates[0].PublishedArchiveCandidatePaths "protocol/LICENSE; protocol/NOTICE" "livekit-protocol candidate paths"
Assert-Equal @($crosswalkRows | Where-Object { $_.ReviewDisposition -notlike "OPEN*" }).Count 0 "All P0.29 package dispositions must remain OPEN"

$protocolArchiveRoot = Join-Path (Join-Path $ArchiveEvidenceDirectory "livekit-crate-source-evidence") "livekit-protocol-0.10.0"
$protocolLicense = Join-Path (Join-Path $protocolArchiveRoot "license-notice-files") "protocol/LICENSE"
$protocolNotice = Join-Path (Join-Path $protocolArchiveRoot "license-notice-files") "protocol/NOTICE"
foreach ($path in @($protocolLicense, $protocolNotice)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Expected livekit-protocol package candidate is missing: $path"
    }
}

$rootNoticeHash = Get-Sha256 -Path $rootNoticePath
$protocolNoticeHash = Get-Sha256 -Path $protocolNotice
Assert-Equal $protocolNoticeHash $rootNoticeHash "livekit-protocol NOTICE exact workspace byte match"

$rootLicenseBytes = [System.IO.File]::ReadAllBytes($rootLicensePath)
$protocolLicenseBytes = [System.IO.File]::ReadAllBytes($protocolLicense)
if ($protocolLicenseBytes.Length -ne ($rootLicenseBytes.Length + 1) -or $protocolLicenseBytes[0] -ne 10) {
    throw "livekit-protocol LICENSE does not match the workspace LICENSE with exactly one leading LF."
}
for ($index = 0; $index -lt $rootLicenseBytes.Length; $index++) {
    if ($protocolLicenseBytes[$index + 1] -ne $rootLicenseBytes[$index]) {
        throw "livekit-protocol LICENSE differs from the workspace LICENSE after the leading LF at byte $index."
    }
}

Write-Host "[PASS] Reconciled all 12 package/version rows against exact P0.27 archive and P0.28 workspace evidence."
Write-Host "[PASS] Verified the 11 no-candidate and one candidate package dispositions; all twelve remain OPEN."
Write-Host "[PASS] Verified livekit-protocol NOTICE is byte-identical to workspace NOTICE."
Write-Host "[PASS] Verified protocol/LICENSE equals workspace LICENSE with one leading LF."
Write-Host "[PASS] Preserved the separate native WebRTC review scope and did not close any legal review row."

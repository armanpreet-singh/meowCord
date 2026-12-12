[CmdletBinding()]
param(
    [string]$LiveKitCargoLockPath,
    [string]$SlintCargoLockPath,
    [string]$OutputRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($LiveKitCargoLockPath)) { $LiveKitCargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) { $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-khronos-api-3.1.0-evidence" }
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveRoot = Join-Path $OutputRoot "khronos-api-3.1.0-crate-archive-evidence"
$sourceRoot = Join-Path $OutputRoot "khronos-api-3.1.0-source-evidence"

function Assert-FileManifest([string]$Root, [string]$ManifestPath, [string]$Label) {
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) { throw "$Label SHA-256 manifest is missing." }
    $records = @(Import-Csv -LiteralPath $ManifestPath)
    if ($records.Count -eq 0) { throw "$Label SHA-256 manifest is empty." }
    $prefix = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
    foreach ($record in $records) {
        $file = [System.IO.Path]::GetFullPath((Join-Path $Root $record.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)))
        if (-not $file.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -or
            -not (Test-Path -LiteralPath $file -PathType Leaf)) {
            throw "$Label manifest path is missing or escapes its evidence root: $file"
        }
        $actualHash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
        $actualSize = [int64](Get-Item -LiteralPath $file).Length
        if ($actualHash -cne ([string]$record.Sha256).ToLowerInvariant() -or $actualSize -ne [int64]$record.SizeBytes) {
            throw "$Label manifest hash/size mismatch: $file"
        }
    }
    return $records.Count
}

$expectedChecksum = "e2db585e1d738fc771bf08a151420d3ed193d9d895a36df7f6f8a9456b911ddc"
& (Join-Path $PSScriptRoot "Export-KhronosApi310CrateArchiveEvidence.ps1") -LiveKitCargoLockPath $LiveKitCargoLockPath -SlintCargoLockPath $SlintCargoLockPath -OutputDirectory $archiveRoot
if ($LASTEXITCODE -ne 0) { throw "khronos_api published archive exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-KhronosApi310CrateArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "khronos_api archive evidence fixture failed with exit code $LASTEXITCODE." }

$archiveCsv = Join-Path $archiveRoot "khronos-api-3.1.0-crate-archives.csv"
$archiveEvidenceCsv = Join-Path $archiveRoot "khronos-api-3.1.0-crate-evidence-files.csv"
$payloadCsv = Join-Path $archiveRoot "khronos-api-3.1.0-package-payload.csv"
$crosswalkCsv = Join-Path $archiveRoot "khronos-api-3.1.0-project-lock-crosswalk.csv"
$archiveManifest = Join-Path $archiveRoot "khronos-api-3.1.0-crate-evidence-sha256.csv"
foreach ($path in @($archiveCsv, $archiveEvidenceCsv, $payloadCsv, $crosswalkCsv, $archiveManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required khronos_api archive evidence is missing: $path" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
if ($archiveRows.Count -ne 1) { throw "Expected exactly one khronos_api 3.1.0 archive record." }
$archive = $archiveRows[0]
if ($archive.Project -cne "slint-tokio" -or $archive.Package -cne "khronos_api" -or
    $archive.Version -cne "3.1.0" -or $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or
    $archive.ArchiveSha256 -cne $expectedChecksum -or $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ProjectLockfileCount -cne "1" -or $archive.NormalizedManifestLicense -cne "Apache-2.0" -or
    $archive.ExpectedLicenseExpression -cne "Apache-2.0" -or
    $archive.RepositoryUrl -cne "https://github.com/brendanzab/gl-rs/" -or
    $archive.SourceRepository -cne "rust-windowing/gl-rs" -or
    $archive.VcsCommit -cne "f150967b1c44ae888e6676f93f639ebc82771bdc" -or
    $archive.UpstreamPackagePath -cne "khronos_api" -or $archive.NativeBuildSignal -cne "YES" -or
    $archive.BuildScriptPresent -cne "True" -or
    $archive.BuildScriptDeclarationMode -notin @("IMPLICIT_ROOT_BUILD_RS", "EXPLICIT_BUILD_RS") -or
    $archive.ManifestIdentityStatus -cne "MATCH" -or
    $archive.PackageInputFileCount -cne "66" -or $archive.RuntimeWebGlExtensionFileCount -cne "36") {
    throw "khronos_api archive identity, checksum, build footprint or payload count mismatch."
}
$archiveCrosswalk = @(Import-Csv -LiteralPath $crosswalkCsv)
if ($archiveCrosswalk.Count -ne 1 -or $archiveCrosswalk[0].CargoLockChecksumSha256 -cne $expectedChecksum -or
    $archiveCrosswalk[0].VcsCommit -cne "f150967b1c44ae888e6676f93f639ebc82771bdc" -or
    $archiveCrosswalk[0].UpstreamPackagePath -cne "khronos_api") {
    throw "khronos_api lock/project/source crosswalk mismatch."
}
$payload = @(Import-Csv -LiteralPath $payloadCsv)
$openGlPayload = @($payload | Where-Object { $_.RelativePath -match '^api/xml/.+\.xml$' })
$eglPayload = @($payload | Where-Object { $_.RelativePath -eq "api_egl/api/egl.xml" })
$webglPayload = @($payload | Where-Object { $_.RelativePath -match '^api_webgl/' })
$anglePayload = @($payload | Where-Object { $_.RelativePath -match '^api_angle/scripts/.+\.xml$' })
$runtimeExtensions = @($payload | Where-Object Role -eq "BUILD_SCRIPT_DISCOVERED_INCLUDE_BYTES")
$template = @($payload | Where-Object Role -eq "PACKAGED_TEMPLATE_NOT_RUNTIME_EXTENSION")
$nestedPackageOnly = @($payload | Where-Object Role -eq "PACKAGE_INCLUDE_GLOB_ONLY_NOT_RUNTIME_EXTENSION")
if ($payload.Count -ne 66 -or $openGlPayload.Count -ne 3 -or $eglPayload.Count -ne 1 -or
    $webglPayload.Count -ne 57 -or $anglePayload.Count -ne 5 -or
    $runtimeExtensions.Count -ne 36 -or $template.Count -ne 1 -or $nestedPackageOnly.Count -ne 18) {
    throw "Package payload partition mismatch: OpenGL=3, EGL=1, WebGL=57, ANGLE=5, runtime WebGL=36, template=1 expected."
}
$archiveEvidence = @(Import-Csv -LiteralPath $archiveEvidenceCsv)
$archiveKinds = @(
    @{ Type = "PUBLISHED_CRATE_ARCHIVE"; Count = 1 },
    @{ Type = "PUBLISHED_PACKAGE_MANIFEST"; Count = 1 },
    @{ Type = "PUBLISHED_CARGO_VCS_PROVENANCE"; Count = 1 },
    @{ Type = "PUBLISHED_BUILD_SCRIPT"; Count = 1 },
    @{ Type = "PUBLISHED_LIBRARY_SOURCE"; Count = 1 },
    @{ Type = "PUBLISHED_README"; Count = 1 },
    @{ Type = "REGISTRY_OR_SPEC_PAYLOAD"; Count = 66 }
)
foreach ($kind in $archiveKinds) {
    if (@($archiveEvidence | Where-Object EvidenceType -eq $kind.Type).Count -ne $kind.Count) {
        throw "Archive evidence record count mismatch for $($kind.Type)."
    }
}
if (@($archiveEvidence | Where-Object EvidenceType -eq "LICENSE_OR_NOTICE_FILE").Count -ne [int]$archive.CandidateLicenseNoticeFileCount) {
    throw "Archive package license/notice candidate records do not match the summary."
}
$archiveEvidenceFiles = Assert-FileManifest $archiveRoot $archiveManifest "Published crate archive"
foreach ($record in $archiveEvidence) {
    $file = Join-Path $archiveRoot $record.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path -LiteralPath $file -PathType Leaf) -or
        (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -cne $record.Sha256.ToLowerInvariant() -or
        (Get-Item -LiteralPath $file).Length -ne [int64]$record.SizeBytes) {
        throw "Published crate evidence file hash/size mismatch: $file"
    }
}

& (Join-Path $PSScriptRoot "Export-KhronosApi310UpstreamSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $sourceRoot
if ($LASTEXITCODE -ne 0) { throw "khronos_api pinned source exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-KhronosApi310UpstreamSourceEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "khronos_api upstream source fixture failed with exit code $LASTEXITCODE." }

$sourceCsv = Join-Path $sourceRoot "khronos-api-3.1.0-source-evidence.csv"
$sourceCrosswalkCsv = Join-Path $sourceRoot "khronos-api-3.1.0-source-input-crosswalk.csv"
$contextCsv = Join-Path $sourceRoot "khronos-api-3.1.0-submodule-context.csv"
$absenceCsv = Join-Path $sourceRoot "khronos-api-3.1.0-submodule-root-license-probes.csv"
$sourceManifest = Join-Path $sourceRoot "khronos-api-3.1.0-source-sha256.csv"
foreach ($path in @($sourceCsv, $sourceCrosswalkCsv, $contextCsv, $absenceCsv, $sourceManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required khronos_api pinned source evidence is missing: $path" }
}
$sourceRecords = @(Import-Csv -LiteralPath $sourceCsv)
$gitlinks = @($sourceRecords | Where-Object EvidenceType -eq "PINNED_GIT_SUBMODULE_LINK")
$payloadRecords = @($sourceRecords | Where-Object EvidenceType -eq "PINNED_PACKAGE_SPEC_OR_REGISTRY_INPUT")
$contextRecords = @($sourceRecords | Where-Object EvidenceType -eq "SUBMODULE_README_OR_LICENSE_CONTEXT")
$parentRecords = @($sourceRecords | Where-Object EvidenceType -in @(
    "GIT_SUBMODULE_CONFIGURATION", "WORKSPACE_MANIFEST", "PARENT_REPOSITORY_LICENSE_CONTEXT",
    "PACKAGE_MANIFEST", "PACKAGE_README", "PACKAGE_BUILD_SCRIPT", "PACKAGE_LIBRARY_SOURCE"
))
if ($sourceRecords.Count -ne 82 -or $parentRecords.Count -ne 7 -or $gitlinks.Count -ne 4 -or
    $payloadRecords.Count -ne 66 -or $contextRecords.Count -ne 5) {
    throw "Source evidence records must be 7 parent, 4 gitlinks, 66 payload sources and 5 context sources."
}
$sourceCrosswalk = @(Import-Csv -LiteralPath $sourceCrosswalkCsv)
$openGl = @($sourceCrosswalk | Where-Object SourceRepository -eq "KhronosGroup/OpenGL-Registry")
$egl = @($sourceCrosswalk | Where-Object SourceRepository -eq "KhronosGroup/EGL-Registry")
$webgl = @($sourceCrosswalk | Where-Object SourceRepository -eq "KhronosGroup/WebGL")
$angle = @($sourceCrosswalk | Where-Object SourceRepository -eq "google/angle")
if ($sourceCrosswalk.Count -ne 66 -or @($sourceCrosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0 -or
    $openGl.Count -ne 3 -or $egl.Count -ne 1 -or $webgl.Count -ne 57 -or $angle.Count -ne 5) {
    throw "Archive-to-pinned-source byte crosswalk failed."
}
if (@($openGl | Where-Object LicenseSignal -eq "INLINE_APACHE_2_0_TERMS").Count -ne 3 -or
    @($egl | Where-Object LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID").Count -ne 1 -or
    @($webgl | Where-Object { $_.SourcePath -match '\.idl$' -and $_.LicenseSignal -eq "INLINE_PERMISSION_NOTICE_NO_SPDX_ID" }).Count -ne 2 -or
    @($angle | Where-Object { $_.SourcePath -in @("scripts/gl_angle_ext.xml", "scripts/egl_angle_ext.xml") -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_REFERENCE" }).Count -ne 2) {
    throw "File-level registry/specification notice signals changed."
}
if (@($contextRecords | Where-Object { $_.SourceRepository -eq "google/angle" -and $_.SourcePath -eq "LICENSE" -and $_.LicenseSignal -eq "BSD_STYLE_LICENSE_TERMS" }).Count -ne 1 -or
    @($contextRecords | Where-Object { $_.SourceRepository -eq "google/angle" -and $_.SourcePath -eq "AUTHORS" }).Count -ne 1) {
    throw "Pinned ANGLE BSD-style LICENSE or AUTHORS context is missing."
}
$absence = @(Import-Csv -LiteralPath $absenceCsv)
if ($absence.Count -ne 21 -or @($absence | Where-Object Status -ne "ABSENT").Count -ne 0) {
    throw "Expected 21 exact root-level license/notice absence probes."
}
$expectedGitlinks = @{
    "KhronosGroup/OpenGL-Registry" = "85d924a5165e7206f4c73c8c10307658dc2bbe10"
    "KhronosGroup/EGL-Registry" = "b6b558e7042d67fc7543383bb0e13a075f21d8ab"
    "KhronosGroup/WebGL" = "c987f075bfdca44119175c41f547d849c08983a3"
    "google/angle" = "7403dd2cd3764fe96660fe09892e764e9ae1dbca"
}
foreach ($item in $gitlinks) {
    if ($expectedGitlinks[$item.SourceRepository] -cne $item.SourceCommit) {
        throw "Pinned submodule gitlink mismatch for $($item.SourceRepository)."
    }
}
$sourceEvidenceFiles = Assert-FileManifest $sourceRoot $sourceManifest "Pinned upstream source"
Write-Host "[PASS] khronos_api 3.1.0 archive SHA-256 matches Cargo.lock and exact package metadata."
Write-Host "[PASS] Published crate contains 66 registry/spec inputs with 36 runtime WebGL extension XML files."
Write-Host "[PASS] All 66 packaged payload files match pinned upstream submodule source bytes."
Write-Host "[PASS] Parent sources, four submodule gitlinks, notice signals and 21 root-license probes are verified."
Write-Host "[PASS] Archive manifest entries=$archiveEvidenceFiles; source manifest entries=$sourceEvidenceFiles."
Write-Host "[PASS] Package-review rows remain OPEN; this evidence is not legal clearance."

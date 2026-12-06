[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ReleaseTag = "webrtc-a545de4"
$AssetName = "webrtc-win-x64-release.zip"
$TargetTriple = "win-x64-release"
$ArchiveUrl = "https://github.com/livekit/rust-sdks/releases/download/$ReleaseTag/$AssetName"
$ExpectedSha256 = "862403fcb248c7d8803487e4c22b8821c6130e89100cb9c69be95ef45ff46146"
$ExpectedArchiveSize = 114348165

if ($env:LK_DEBUG_WEBRTC -eq "true") {
    throw "LK_DEBUG_WEBRTC=true selects a different, unverified debug archive. This workflow only permits the pinned Windows x64 Release archive."
}

$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$downloadDirectory = Join-Path $OutputDirectory "download"
$extractDirectory = Join-Path $OutputDirectory "extracted"
$archivePath = Join-Path $downloadDirectory $AssetName
$manifestPath = Join-Path $OutputDirectory "native-webrtc-archive-members.csv"
$summaryPath = Join-Path $OutputDirectory "native-webrtc-archive-summary.md"

New-Item -ItemType Directory -Path $downloadDirectory -Force | Out-Null
New-Item -ItemType Directory -Path $extractDirectory -Force | Out-Null

Write-Host "Downloading pinned LiveKit WebRTC asset: $ArchiveUrl"
Invoke-WebRequest -Uri $ArchiveUrl -OutFile $archivePath -MaximumRedirection 10

$archiveInfo = Get-Item -LiteralPath $archivePath
if ([int64]$archiveInfo.Length -ne $ExpectedArchiveSize) {
    throw "WebRTC archive size mismatch before extraction. Expected $ExpectedArchiveSize bytes; received $($archiveInfo.Length) bytes. Asset: $AssetName"
}

$actualSha256 = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant()
if ($actualSha256 -ne $ExpectedSha256) {
    throw "WebRTC archive SHA-256 mismatch. Expected $ExpectedSha256; received $actualSha256. The archive was not extracted."
}

Write-Host "[PASS] WebRTC archive size and SHA-256 verified before extraction."

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (Test-Path -LiteralPath $extractDirectory) {
    Remove-Item -LiteralPath $extractDirectory -Recurse -Force
}
New-Item -ItemType Directory -Path $extractDirectory -Force | Out-Null

$stagingRoot = [System.IO.Path]::GetFullPath($extractDirectory)
$rootPrefix = $stagingRoot.TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
$webrtcRoot = Join-Path $stagingRoot $TargetTriple
$zip = [System.IO.Compression.ZipFile]::OpenRead($archivePath)
$records = New-Object System.Collections.Generic.List[object]
$seenMembers = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

try {
    foreach ($entry in $zip.Entries) {
        $entryPath = $entry.FullName.Replace("/", "\")
        if ([string]::IsNullOrWhiteSpace($entryPath)) {
            continue
        }

        $isDirectory = $entry.FullName.EndsWith("/") -or $entry.FullName.EndsWith("\")
        $relativePath = $entryPath.TrimEnd([char]'\')
        if ([string]::IsNullOrWhiteSpace($relativePath) -or
            [System.IO.Path]::IsPathRooted($relativePath) -or
            $relativePath -match '^[A-Za-z]:' -or
            $relativePath.Contains(":") -or
            $relativePath.Contains([char]0)) {
            throw "Unsafe WebRTC ZIP member path rejected: '$($entry.FullName)'"
        }

        $segments = @($relativePath -split '\\')
        if ($segments.Count -eq 0 -or @($segments | Where-Object { $_ -in @("", ".", "..") }).Count -gt 0) {
            throw "Unsafe WebRTC ZIP member path rejected: '$($entry.FullName)'"
        }
        if ($segments[0] -ne $TargetTriple) {
            throw "Unexpected WebRTC ZIP root. Expected '$TargetTriple', found '$($segments[0])' in '$($entry.FullName)'."
        }

        $destinationPath = [System.IO.Path]::GetFullPath((Join-Path $stagingRoot $relativePath))
        if (-not $destinationPath.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "WebRTC ZIP member escaped the extraction directory: '$($entry.FullName)'"
        }

        if ($isDirectory) {
            New-Item -ItemType Directory -Path $destinationPath -Force | Out-Null
            continue
        }

        $unixFileType = ([int64]$entry.ExternalAttributes -shr 16) -band 0xF000
        if ($unixFileType -eq 0xA000) {
            throw "Symbolic-link ZIP entries are not accepted: '$($entry.FullName)'"
        }

        if (-not $seenMembers.Add($relativePath)) {
            throw "Duplicate WebRTC ZIP member path rejected: '$relativePath'"
        }

        $parentDirectory = Split-Path -Parent $destinationPath
        New-Item -ItemType Directory -Path $parentDirectory -Force | Out-Null

        $sourceStream = $entry.Open()
        $destinationStream = [System.IO.File]::Create($destinationPath)
        try {
            $sourceStream.CopyTo($destinationStream)
        }
        finally {
            $destinationStream.Dispose()
            $sourceStream.Dispose()
        }

        $targetRelativePath = $relativePath.Substring($TargetTriple.Length).TrimStart([char]'\')
        $records.Add([pscustomobject]@{
            ReleaseTag = $ReleaseTag
            AssetName = $AssetName
            DownloadUrl = $ArchiveUrl
            TargetTriple = $TargetTriple
            ArchiveSha256 = $actualSha256
            MemberPath = $relativePath.Replace("\", "/")
            TargetRelativePath = $targetRelativePath.Replace("\", "/")
            MemberSizeBytes = [int64]$entry.Length
            CompressedSizeBytes = [int64]$entry.CompressedLength
            MemberSha256 = (Get-FileHash -LiteralPath $destinationPath -Algorithm SHA256).Hash.ToLowerInvariant()
        })
    }
}
finally {
    $zip.Dispose()
}

if (-not (Test-Path -LiteralPath $webrtcRoot -PathType Container)) {
    throw "Expected target directory '$TargetTriple' was not present in the verified WebRTC ZIP."
}

$memberMap = @{}
foreach ($record in $records) {
    $memberMap[$record.TargetRelativePath.ToLowerInvariant()] = $true
}
$requiredMembers = @(
    "webrtc.ninja",
    "desktop_capture.ninja",
    "args.gn",
    "LICENSE.md",
    "lib/webrtc.lib"
)
foreach ($requiredMember in $requiredMembers) {
    if (-not $memberMap.ContainsKey($requiredMember.ToLowerInvariant())) {
        throw "Verified WebRTC archive is missing a required build or license member: '$requiredMember'."
    }
}
if (@($records | Where-Object { $_.TargetRelativePath -like "include/*" }).Count -eq 0) {
    throw "Verified WebRTC archive contains no include/ files."
}

$records |
    Sort-Object MemberPath |
    Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

$totalUncompressedBytes = [int64](($records | Measure-Object -Property MemberSizeBytes -Sum).Sum)
$summaryLines = @(
    "# Verified LiveKit WebRTC Native Archive",
    "",
    "- Release tag: $ReleaseTag",
    "- Asset: $AssetName",
    "- Target: $TargetTriple",
    "- Download URL: $ArchiveUrl",
    "- Archive size: $($archiveInfo.Length) bytes",
    "- Archive SHA-256: $actualSha256",
    "- Extracted file members: $($records.Count)",
    "- Total uncompressed file bytes: $totalUncompressedBytes",
    "- Member manifest: native-webrtc-archive-members.csv",
    "",
    "The archive digest and expected size were verified before ZIP extraction. Every regular file member was extracted below the target directory and recorded with its path, compressed and uncompressed sizes, and SHA-256.",
    "",
    "This manifest records the contents of the pinned archive. It is not a legal approval, complete upstream third-party notice determination, or proof of the complete executable runtime dependency closure."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$env:LK_CUSTOM_WEBRTC = $webrtcRoot
if (-not [string]::IsNullOrWhiteSpace($env:GITHUB_ENV)) {
    Add-Content -LiteralPath $env:GITHUB_ENV -Value "LK_CUSTOM_WEBRTC=$webrtcRoot" -Encoding UTF8
}

Write-Host "[PASS] Extracted $($records.Count) verified WebRTC files."
Write-Host "Archive SHA-256: $actualSha256"
Write-Host "Member manifest: $manifestPath"
Write-Host "LK_CUSTOM_WEBRTC=$webrtcRoot"

[CmdletBinding()]
param(
    [string]$OutputDirectory,
    [string]$SourceRoot,
    [string]$ExpectedSourceManifestPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$SourceRepository = "livekit/rust-sdks"
$SourceCommit = "2a6809013a85f75f3bc3e8767213059e7634f59e"
$SourceTag = "livekit/v0.12.2"

# Production capture reads exact file bytes from the immutable Git commit object
# store. This avoids a second raw.githubusercontent.com request for every file.
if ([string]::IsNullOrWhiteSpace($SourceRoot)) {
    Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
    if (-not (Get-Command Get-PinnedGitSourceFile -ErrorAction SilentlyContinue) -or
        -not (Get-Command Clear-PinnedGitSourceStores -ErrorAction SilentlyContinue)) {
        throw "Pinned Git source evidence helper did not import."
    }
}

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-livekit-workspace-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if ([string]::IsNullOrWhiteSpace($SourceRoot)) {
    $SourceRoot = ""
} else {
    $SourceRoot = [System.IO.Path]::GetFullPath($SourceRoot)
}

$expectedFiles = @(
    [pscustomobject]@{ Path = "Cargo.toml"; EvidenceType = "WORKSPACE_MANIFEST"; ExpectedGitBlobSha1 = "376a64f9d74c2dd8cfb68361d2798b0ae55476b8"; ExpectedSizeBytes = 4208; PackageName = ""; PackageVersion = "" },
    [pscustomobject]@{ Path = "LICENSE"; EvidenceType = "WORKSPACE_LICENSE"; ExpectedGitBlobSha1 = "261eeb9e9f8b2b4b0d119366dda99c6fd7d35c64"; ExpectedSizeBytes = 11357; PackageName = ""; PackageVersion = "" },
    [pscustomobject]@{ Path = "NOTICE"; EvidenceType = "WORKSPACE_NOTICE"; ExpectedGitBlobSha1 = "692adc99215eab510e2f4617a132cdcdb5cda026"; ExpectedSizeBytes = 553; PackageName = ""; PackageVersion = "" },
    [pscustomobject]@{ Path = "device-info/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "af3e412c1f88c6f10920d7beefef85bb5604933f"; ExpectedSizeBytes = 877; PackageName = "device-info"; PackageVersion = "0.1.1" },
    [pscustomobject]@{ Path = "libwebrtc/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "95e72858d0ac93652ce188655b6d5826e4467190"; ExpectedSizeBytes = 1914; PackageName = "libwebrtc"; PackageVersion = "0.4.2" },
    [pscustomobject]@{ Path = "livekit/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "f78065aeb277c21889163abba0859f6d7dde9e9b"; ExpectedSizeBytes = 3608; PackageName = "livekit"; PackageVersion = "0.12.2" },
    [pscustomobject]@{ Path = "livekit-common/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "454cef8b1a94f3f13293d7f802bacd4156e90512"; ExpectedSizeBytes = 866; PackageName = "livekit-common"; PackageVersion = "0.2.1" },
    [pscustomobject]@{ Path = "livekit-data-stream/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "4fb72a2a23d25eea9e41d33543b060c162a01d88"; ExpectedSizeBytes = 1370; PackageName = "livekit-data-stream"; PackageVersion = "0.3.1" },
    [pscustomobject]@{ Path = "livekit-datatrack/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "bb27014dec498e163cceb78a6dfdc649cf5116a7"; ExpectedSizeBytes = 1476; PackageName = "livekit-datatrack"; PackageVersion = "0.3.1" },
    [pscustomobject]@{ Path = "livekit-net/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "879af7bb417e58c078a4bdf97c03017752c973d7"; ExpectedSizeBytes = 3297; PackageName = "livekit-net"; PackageVersion = "0.2.0" },
    [pscustomobject]@{ Path = "livekit-protocol/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "1a0fb1c7232b2d8507c072f89c0083c408a905b3"; ExpectedSizeBytes = 490; PackageName = "livekit-protocol"; PackageVersion = "0.10.0" },
    [pscustomobject]@{ Path = "livekit-region/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "c9c02a906c538adb254deaedc3b88a644476bd16"; ExpectedSizeBytes = 506; PackageName = "livekit-region"; PackageVersion = "0.1.2" },
    [pscustomobject]@{ Path = "livekit-rpc/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "586da4e356ec6c8b309a828cbe6b0464f9805fb0"; ExpectedSizeBytes = 935; PackageName = "livekit-rpc"; PackageVersion = "0.4.1" },
    [pscustomobject]@{ Path = "livekit-signaling/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "84f6eabf8795eb45ef01175788d5494b9a55f944"; ExpectedSizeBytes = 1962; PackageName = "livekit-signaling"; PackageVersion = "0.4.0" },
    [pscustomobject]@{ Path = "webrtc-sys/build/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "824ea98662254af118f0600f0620e2e99eb65a08"; ExpectedSizeBytes = 498; PackageName = "webrtc-sys-build"; PackageVersion = "0.3.21" }
)

if (-not [string]::IsNullOrWhiteSpace($ExpectedSourceManifestPath)) {
    if (-not (Test-Path -LiteralPath $ExpectedSourceManifestPath -PathType Leaf)) {
        throw "Expected source manifest not found: $ExpectedSourceManifestPath"
    }
    $expectedFiles = @(Import-Csv -LiteralPath $ExpectedSourceManifestPath)
}
if ($expectedFiles.Count -lt 4) {
    throw "Expected at least a workspace manifest, LICENSE, NOTICE and one package manifest."
}

function Get-Sha256Bytes {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    $algorithm = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ([System.BitConverter]::ToString($algorithm.ComputeHash($Bytes))).Replace("-", "").ToLowerInvariant()
    }
    finally {
        $algorithm.Dispose()
    }
}

function Get-GitBlobSha1 {
    param([Parameter(Mandatory = $true)][byte[]]$ContentBytes)
    $prefix = [System.Text.Encoding]::ASCII.GetBytes(("blob {0}" -f $ContentBytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $ContentBytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($ContentBytes, 0, $payload, $prefix.Length, $ContentBytes.Length)
    $algorithm = [System.Security.Cryptography.SHA1]::Create()
    try {
        return ([System.BitConverter]::ToString($algorithm.ComputeHash($payload))).Replace("-", "").ToLowerInvariant()
    }
    finally {
        $algorithm.Dispose()
    }
}

function Assert-SafeRelativePath {
    param([Parameter(Mandatory = $true)][string]$Path)
    $normalized = $Path.Replace("\", "/")
    if (
        [string]::IsNullOrWhiteSpace($normalized) -or
        $normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":")
    ) {
        throw "Unsafe upstream source path '$Path'."
    }
}

$records = New-Object System.Collections.Generic.List[object]
$evidenceRoot = Join-Path $OutputDirectory "livekit-workspace-source-evidence"
New-Item -ItemType Directory -Path $evidenceRoot -Force | Out-Null
$downloadRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-livekit-upstream-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $downloadRoot -Force | Out-Null

try {
    foreach ($expected in $expectedFiles) {
        $relativePath = [string]$expected.Path
        Assert-SafeRelativePath -Path $relativePath
        $sourcePath = Join-Path $downloadRoot $relativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        New-Item -ItemType Directory -Path (Split-Path -Parent $sourcePath) -Force | Out-Null

        if ([string]::IsNullOrWhiteSpace($SourceRoot)) {
            $sourceRecord = Get-PinnedGitSourceFile -Repository $SourceRepository -Commit $SourceCommit -Path $relativePath -Destination $sourcePath
            $sourceUrl = [string]$sourceRecord.RawUrl
        }
        else {
            $fixturePath = Join-Path $SourceRoot $relativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
            if (-not (Test-Path -LiteralPath $fixturePath -PathType Leaf)) {
                throw "Expected source fixture file is missing: $fixturePath"
            }
            Copy-Item -LiteralPath $fixturePath -Destination $sourcePath -Force
            $sourceUrl = "fixture://$relativePath"
        }

        $bytes = [System.IO.File]::ReadAllBytes($sourcePath)
        $sizeBytes = [int64]$bytes.Length
        $gitBlobSha1 = Get-GitBlobSha1 -ContentBytes $bytes
        $sha256 = Get-Sha256Bytes -Bytes $bytes
        if ($sizeBytes -ne [int64]$expected.ExpectedSizeBytes) {
            throw "Source size mismatch for '$relativePath'. Expected $($expected.ExpectedSizeBytes); received $sizeBytes."
        }
        if ($gitBlobSha1 -cne [string]$expected.ExpectedGitBlobSha1) {
            throw "Git blob SHA-1 mismatch for '$relativePath'. Expected $($expected.ExpectedGitBlobSha1); received $gitBlobSha1."
        }

        $text = [System.Text.UTF8Encoding]::new($false, $true).GetString($bytes)
        if ([string]$expected.EvidenceType -eq "WORKSPACE_MANIFEST") {
            $workspacePackage = [regex]::Match($text, '(?ms)^\[workspace\.package\]\s*(?<body>.*?)(?=^\[|\z)')
            if (-not $workspacePackage.Success -or -not [regex]::IsMatch($workspacePackage.Groups["body"].Value, '(?m)^\s*license\s*=\s*"Apache-2\.0"\s*$')) {
                throw "Pinned root workspace manifest does not declare Apache-2.0 under [workspace.package]."
            }
        }
        elseif ([string]$expected.EvidenceType -eq "PACKAGE_MANIFEST") {
            $nameMatch = [regex]::Match($text, '(?m)^\s*name\s*=\s*"([^"]+)"\s*$')
            $versionMatch = [regex]::Match($text, '(?m)^\s*version\s*=\s*"([^"]+)"\s*$')
            $workspaceLicense = [regex]::IsMatch($text, '(?m)^\s*license\.workspace\s*=\s*true\s*$')
            $literalLicense = [regex]::IsMatch($text, '(?m)^\s*license\s*=\s*"Apache-2\.0"\s*$')
            if (
                -not $nameMatch.Success -or
                -not $versionMatch.Success -or
                $nameMatch.Groups[1].Value -cne [string]$expected.PackageName -or
                $versionMatch.Groups[1].Value -cne [string]$expected.PackageVersion -or
                (-not $workspaceLicense -and -not $literalLicense)
            ) {
                throw "Pinned member manifest identity or license inheritance mismatch for '$relativePath'."
            }
            $expected | Add-Member -NotePropertyName WorkspaceLicenseInherited -NotePropertyValue ([string]$workspaceLicense) -Force
        }

        $destination = Join-Path $evidenceRoot $relativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        Copy-Item -LiteralPath $sourcePath -Destination $destination -Force

        $records.Add([pscustomobject]@{
            SourceRepository = $SourceRepository
            SourceTag = $SourceTag
            SourceCommit = $SourceCommit
            SourcePath = $relativePath
            SourceUrl = $sourceUrl
            EvidenceType = [string]$expected.EvidenceType
            PackageName = [string]$expected.PackageName
            PackageVersion = [string]$expected.PackageVersion
            ExpectedGitBlobSha1 = [string]$expected.ExpectedGitBlobSha1
            ActualGitBlobSha1 = $gitBlobSha1
            SizeBytes = $sizeBytes
            Sha256 = $sha256
            WorkspaceLicenseInherited = if ($expected.PSObject.Properties.Name -contains "WorkspaceLicenseInherited") { [string]$expected.WorkspaceLicenseInherited } else { "" }
        })
    }
}
finally {
    if ([string]::IsNullOrWhiteSpace($SourceRoot)) {
        Clear-PinnedGitSourceStores
    }
    if (Test-Path -LiteralPath $downloadRoot) {
        Remove-Item -LiteralPath $downloadRoot -Recurse -Force
    }
}

$workspaceCount = @($records | Where-Object { $_.EvidenceType -eq "WORKSPACE_MANIFEST" }).Count
$licenseCount = @($records | Where-Object { $_.EvidenceType -eq "WORKSPACE_LICENSE" }).Count
$noticeCount = @($records | Where-Object { $_.EvidenceType -eq "WORKSPACE_NOTICE" }).Count
$packageManifests = @($records | Where-Object { $_.EvidenceType -eq "PACKAGE_MANIFEST" })
if ($workspaceCount -ne 1 -or $licenseCount -ne 1 -or $noticeCount -ne 1 -or $packageManifests.Count -lt 1) {
    throw "Expected exactly one workspace manifest, one LICENSE, one NOTICE and at least one member manifest."
}
$inheritedCount = @($packageManifests | Where-Object { $_.WorkspaceLicenseInherited -eq "True" }).Count
$literalCount = $packageManifests.Count - $inheritedCount

$recordsPath = Join-Path $OutputDirectory "livekit-workspace-source-evidence-files.csv"
$summaryPath = Join-Path $OutputDirectory "livekit-workspace-source-summary.md"
$manifestPath = Join-Path $OutputDirectory "livekit-workspace-source-sha256.csv"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8

$summaryLines = @(
    "# P0.28 LiveKit Rust SDK Workspace License Provenance",
    "",
    "- Upstream repository: $SourceRepository",
    "- Versioned tag: $SourceTag",
    "- Immutable commit: $SourceCommit",
    "- Captured source files: $($records.Count)",
    "- Root Apache-2.0 workspace manifest: $workspaceCount",
    "- Root LICENSE files: $licenseCount",
    "- Root NOTICE files: $noticeCount",
    "- Package manifests with license.workspace = true: $inheritedCount",
    "- Package manifests with literal license expression: $literalCount",
    "",
    "## Member manifest identities",
    ""
)
foreach ($record in $packageManifests) {
    $summaryLines += "- $($record.PackageName) $($record.PackageVersion): $($record.SourcePath), Git blob $($record.ActualGitBlobSha1), SHA-256 $($record.Sha256), workspace inheritance $($record.WorkspaceLicenseInherited)"
}
$summaryLines += @(
    "",
    "## Evidence limits",
    "",
    "These are upstream workspace source files at the exact version tag commit. The root LICENSE and NOTICE are recorded as separate workspace provenance evidence; they are not files claimed to be present inside the published .crate archives. P0.27 records the actual published archive contents separately.",
    "",
    "The source mapping supports provenance for workspace-level license declarations. It does not establish whether every crate archive includes all applicable notices, whether separately fetched native/WebRTC payloads are covered, or whether distribution obligations have been satisfied. All P0.17 queue rows remain OPEN pending human scope review."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$hashRows = New-Object System.Collections.Generic.List[object]
$allFiles = @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object {
    $_.FullName -ne $manifestPath
} | Sort-Object FullName)
foreach ($file in $allFiles) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $hashRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$hashRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Read $($records.Count) upstream files from the immutable Git object store at $SourceCommit."
Write-Host "[PASS] Matched every source file's byte size and Git blob SHA-1 to the pinned tree."
Write-Host "[PASS] Verified root workspace Apache-2.0 declaration and $($packageManifests.Count) package manifest identities."
Write-Host "[PASS] Captured root LICENSE and NOTICE as separate workspace evidence."
Write-Host "[PASS] Independently hashed $($hashRows.Count) workspace source artifact files."

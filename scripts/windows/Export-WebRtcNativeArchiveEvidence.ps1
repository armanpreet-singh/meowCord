[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$SourceDirectory,

    [Parameter(Mandatory = $true)]
    [string]$ArchiveManifestPath,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$SourceDirectory = [System.IO.Path]::GetFullPath($SourceDirectory)
$ArchiveManifestPath = [System.IO.Path]::GetFullPath($ArchiveManifestPath)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

if (-not (Test-Path -LiteralPath $SourceDirectory -PathType Container)) {
    throw "Verified WebRTC source directory does not exist: $SourceDirectory"
}
if (-not (Test-Path -LiteralPath $ArchiveManifestPath -PathType Leaf)) {
    throw "P0.19 archive member manifest does not exist: $ArchiveManifestPath"
}

$manifestRecords = @(Import-Csv -LiteralPath $ArchiveManifestPath)
if ($manifestRecords.Count -eq 0) {
    throw "P0.19 archive member manifest contains no file records."
}

$archiveHashes = @($manifestRecords | Select-Object -ExpandProperty ArchiveSha256 -Unique)
if ($archiveHashes.Count -ne 1 -or [string]::IsNullOrWhiteSpace($archiveHashes[0])) {
    throw "Archive manifest must contain exactly one non-empty archive SHA-256 value."
}

$licenseCandidateRoot = Join-Path $OutputDirectory "notice-candidates"
New-Item -ItemType Directory -Path $licenseCandidateRoot -Force | Out-Null

$licenseRecords = New-Object System.Collections.Generic.List[object]
$seenPaths = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

$allowedTextExtensions = @(
    "", ".txt", ".md", ".rst", ".html", ".htm", ".xml", ".json",
    ".csv", ".yaml", ".yml", ".toml", ".adoc"
)

foreach ($entry in $manifestRecords) {
    $relativePath = ([string]$entry.TargetRelativePath).Replace("/", "\")
    if ([string]::IsNullOrWhiteSpace($relativePath)) {
        continue
    }

    $sourcePath = [System.IO.Path]::GetFullPath((Join-Path $SourceDirectory $relativePath))
    $sourceRoot = $SourceDirectory.TrimEnd([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
    if (-not $sourcePath.StartsWith($sourceRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Archive manifest path escapes the verified WebRTC directory: $relativePath"
    }
    if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
        throw "Archive manifest member is missing from the verified WebRTC directory: $relativePath"
    }

    $fileName = [System.IO.Path]::GetFileName($relativePath)
    $extension = [System.IO.Path]::GetExtension($fileName).ToLowerInvariant()
    $pathHasLegalDirectory = $relativePath -match '(?i)(^|[\\/])(licenses?|notices?|third_party|third-party|legal)([\\/]|$)'
    $nameLooksLikeLegalMaterial = $fileName -match '(?i)(license|licence|copying|copyright|notice|patent|authors|contributors|third[-_ ]party|acknowledg(e)?ments?)'
    $supportingThirdPartyReadme = ($pathHasLegalDirectory -and $fileName -match '(?i)^readme([._-].*)?$')

    if (($nameLooksLikeLegalMaterial -or $supportingThirdPartyReadme) -and $extension -in $allowedTextExtensions) {
        if (-not $seenPaths.Add($relativePath)) {
            throw "Duplicate notice candidate path in archive manifest: $relativePath"
        }

        $actualSize = [int64](Get-Item -LiteralPath $sourcePath).Length
        $actualHash = (Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash.ToLowerInvariant()
        $manifestHash = ([string]$entry.MemberSha256).ToLowerInvariant()
        if ($actualSize -ne [int64]$entry.MemberSizeBytes -or $actualHash -ne $manifestHash) {
            throw "Notice candidate differs from the P0.19 archive manifest: $relativePath"
        }

        $destinationRelative = $relativePath
        $destinationPath = [System.IO.Path]::GetFullPath((Join-Path $licenseCandidateRoot $destinationRelative))
        $candidateRootPrefix = $licenseCandidateRoot.TrimEnd([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar
        if (-not $destinationPath.StartsWith($candidateRootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Notice candidate destination escaped the output directory: $relativePath"
        }

        New-Item -ItemType Directory -Path (Split-Path -Parent $destinationPath) -Force | Out-Null
        Copy-Item -LiteralPath $sourcePath -Destination $destinationPath -Force
        $copyHash = (Get-FileHash -LiteralPath $destinationPath -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($copyHash -ne $actualHash) {
            throw "Copied notice candidate hash mismatch: $relativePath"
        }

        $candidateKind = "license-or-notice-name"
        if ($supportingThirdPartyReadme -and -not $nameLooksLikeLegalMaterial) {
            $candidateKind = "third-party-directory-readme"
        }

        [void]$licenseRecords.Add([pscustomobject]@{
            ReleaseTag = [string]$entry.ReleaseTag
            AssetName = [string]$entry.AssetName
            ArchiveSha256 = [string]$entry.ArchiveSha256
            TargetTriple = [string]$entry.TargetTriple
            ArchiveMemberPath = [string]$entry.MemberPath
            TargetRelativePath = [string]$entry.TargetRelativePath
            CandidateKind = $candidateKind
            SizeBytes = $actualSize
            Sha256 = $actualHash
            CopiedPath = $destinationPath
        })
    }
}

if ($licenseRecords.Count -eq 0) {
    throw "No license, notice, patent or third-party attribution candidate files were identified in the verified WebRTC archive."
}

$licenseCsvPath = Join-Path $OutputDirectory "native-webrtc-notice-candidates.csv"
$licenseRecords |
    Sort-Object TargetRelativePath |
    Export-Csv -LiteralPath $licenseCsvPath -NoTypeInformation -Encoding UTF8

$libraryPath = Join-Path $SourceDirectory "lib/webrtc.lib"
if (-not (Test-Path -LiteralPath $libraryPath -PathType Leaf)) {
    throw "The pinned WebRTC static library is missing: $libraryPath"
}

$libraryManifestRow = @(
    $manifestRecords |
        Where-Object { $_.TargetRelativePath -eq "lib/webrtc.lib" } |
        Select-Object -First 1
)
if ($libraryManifestRow.Count -ne 1) {
    throw "The P0.19 member manifest does not contain exactly one lib/webrtc.lib record."
}

$libraryInfo = Get-Item -LiteralPath $libraryPath
$libraryHash = (Get-FileHash -LiteralPath $libraryPath -Algorithm SHA256).Hash.ToLowerInvariant()
if ([int64]$libraryInfo.Length -ne [int64]$libraryManifestRow[0].MemberSizeBytes -or
    $libraryHash -ne ([string]$libraryManifestRow[0].MemberSha256).ToLowerInvariant()) {
    throw "lib/webrtc.lib size or SHA-256 differs from the verified archive member manifest."
}

$libraryToolCommand = Get-Command "lib.exe" -ErrorAction SilentlyContinue
$libraryToolPath = $null
if ($null -ne $libraryToolCommand) {
    $libraryToolPath = $libraryToolCommand.Source
}
if ([string]::IsNullOrWhiteSpace($libraryToolPath)) {
    $programFilesX86 = [Environment]::GetFolderPath("ProgramFilesX86")
    $vswherePath = Join-Path $programFilesX86 "Microsoft Visual Studio/Installer/vswhere.exe"
    if (Test-Path -LiteralPath $vswherePath -PathType Leaf) {
        $installationPath = (& $vswherePath -latest -products "*" -property installationPath | Select-Object -First 1)
        if (-not [string]::IsNullOrWhiteSpace($installationPath)) {
            $msvcRoot = Join-Path $installationPath "VC/Tools/MSVC"
            if (Test-Path -LiteralPath $msvcRoot -PathType Container) {
                $toolCandidates = @(
                    Get-ChildItem -LiteralPath $msvcRoot -Directory |
                        Sort-Object Name -Descending |
                        ForEach-Object {
                            Join-Path $_.FullName "bin/Hostx64/x64/lib.exe"
                        } |
                        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf }
                )
                if ($toolCandidates.Count -gt 0) {
                    $libraryToolPath = $toolCandidates[0]
                }
            }
        }
    }
}
if ([string]::IsNullOrWhiteSpace($libraryToolPath) -or -not (Test-Path -LiteralPath $libraryToolPath -PathType Leaf)) {
    throw "lib.exe was not found. The MSVC static-library member inventory cannot be generated."
}

# /LIST is a LIB.exe option, not a DUMPBIN option. DUMPBIN silently ignores it
# (LNK4044) and prints a PE summary, which is not an archive member inventory.
$libraryListingOutput = @(& $libraryToolPath /nologo /LIST $libraryPath 2>&1)
$libraryListingExitCode = $LASTEXITCODE
if ($libraryListingExitCode -ne 0) {
    $diagnostics = ($libraryListingOutput | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine
    throw "lib.exe /LIST failed for lib/webrtc.lib with exit code $libraryListingExitCode. $diagnostics"
}

$libraryMemberNames = New-Object System.Collections.Generic.List[string]
foreach ($line in $libraryListingOutput) {
    $memberLine = $line.ToString().Trim().Trim('"')
    if ([string]::IsNullOrWhiteSpace($memberLine)) {
        continue
    }

    $memberLeaf = [System.IO.Path]::GetFileName($memberLine)
    if ($memberLeaf -match '(?i)\.obj$') {
        $libraryMemberNames.Add($memberLine)
    }
}
if ($libraryMemberNames.Count -eq 0) {
    $diagnostics = ($libraryListingOutput | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine
    throw "lib.exe /LIST returned successfully but no .obj archive members were identified. Output: $diagnostics"
}

$libraryListingText = ($libraryListingOutput | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine
$libraryMembersPath = Join-Path $OutputDirectory "webrtc-static-library-members.txt"
Set-Content -LiteralPath $libraryMembersPath -Value $libraryListingText -Encoding UTF8

$staticLibraryCsvPath = Join-Path $OutputDirectory "webrtc-static-library-info.csv"
[pscustomobject]@{
    ReleaseTag = [string]$libraryManifestRow[0].ReleaseTag
    AssetName = [string]$libraryManifestRow[0].AssetName
    TargetTriple = [string]$libraryManifestRow[0].TargetTriple
    ArchiveSha256 = [string]$libraryManifestRow[0].ArchiveSha256
    ArchiveMemberPath = [string]$libraryManifestRow[0].MemberPath
    FileName = [System.IO.Path]::GetFileName($libraryPath)
    SizeBytes = [int64]$libraryInfo.Length
    Sha256 = $libraryHash
    InspectionTool = "lib /nologo /LIST"
    InspectionToolPath = $libraryToolPath
    ArchiveMemberCount = $libraryMemberNames.Count
    RawMemberListing = $libraryMembersPath
} | Export-Csv -LiteralPath $staticLibraryCsvPath -NoTypeInformation -Encoding UTF8

$summaryPath = Join-Path $OutputDirectory "native-webrtc-notice-and-library-summary.md"
$summary = @(
    "# WebRTC Native Archive Notice and Static Library Evidence",
    "",
    "- Release tag: $($libraryManifestRow[0].ReleaseTag)",
    "- Asset: $($libraryManifestRow[0].AssetName)",
    "- Target: $($libraryManifestRow[0].TargetTriple)",
    "- Archive SHA-256: $($libraryManifestRow[0].ArchiveSha256)",
    "- Archive member records reviewed: $($manifestRecords.Count)",
    "- Notice/license candidate files copied: $($licenseRecords.Count)",
    "- Candidate manifest: native-webrtc-notice-candidates.csv",
    "- Candidate copies: notice-candidates/",
    "- Static library: lib/webrtc.lib",
    "- Static library size: $($libraryInfo.Length) bytes",
    "- Static library SHA-256: $libraryHash",
    "- Static library member listing: webrtc-static-library-members.txt",
    "- Static library metadata: webrtc-static-library-info.csv",
    "",
    "Candidate files are identified by legal/notice-related names or by README files inside third-party/license/notice directories. They are source leads, not proof that every bundled component has been disclosed or that all notices are complete.",
    "",
    "The static-library member listing is produced by the Visual Studio LIB.exe /LIST option. The exporter requires at least one .obj member name, so an unrelated PE summary or an ignored command-line switch cannot pass as an archive listing. The member names are not definitive source-package provenance, object-to-license mapping, symbols actually linked into the application, or legal redistribution approval.",
    "",
    "No Cargo license expression, lockfile, project distribution license or dependency queue state is changed by this report."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

Write-Host "[PASS] Verified and copied $($licenseRecords.Count) WebRTC notice/license candidate files."
Write-Host "[PASS] Verified lib/webrtc.lib size and SHA-256 against the P0.19 archive manifest."
Write-Host "[PASS] Generated and validated $($libraryMemberNames.Count) static-library member names with LIB.exe /LIST."
Write-Host "Evidence directory: $OutputDirectory"

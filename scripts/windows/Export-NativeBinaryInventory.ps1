[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("slint-tokio", "livekit-windows")]
    [string]$Project,

    [string]$Target = "x86_64-pc-windows-msvc",

    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    throw "This inventory requires a Windows host and the Visual Studio C++ build tools."
}

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path

$projectMap = @{
    "slint-tokio" = [pscustomobject]@{
        Label = "slint-tokio"
        Manifest = "poc/slint-tokio-windows/Cargo.toml"
        Package = "meowcord-slint-tokio-poc"
    }
    "livekit-windows" = [pscustomobject]@{
        Label = "livekit-windows"
        Manifest = "poc/livekit-windows/Cargo.toml"
        Package = "meowcord-livekit-windows-poc"
    }
}

$projectInfo = $projectMap[$Project]
$manifestPath = Join-Path $RepoRoot $projectInfo.Manifest

if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
    throw "Cargo manifest not found: $manifestPath"
}

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowcord-native-imports-" + $Project + "-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

function Get-DumpbinPath {
    $pathCommand = Get-Command "dumpbin.exe" -ErrorAction SilentlyContinue
    if ($null -ne $pathCommand) {
        return $pathCommand.Source
    }

    $programFilesX86 = [Environment]::GetEnvironmentVariable("ProgramFiles(x86)")
    $programFiles = [Environment]::GetEnvironmentVariable("ProgramFiles")
    $vswhereCandidates = @()
    if (-not [string]::IsNullOrWhiteSpace($programFilesX86)) {
        $vswhereCandidates += Join-Path $programFilesX86 "Microsoft Visual Studio\Installer\vswhere.exe"
    }
    if (-not [string]::IsNullOrWhiteSpace($programFiles)) {
        $vswhereCandidates += Join-Path $programFiles "Microsoft Visual Studio\Installer\vswhere.exe"
    }

    $vswherePath = $vswhereCandidates |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
        Select-Object -First 1

    if ([string]::IsNullOrWhiteSpace($vswherePath)) {
        throw "Could not find vswhere.exe or dumpbin.exe. Install Visual Studio 2022 Build Tools with the C++ workload."
    }

    $installOutput = @(
        & $vswherePath -latest -products "*" -requires "Microsoft.VisualStudio.Component.VC.Tools.x86.x64" -property installationPath 2>$null
    )
    if ($LASTEXITCODE -ne 0 -or $installOutput.Count -eq 0) {
        throw "vswhere could not locate a Visual Studio installation with the x64 C++ build tools."
    }

    $vcToolsRoot = Join-Path ([string]$installOutput[0]) "VC\Tools\MSVC"
    if (-not (Test-Path -LiteralPath $vcToolsRoot -PathType Container)) {
        throw "The Visual Studio C++ tools directory was not found: $vcToolsRoot"
    }

    $dumpbinCandidates = @(
        Get-ChildItem -LiteralPath $vcToolsRoot -Filter "dumpbin.exe" -File -Recurse |
            Where-Object { $_.FullName -match "\\bin\\Hostx64\\x64\\dumpbin\.exe$" } |
            Sort-Object -Property FullName -Descending
    )

    if ($dumpbinCandidates.Count -eq 0) {
        throw "Could not find the x64 dumpbin.exe under '$vcToolsRoot'."
    }

    return $dumpbinCandidates[0].FullName
}

function Export-RecordList {
    param(
        [System.Collections.Generic.List[object]]$Records,
        [string]$Path,
        [string[]]$Headers
    )

    if ($Records.Count -gt 0) {
        $Records.ToArray() | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding UTF8
    }
    else {
        $headerLine = ($Headers | ForEach-Object { '"' + $_ + '"' }) -join ","
        Set-Content -LiteralPath $Path -Value $headerLine -Encoding UTF8
    }
}

function Get-RepositoryRelativePath {
    param([string]$Path)

    $fullPath = [System.IO.Path]::GetFullPath($Path)
    $rootPrefix = $RepoRoot.TrimEnd([char[]]@("\", "/")) + [System.IO.Path]::DirectorySeparatorChar
    if (-not $fullPath.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $fullPath
    }

    return $fullPath.Substring($rootPrefix.Length).Replace("\", "/")
}

Write-Host "meowCord Windows executable import inventory"
Write-Host "Project: $Project"
Write-Host "Target: $Target"
Write-Host "Output: $OutputDirectory"

$metadataOutput = @(
    & cargo metadata --locked --manifest-path $manifestPath --no-deps --format-version 1 2>&1
)
$metadataExitCode = $LASTEXITCODE
if ($metadataExitCode -ne 0) {
    $metadataLog = Join-Path $OutputDirectory "cargo-metadata.log"
    $metadataOutput | ForEach-Object { $_.ToString() } | Set-Content -LiteralPath $metadataLog -Encoding UTF8
    throw "cargo metadata failed with exit code $metadataExitCode. See '$metadataLog'."
}

$metadata = ($metadataOutput -join [Environment]::NewLine) | ConvertFrom-Json
$package = $metadata.packages |
    Where-Object { $_.name -eq $projectInfo.Package } |
    Select-Object -First 1

if ($null -eq $package) {
    throw "Could not find Cargo package '$($projectInfo.Package)' in metadata."
}

$binaryTarget = $package.targets |
    Where-Object { $_.kind -contains "bin" } |
    Select-Object -First 1

if ($null -eq $binaryTarget) {
    throw "Cargo package '$($projectInfo.Package)' has no binary target."
}

$releaseDirectory = Join-Path $metadata.target_directory (Join-Path $Target "release")
$binaryNames = @($binaryTarget.name, $binaryTarget.name.Replace("-", "_")) | Select-Object -Unique
$executablePath = $null

foreach ($binaryName in $binaryNames) {
    $candidate = Join-Path $releaseDirectory ($binaryName + ".exe")
    if (Test-Path -LiteralPath $candidate -PathType Leaf) {
        $executablePath = $candidate
        break
    }
}

if ([string]::IsNullOrWhiteSpace($executablePath)) {
    throw "The release executable was not found under '$releaseDirectory'. Run the Windows release build before this inventory."
}

$dumpbinPath = Get-DumpbinPath
$dumpbinOutput = @(& $dumpbinPath /nologo /DEPENDENTS $executablePath 2>&1)
$dumpbinExitCode = $LASTEXITCODE
$dumpbinLogPath = Join-Path $OutputDirectory "$Project-dumpbin-dependents.txt"
$dumpbinOutput | ForEach-Object { $_.ToString() } | Set-Content -LiteralPath $dumpbinLogPath -Encoding UTF8

if ($dumpbinExitCode -ne 0) {
    throw "dumpbin /DEPENDENTS failed with exit code $dumpbinExitCode. See '$dumpbinLogPath'."
}

$importedDlls = @(
    foreach ($line in $dumpbinOutput) {
        $lineText = $line.ToString()
        if ($lineText -match "^\s+([A-Za-z0-9_.+-]+\.dll)\s*$") {
            $Matches[1]
        }
    }
) | Sort-Object -Unique

if ($importedDlls.Count -eq 0) {
    throw "No direct DLL imports were parsed from dumpbin output. See '$dumpbinLogPath'."
}

$executableHash = (Get-FileHash -LiteralPath $executablePath -Algorithm SHA256).Hash
$executableInfo = Get-Item -LiteralPath $executablePath
$localDllFiles = @(
    Get-ChildItem -LiteralPath $executableInfo.DirectoryName -Filter "*.dll" -File |
        Sort-Object -Property Name
)

$executableRecords = New-Object System.Collections.Generic.List[object]
$importRecords = New-Object System.Collections.Generic.List[object]
$localDllRecords = New-Object System.Collections.Generic.List[object]

$localDllNames = @($localDllFiles | ForEach-Object { $_.Name })
[void]$executableRecords.Add([pscustomobject]@{
    Project = $Project
    Package = $projectInfo.Package
    Target = $Target
    Executable = $executableInfo.Name
    ExecutablePath = Get-RepositoryRelativePath -Path $executablePath
    Sha256 = $executableHash
    SizeBytes = $executableInfo.Length
    DirectImportCount = $importedDlls.Count
    LocalDllCount = $localDllFiles.Count
    LocalDllNames = $localDllNames -join ";"
    ImportTool = "dumpbin /DEPENDENTS"
})

foreach ($dllName in $importedDlls) {
    [void]$importRecords.Add([pscustomobject]@{
        Project = $Project
        Executable = $executableInfo.Name
        ExecutableSha256 = $executableHash
        ImportedDll = $dllName
        ImportKind = "Direct PE dependency"
    })
}

foreach ($dllFile in $localDllFiles) {
    [void]$localDllRecords.Add([pscustomobject]@{
        Project = $Project
        Executable = $executableInfo.Name
        DllName = $dllFile.Name
        RelativePath = Get-RepositoryRelativePath -Path $dllFile.FullName
        SizeBytes = $dllFile.Length
        Sha256 = (Get-FileHash -LiteralPath $dllFile.FullName -Algorithm SHA256).Hash
    })
}

Export-RecordList -Records $executableRecords -Path (Join-Path $OutputDirectory "native-binary-executables.csv") -Headers @(
    "Project", "Package", "Target", "Executable", "ExecutablePath", "Sha256", "SizeBytes",
    "DirectImportCount", "LocalDllCount", "LocalDllNames", "ImportTool"
)
Export-RecordList -Records $importRecords -Path (Join-Path $OutputDirectory "native-binary-imports.csv") -Headers @(
    "Project", "Executable", "ExecutableSha256", "ImportedDll", "ImportKind"
)
Export-RecordList -Records $localDllRecords -Path (Join-Path $OutputDirectory "native-binary-local-dlls.csv") -Headers @(
    "Project", "Executable", "DllName", "RelativePath", "SizeBytes", "Sha256"
)

$reportLines = @(
    "# Windows native binary import inventory",
    "",
    "- Project: $Project",
    "- Cargo package: $($projectInfo.Package)",
    "- Target: $Target",
    "- Executable: $($executableInfo.Name)",
    "- Executable SHA-256: $executableHash",
    "- Executable size: $($executableInfo.Length) bytes",
    "- Direct DLL imports: $($importedDlls.Count)",
    "- DLL files beside executable: $($localDllFiles.Count)",
    "- Import inspection: dumpbin /DEPENDENTS",
    "",
    "## Direct imports",
    ""
)
foreach ($dllName in $importedDlls) {
    $reportLines += "- $dllName"
}
$reportLines += @(
    "",
    "## Local DLL files",
    ""
)
if ($localDllFiles.Count -eq 0) {
    $reportLines += "- None found beside the executable."
}
else {
    foreach ($dllFile in $localDllFiles) {
        $reportLines += "- $($dllFile.Name), $((Get-FileHash -LiteralPath $dllFile.FullName -Algorithm SHA256).Hash)"
    }
}
$reportLines += @(
    "",
    "## Scope limitations",
    "",
    "This report records direct PE DLL dependencies reported by dumpbin for this exact executable, plus DLL files located beside it. It does not resolve the full transitive DLL dependency tree, identify the originating Cargo crate for an imported DLL, inspect static libraries or object files, or detect every runtime-loaded library (for example, LoadLibrary calls). Windows system DLL availability and redistribution obligations must be reviewed separately. A successful inventory is not a license approval or proof that every runtime dependency has been captured."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "native-binary-inventory.md") -Value $reportLines -Encoding UTF8

Write-Host "[PASS] Exported $($importedDlls.Count) direct DLL imports for $($executableInfo.Name)."
Write-Host "[PASS] Recorded $($localDllFiles.Count) DLL files beside the executable."
Write-Host "Inventory directory: $OutputDirectory"

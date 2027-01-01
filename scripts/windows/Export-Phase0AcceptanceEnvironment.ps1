[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern("^[0-9a-fA-F]{40}$")]
    [string]$ExpectedCommit,

    [Parameter(Mandatory = $true)]
    [ValidateSet("A", "B", "CI")]
    [string]$ClientLabel,

    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    throw "The Phase 0 environment snapshot must be captured on Windows."
}

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path

Import-Module (Join-Path $PSScriptRoot "Phase0AcceptanceEnvironment.psm1") -Force

function Invoke-RequiredCommand {
    param(
        [string]$Executable,
        [string[]]$Arguments
    )

    $output = @(& $Executable @Arguments 2>&1)
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        throw "$Executable $($Arguments -join ' ') failed with exit code $exitCode."
    }

    $value = ($output | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine
    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "$Executable $($Arguments -join ' ') returned no version or environment information."
    }

    return $value.Trim()
}

function Get-RepositoryFileSha256 {
    param([string]$RelativePath)

    $path = Join-Path $RepoRoot $RelativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required reproducibility input is missing: $RelativePath."
    }

    return (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
}

$repositoryCommit = Invoke-RequiredCommand -Executable "git" -Arguments @("-C", $RepoRoot, "rev-parse", "HEAD")
if ($repositoryCommit -notmatch "^[0-9a-fA-F]{40}$") {
    throw "Git did not return a full 40-character commit SHA."
}

$gitStatusOutput = @(& git -C $RepoRoot status --porcelain=v1 --untracked-files=all 2>&1)
$gitStatusExitCode = $LASTEXITCODE
if ($gitStatusExitCode -ne 0) {
    throw "Could not determine whether the repository working tree is clean."
}
$worktreeClean = [string]::IsNullOrWhiteSpace(($gitStatusOutput -join ""))

try {
    $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
}
catch {
    throw "Could not read Windows operating-system metadata: $($_.Exception.Message)"
}

$rustcVersion = Invoke-RequiredCommand -Executable "rustc" -Arguments @("--version")
$cargoVersion = Invoke-RequiredCommand -Executable "cargo" -Arguments @("--version")
$activeToolchain = Invoke-RequiredCommand -Executable "rustup" -Arguments @("show", "active-toolchain")
$installedTargetsOutput = Invoke-RequiredCommand -Executable "rustup" -Arguments @("target", "list", "--installed")
$installedTargets = @($installedTargetsOutput -split "\r?\n" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })

$visualStudioVersion = "not detected"
$programFilesX86 = [Environment]::GetEnvironmentVariable("ProgramFiles(x86)")
if (-not [string]::IsNullOrWhiteSpace($programFilesX86)) {
    $vswhere = Join-Path $programFilesX86 "Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path -LiteralPath $vswhere -PathType Leaf) {
        $vsVersionOutput = @(& $vswhere -latest -products "*" -requires "Microsoft.VisualStudio.Component.VC.Tools.x86.x64" -property installationVersion 2>$null)
        if ($LASTEXITCODE -eq 0 -and $vsVersionOutput.Count -gt 0) {
            $candidateVersion = ($vsVersionOutput -join "").Trim()
            if (-not [string]::IsNullOrWhiteSpace($candidateVersion)) {
                $visualStudioVersion = $candidateVersion
            }
        }
    }
}

$liveKitManifestSha256 = Get-RepositoryFileSha256 "poc/livekit-windows/Cargo.toml"
$liveKitLockfileSha256 = Get-RepositoryFileSha256 "poc/livekit-windows/Cargo.lock"
$cargoConfigSha256 = Get-RepositoryFileSha256 ".cargo/config.toml"

$manifestParameters = @{
    ClientLabel = $ClientLabel
    ExpectedCommit = $ExpectedCommit
    RepositoryCommit = $repositoryCommit
    WorktreeClean = $worktreeClean
    WindowsCaption = [string]$os.Caption
    WindowsVersion = [string]$os.Version
    WindowsBuild = [string]$os.BuildNumber
    OSArchitecture = [string]$os.OSArchitecture
    PowerShellVersion = $PSVersionTable.PSVersion.ToString()
    RustcVersion = $rustcVersion
    CargoVersion = $cargoVersion
    RustupActiveToolchain = $activeToolchain
    InstalledTargets = $installedTargets
    LiveKitManifestSha256 = $liveKitManifestSha256
    LiveKitLockfileSha256 = $liveKitLockfileSha256
    CargoConfigSha256 = $cargoConfigSha256
    VisualStudioVersion = $visualStudioVersion
}
$manifest = New-Phase0AcceptanceEnvironmentManifest @manifestParameters

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowcord-phase0-environment-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$resolvedOutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$repositoryPrefix = $RepoRoot.TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
if ($resolvedOutputDirectory.StartsWith($repositoryPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Write environment snapshots outside the repository working tree."
}

New-Item -ItemType Directory -Path $resolvedOutputDirectory -Force | Out-Null
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$stem = "phase0-environment-$($ClientLabel.ToLowerInvariant())-$timestamp"
$jsonPath = Join-Path $resolvedOutputDirectory "$stem.json"
$markdownPath = Join-Path $resolvedOutputDirectory "$stem.md"

$manifest | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $jsonPath -Encoding UTF8

$targetList = @($manifest.Rust.InstalledTargets) -join ", "
$markdown = @(
    "# meowCord Phase 0 Environment Snapshot",
    "",
    "- Client label: $($manifest.ClientLabel)",
    "- Captured (UTC): $($manifest.CapturedAtUtc)",
    "- Expected main commit: $($manifest.Source.ExpectedMainCommit)",
    "- Checked-out commit: $($manifest.Source.RepositoryCommit)",
    "- Clean working tree: $($manifest.Source.WorktreeClean)",
    "- Target: $($manifest.Source.TargetTriple)",
    "- Windows: $($manifest.Windows.Caption), version $($manifest.Windows.Version), build $($manifest.Windows.Build), $($manifest.Windows.Architecture)",
    "- PowerShell: $($manifest.PowerShellVersion)",
    "- Rust: $($manifest.Rust.RustcVersion)",
    "- Cargo: $($manifest.Rust.CargoVersion)",
    "- Active rustup toolchain: $($manifest.Rust.ActiveToolchain)",
    "- Installed Rust targets: $targetList",
    "- Visual Studio C++ tools version: $($manifest.VisualStudioVersion)",
    "- LiveKit manifest SHA-256: $($manifest.Source.LiveKitManifestSha256)",
    "- LiveKit lockfile SHA-256: $($manifest.Source.LiveKitLockfileSha256)",
    "- Cargo config SHA-256: $($manifest.Source.CargoConfigSha256)",
    "",
    "This file records build provenance only. It does not report a device, room, audio, or physical acceptance result.",
    "No LiveKit URL, token, API secret, machine name, user name, or audio device identifier is collected."
)
$markdown | Set-Content -LiteralPath $markdownPath -Encoding UTF8

Write-Host "Phase 0 environment snapshot created."
Write-Host "JSON: $jsonPath"
Write-Host "Markdown: $markdownPath"
Write-Host "No LiveKit credentials or physical audio test was accessed."

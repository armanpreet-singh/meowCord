Set-StrictMode -Version Latest

function New-Phase0AcceptanceEnvironmentManifest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet("A", "B", "CI")]
        [string]$ClientLabel,

        [Parameter(Mandatory = $true)]
        [ValidatePattern("^[0-9a-fA-F]{40}$")]
        [string]$ExpectedCommit,

        [Parameter(Mandatory = $true)]
        [ValidatePattern("^[0-9a-fA-F]{40}$")]
        [string]$RepositoryCommit,

        [Parameter(Mandatory = $true)]
        [bool]$WorktreeClean,

        [Parameter(Mandatory = $true)]
        [string]$WindowsCaption,

        [Parameter(Mandatory = $true)]
        [string]$WindowsVersion,

        [Parameter(Mandatory = $true)]
        [string]$WindowsBuild,

        [Parameter(Mandatory = $true)]
        [string]$OSArchitecture,

        [Parameter(Mandatory = $true)]
        [string]$PowerShellVersion,

        [Parameter(Mandatory = $true)]
        [string]$RustcVersion,

        [Parameter(Mandatory = $true)]
        [string]$CargoVersion,

        [Parameter(Mandatory = $true)]
        [string]$RustupActiveToolchain,

        [Parameter(Mandatory = $true)]
        [string[]]$InstalledTargets,

        [Parameter(Mandatory = $true)]
        [ValidatePattern("^[0-9a-fA-F]{64}$")]
        [string]$LiveKitManifestSha256,

        [Parameter(Mandatory = $true)]
        [ValidatePattern("^[0-9a-fA-F]{64}$")]
        [string]$LiveKitLockfileSha256,

        [Parameter(Mandatory = $true)]
        [ValidatePattern("^[0-9a-fA-F]{64}$")]
        [string]$CargoConfigSha256,

        [string]$VisualStudioVersion = "not detected"
    )

    if (-not $WorktreeClean) {
        throw "The repository working tree must be clean before an acceptance environment snapshot is created."
    }

    $expected = $ExpectedCommit.ToLowerInvariant()
    $actual = $RepositoryCommit.ToLowerInvariant()
    if ($actual -ne $expected) {
        throw "Repository commit '$actual' does not match expected commit '$expected'."
    }

    if ($ClientLabel -in @("A", "B")) {
        if ($WindowsCaption -notmatch "Windows\s+(10|11)") {
            throw "Physical acceptance clients must run Windows 10 or Windows 11."
        }
    }
    elseif ($WindowsCaption -notmatch "Windows") {
        throw "The CI environment must report a Windows operating system."
    }

    if ([string]::IsNullOrWhiteSpace($WindowsVersion) -or
        [string]::IsNullOrWhiteSpace($WindowsBuild) -or
        [string]::IsNullOrWhiteSpace($OSArchitecture) -or
        [string]::IsNullOrWhiteSpace($PowerShellVersion) -or
        [string]::IsNullOrWhiteSpace($RustupActiveToolchain)) {
        throw "Windows, PowerShell, and rustup environment metadata must be present."
    }

    $rustcMatch = [regex]::Match($RustcVersion, "rustc\s+([0-9]+\.[0-9]+\.[0-9]+)")
    $cargoMatch = [regex]::Match($CargoVersion, "cargo\s+([0-9]+\.[0-9]+\.[0-9]+)")
    if (-not $rustcMatch.Success -or -not $cargoMatch.Success) {
        throw "Rust and Cargo version output must contain semantic version numbers."
    }

    if ([version]$rustcMatch.Groups[1].Value -lt [version]"1.95.0" -or
        [version]$cargoMatch.Groups[1].Value -lt [version]"1.95.0") {
        throw "The Phase 0 Windows acceptance toolchain requires Rust and Cargo 1.95.0 or newer."
    }

    if ($InstalledTargets -notcontains "x86_64-pc-windows-msvc") {
        throw "The x86_64-pc-windows-msvc Rust target is not installed."
    }

    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        CapturedAtUtc = [DateTime]::UtcNow.ToString("o")
        ClientLabel = $ClientLabel
        Source = [pscustomobject][ordered]@{
            ExpectedMainCommit = $expected
            RepositoryCommit = $actual
            WorktreeClean = $WorktreeClean
            TargetTriple = "x86_64-pc-windows-msvc"
            LiveKitManifestSha256 = $LiveKitManifestSha256.ToLowerInvariant()
            LiveKitLockfileSha256 = $LiveKitLockfileSha256.ToLowerInvariant()
            CargoConfigSha256 = $CargoConfigSha256.ToLowerInvariant()
        }
        Windows = [pscustomobject][ordered]@{
            Caption = $WindowsCaption
            Version = $WindowsVersion
            Build = $WindowsBuild
            Architecture = $OSArchitecture
        }
        PowerShellVersion = $PowerShellVersion
        Rust = [pscustomobject][ordered]@{
            RustcVersion = $RustcVersion
            CargoVersion = $CargoVersion
            ActiveToolchain = $RustupActiveToolchain
            InstalledTargets = @($InstalledTargets | Sort-Object -Unique)
        }
        VisualStudioVersion = $VisualStudioVersion
        CredentialPolicy = "No LiveKit URL, token, API secret, machine name, user name, or audio device identifier is collected."
    }
}

Export-ModuleMember -Function New-Phase0AcceptanceEnvironmentManifest

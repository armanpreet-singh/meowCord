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
        if ($OSArchitecture -notmatch "^(64-bit|x64|AMD64)$") {
            throw "Physical acceptance clients must use a 64-bit x86-compatible Windows installation."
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

function Get-Phase0ManifestValue {
    param(
        [AllowNull()]
        [object]$Manifest,

        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $current = $Manifest
    foreach ($segment in $Path.Split(".")) {
        if ($null -eq $current) {
            return $null
        }

        $property = $current.PSObject.Properties[$segment]
        if ($null -eq $property) {
            return $null
        }

        $current = $property.Value
    }

    return $current
}

function Compare-Phase0AcceptanceEnvironmentManifests {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [object]$ClientA,

        [Parameter(Mandatory = $true)]
        [object]$ClientB
    )

    $checks = New-Object System.Collections.Generic.List[object]

    function Add-ComparisonCheck {
        param(
            [string]$Name,
            [ValidateSet("PASS", "FAIL", "REVIEW_REQUIRED", "INFO")]
            [string]$Status,
            [string]$Details
        )

        $checks.Add([pscustomobject][ordered]@{
            Name = $Name
            Status = $Status
            Details = $Details
        })
    }

    foreach ($entry in @(
        @{ Label = "A"; Manifest = $ClientA },
        @{ Label = "B"; Manifest = $ClientB }
    )) {
        $label = $entry.Label
        $manifest = $entry.Manifest
        $schema = Get-Phase0ManifestValue -Manifest $manifest -Path "SchemaVersion"
        $actualLabel = Get-Phase0ManifestValue -Manifest $manifest -Path "ClientLabel"
        $commit = Get-Phase0ManifestValue -Manifest $manifest -Path "Source.RepositoryCommit"
        $expectedCommit = Get-Phase0ManifestValue -Manifest $manifest -Path "Source.ExpectedMainCommit"
        $clean = Get-Phase0ManifestValue -Manifest $manifest -Path "Source.WorktreeClean"
        $caption = Get-Phase0ManifestValue -Manifest $manifest -Path "Windows.Caption"
        $architecture = Get-Phase0ManifestValue -Manifest $manifest -Path "Windows.Architecture"
        $target = Get-Phase0ManifestValue -Manifest $manifest -Path "Source.TargetTriple"
        $targets = @(Get-Phase0ManifestValue -Manifest $manifest -Path "Rust.InstalledTargets")

        Add-ComparisonCheck -Name "Client $label schema" -Status $(if ($schema -eq 1) { "PASS" } else { "FAIL" }) -Details "SchemaVersion must equal 1."
        Add-ComparisonCheck -Name "Client $label identity" -Status $(if ($actualLabel -eq $label) { "PASS" } else { "FAIL" }) -Details "Manifest must be labelled client $label."
        $commitValid = ($commit -is [string]) -and ($commit -match "^[0-9a-fA-F]{40}$") -and ($expectedCommit -is [string]) -and ($expectedCommit -match "^[0-9a-fA-F]{40}$") -and ($commit -eq $expectedCommit)
        Add-ComparisonCheck -Name "Client $label checkout identity" -Status $(if ($commitValid) { "PASS" } else { "FAIL" }) -Details "Checked-out commit must be a full SHA matching ExpectedMainCommit."
        Add-ComparisonCheck -Name "Client $label clean checkout" -Status $(if ($clean -eq $true) { "PASS" } else { "FAIL" }) -Details "Working tree must be clean."
        $windowsValid = ($caption -is [string]) -and ($caption -match "Windows\s+(10|11)")
        Add-ComparisonCheck -Name "Client $label Windows version" -Status $(if ($windowsValid) { "PASS" } else { "FAIL" }) -Details "Physical client must run Windows 10 or Windows 11."
        $architectureValid = ($architecture -is [string]) -and ($architecture -match "^(64-bit|x64|AMD64)$")
        Add-ComparisonCheck -Name "Client $label OS architecture" -Status $(if ($architectureValid) { "PASS" } else { "FAIL" }) -Details "Physical client must use a 64-bit x86-compatible Windows installation."
        $targetValid = ($target -eq "x86_64-pc-windows-msvc") -and ($targets -contains "x86_64-pc-windows-msvc")
        Add-ComparisonCheck -Name "Client $label MSVC target" -Status $(if ($targetValid) { "PASS" } else { "FAIL" }) -Details "The manifest and installed targets must include x86_64-pc-windows-msvc."

        foreach ($hashName in @("LiveKitManifestSha256", "LiveKitLockfileSha256", "CargoConfigSha256")) {
            $hash = Get-Phase0ManifestValue -Manifest $manifest -Path "Source.$hashName"
            $validHash = ($hash -is [string]) -and ($hash -match "^[0-9a-fA-F]{64}$")
            Add-ComparisonCheck -Name "Client $label $hashName" -Status $(if ($validHash) { "PASS" } else { "FAIL" }) -Details "A valid SHA-256 digest is required."
        }
    }

    $aCommit = Get-Phase0ManifestValue -Manifest $ClientA -Path "Source.RepositoryCommit"
    $bCommit = Get-Phase0ManifestValue -Manifest $ClientB -Path "Source.RepositoryCommit"
    Add-ComparisonCheck -Name "Shared source commit" -Status $(if ($aCommit -eq $bCommit) { "PASS" } else { "FAIL" }) -Details "Both clients must use the same full main commit."

    foreach ($hashName in @("LiveKitManifestSha256", "LiveKitLockfileSha256", "CargoConfigSha256")) {
        $aHash = Get-Phase0ManifestValue -Manifest $ClientA -Path "Source.$hashName"
        $bHash = Get-Phase0ManifestValue -Manifest $ClientB -Path "Source.$hashName"
        Add-ComparisonCheck -Name "Shared $hashName" -Status $(if ($aHash -eq $bHash) { "PASS" } else { "FAIL" }) -Details "Build-input hashes must match across clients."
    }

    $aTarget = Get-Phase0ManifestValue -Manifest $ClientA -Path "Source.TargetTriple"
    $bTarget = Get-Phase0ManifestValue -Manifest $ClientB -Path "Source.TargetTriple"
    Add-ComparisonCheck -Name "Shared target triple" -Status $(if ($aTarget -eq $bTarget) { "PASS" } else { "FAIL" }) -Details "Both clients must build the same target triple."

    foreach ($toolchainPath in @("Rust.RustcVersion", "Rust.CargoVersion", "Rust.ActiveToolchain")) {
        $aValue = Get-Phase0ManifestValue -Manifest $ClientA -Path $toolchainPath
        $bValue = Get-Phase0ManifestValue -Manifest $ClientB -Path $toolchainPath
        $same = (-not [string]::IsNullOrWhiteSpace([string]$aValue)) -and ($aValue -eq $bValue)
        Add-ComparisonCheck -Name "Matching $toolchainPath" -Status $(if ($same) { "PASS" } else { "REVIEW_REQUIRED" }) -Details "Different or missing toolchain values require explicit review before treating the run as reproducible."
    }

    $aVs = Get-Phase0ManifestValue -Manifest $ClientA -Path "VisualStudioVersion"
    $bVs = Get-Phase0ManifestValue -Manifest $ClientB -Path "VisualStudioVersion"
    $vsKnown = (-not [string]::IsNullOrWhiteSpace([string]$aVs)) -and (-not [string]::IsNullOrWhiteSpace([string]$bVs)) -and ($aVs -ne "not detected") -and ($bVs -ne "not detected")
    if ($vsKnown -and $aVs -eq $bVs) {
        Add-ComparisonCheck -Name "Matching Visual Studio C++ tools" -Status "PASS" -Details "Both clients report the same detected Visual Studio installation version."
    }
    else {
        Add-ComparisonCheck -Name "Matching Visual Studio C++ tools" -Status "REVIEW_REQUIRED" -Details "Visual Studio C++ tools versions are missing or differ; compare the installed toolset and Windows SDK before the test."
    }

    $aWindowsVersion = Get-Phase0ManifestValue -Manifest $ClientA -Path "Windows.Version"
    $bWindowsVersion = Get-Phase0ManifestValue -Manifest $ClientB -Path "Windows.Version"
    $aWindowsBuild = Get-Phase0ManifestValue -Manifest $ClientA -Path "Windows.Build"
    $bWindowsBuild = Get-Phase0ManifestValue -Manifest $ClientB -Path "Windows.Build"
    if ($aWindowsVersion -ne $bWindowsVersion -or $aWindowsBuild -ne $bWindowsBuild) {
        Add-ComparisonCheck -Name "Windows host differences" -Status "INFO" -Details "The two supported Windows clients have different OS versions/builds; both values remain recorded in the snapshots."
    }
    else {
        Add-ComparisonCheck -Name "Windows host versions" -Status "PASS" -Details "Both clients report the same Windows version and build."
    }

    $checkArray = $checks.ToArray()
    $failures = 0
    $reviews = 0
    $passed = 0
    $informational = 0

    foreach ($check in $checkArray) {
        switch ($check.Status) {
            "PASS" { $passed++ }
            "FAIL" { $failures++ }
            "REVIEW_REQUIRED" { $reviews++ }
            "INFO" { $informational++ }
        }
    }

    if ($failures -gt 0) {
        $overall = "REJECTED"
    }
    elseif ($reviews -gt 0) {
        $overall = "REVIEW_REQUIRED"
    }
    else {
        $overall = "READY"
    }

    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        ComparedAtUtc = [DateTime]::UtcNow.ToString("o")
        OverallStatus = $overall
        EnvironmentConsistent = ($overall -eq "READY")
        ClientACommit = $aCommit
        ClientBCommit = $bCommit
        Checks = $checkArray
        Summary = [pscustomobject][ordered]@{
            Passed = $passed
            Failed = $failures
            ReviewRequired = $reviews
            Informational = $informational
        }
    }
}


function Resolve-Phase0ComparisonOutputDirectory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$OutputDirectory,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$RepositoryRoot
    )

    $resolvedOutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
    $resolvedRepositoryRoot = [System.IO.Path]::GetFullPath($RepositoryRoot)
    $separators = [char[]]@(
        [System.IO.Path]::DirectorySeparatorChar,
        [System.IO.Path]::AltDirectorySeparatorChar
    )
    $normalizedRepositoryRoot = $resolvedRepositoryRoot.TrimEnd($separators)
    if ([string]::IsNullOrEmpty($normalizedRepositoryRoot)) {
        $normalizedRepositoryRoot = [string][System.IO.Path]::DirectorySeparatorChar
    }

    $repositoryPrefix = $normalizedRepositoryRoot + [System.IO.Path]::DirectorySeparatorChar
    $outputIsRepositoryRoot = $resolvedOutputDirectory.Equals(
        $normalizedRepositoryRoot,
        [System.StringComparison]::OrdinalIgnoreCase
    )
    $outputIsInsideRepository = $resolvedOutputDirectory.StartsWith(
        $repositoryPrefix,
        [System.StringComparison]::OrdinalIgnoreCase
    )

    if ($outputIsRepositoryRoot -or $outputIsInsideRepository) {
        throw "Write client comparison reports outside the repository working tree, not at its root or inside it."
    }

    return $resolvedOutputDirectory
}

Export-ModuleMember -Function New-Phase0AcceptanceEnvironmentManifest, Compare-Phase0AcceptanceEnvironmentManifests, Resolve-Phase0ComparisonOutputDirectory

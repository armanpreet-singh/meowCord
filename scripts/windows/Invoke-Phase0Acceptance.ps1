[CmdletBinding()]
param(
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    throw "This acceptance collector must be run on Windows 10 or Windows 11."
}

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$Target = "x86_64-pc-windows-msvc"
$SlintManifest = "poc/slint-tokio-windows/Cargo.toml"
$LiveKitManifest = "poc/livekit-windows/Cargo.toml"

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $BaseTemp = [System.IO.Path]::GetTempPath()
    $OutputDirectory = Join-Path $BaseTemp ("meowCord-phase0-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

$script:Results = New-Object System.Collections.Generic.List[object]

function Add-Result {
    param(
        [string]$Name,
        [string]$Status,
        [string]$Details = "",
        [string]$Log = ""
    )

    $script:Results.Add([pscustomobject]@{
        Name = $Name
        Status = $Status
        Details = $Details
        Log = $Log
    })
}

function Invoke-LoggedCommand {
    param(
        [string]$Name,
        [string]$Executable,
        [string[]]$Arguments,
        [string]$WorkingDirectory
    )

    $safeName = $Name -replace "[^A-Za-z0-9_-]", "-"
    $logName = "$safeName.log"
    $logPath = Join-Path $OutputDirectory $logName

    try {
        Get-Command $Executable -ErrorAction Stop | Out-Null
        Push-Location $WorkingDirectory
        try {
            $commandOutput = @(& $Executable @Arguments 2>&1)
            $exitCode = $LASTEXITCODE
        }
        finally {
            Pop-Location
        }

        if ($null -eq $exitCode) {
            $exitCode = 0
        }

        if ($commandOutput.Count -eq 0) {
            Set-Content -LiteralPath $logPath -Value "(no output)" -Encoding UTF8
        }
        else {
            $commandOutput | ForEach-Object { $_.ToString() } | Set-Content -LiteralPath $logPath -Encoding UTF8
        }

        if ($exitCode -eq 0) {
            Add-Result -Name $Name -Status "PASS" -Details "Exit code 0" -Log $logName
            Write-Host "[PASS] $Name"
        }
        else {
            Add-Result -Name $Name -Status "FAIL" -Details "Exit code $exitCode" -Log $logName
            Write-Host "[FAIL] $Name (exit code $exitCode)"
        }

        return [int]$exitCode
    }
    catch {
        $message = $_.Exception.Message
        Set-Content -LiteralPath $logPath -Value $message -Encoding UTF8
        Add-Result -Name $Name -Status "FAIL" -Details $message -Log $logName
        Write-Host "[FAIL] $Name ($message)"
        return 1
    }
}

function Invoke-Cargo {
    param(
        [string]$Name,
        [string[]]$Arguments
    )

    return Invoke-LoggedCommand -Name $Name -Executable "cargo" -Arguments $Arguments -WorkingDirectory $RepoRoot
}

function Get-CargoBinaryPath {
    param(
        [string]$Manifest,
        [string]$PackageName,
        [string]$Profile
    )

    if ($null -eq (Get-Command "cargo" -ErrorAction SilentlyContinue)) {
        return $null
    }

    try {
        Push-Location $RepoRoot
        try {
            $metadataOutput = & cargo metadata --locked --manifest-path (Join-Path $RepoRoot $Manifest) --no-deps --format-version 1 2>$null
            $metadataExitCode = $LASTEXITCODE
        }
        finally {
            Pop-Location
        }

        if ($metadataExitCode -ne 0) {
            return $null
        }

        $metadata = ($metadataOutput -join [Environment]::NewLine) | ConvertFrom-Json
        $package = $metadata.packages | Where-Object { $_.name -eq $PackageName } | Select-Object -First 1
        if ($null -eq $package) {
            return $null
        }

        $binaryTarget = $package.targets | Where-Object { $_.kind -contains "bin" } | Select-Object -First 1
        if ($null -eq $binaryTarget) {
            return $null
        }

        $binaryNames = @($binaryTarget.name, $binaryTarget.name.Replace("-", "_")) | Select-Object -Unique
        $profileDirectory = Join-Path $metadata.target_directory (Join-Path $Target $Profile)
        foreach ($binaryName in $binaryNames) {
            $candidate = Join-Path $profileDirectory ($binaryName + ".exe")
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                return $candidate
            }
        }

        return $null
    }
    catch {
        return $null
    }
}

function Read-ManualCheck {
    param(
        [string]$Name,
        [string]$Instruction
    )

    Write-Host ""
    Write-Host $Name
    Write-Host $Instruction
    $answer = (Read-Host "Result: [P]ass, [F]ail, [S]kip").Trim().ToUpperInvariant()

    $status = "NOT RUN"
    if ($answer -eq "P") {
        $status = "PASS"
    }
    elseif ($answer -eq "F") {
        $status = "FAIL"
    }

    $notes = Read-Host "Notes (optional, do not include tokens, passwords, or secrets)"
    Add-Result -Name $Name -Status $status -Details $notes
    Write-Host "Recorded: $status"
}

Write-Host "meowCord Phase 0 Windows acceptance collector"
Write-Host "Repository: $RepoRoot"
Write-Host "Report directory: $OutputDirectory"
Write-Host "The collector never reads or records LIVEKIT_URL or LIVEKIT_TOKEN."
Write-Host ""

try {
    $os = Get-CimInstance Win32_OperatingSystem
    $osDescription = "$($os.Caption), version $($os.Version), build $($os.BuildNumber)"
}
catch {
    $osDescription = [System.Environment]::OSVersion.VersionString
}

$gitCommit = "unavailable"
try {
    $gitOutput = & git -C $RepoRoot rev-parse HEAD 2>$null
    if ($LASTEXITCODE -eq 0) {
        $gitCommit = ($gitOutput -join "").Trim()
    }
}
catch {
    $gitCommit = "unavailable"
}

Add-Result -Name "Host" -Status "INFO" -Details "$osDescription; PowerShell $($PSVersionTable.PSVersion); target $Target; repository commit $gitCommit"

Invoke-LoggedCommand -Name "rustc-version" -Executable "rustc" -Arguments @("--version") -WorkingDirectory $RepoRoot | Out-Null
Invoke-LoggedCommand -Name "cargo-version" -Executable "cargo" -Arguments @("--version") -WorkingDirectory $RepoRoot | Out-Null
Invoke-LoggedCommand -Name "rustup-active-toolchain" -Executable "rustup" -Arguments @("show", "active-toolchain") -WorkingDirectory $RepoRoot | Out-Null
Invoke-LoggedCommand -Name "rustup-installed-targets" -Executable "rustup" -Arguments @("target", "list", "--installed") -WorkingDirectory $RepoRoot | Out-Null
Invoke-LoggedCommand -Name "install-windows-msvc-target" -Executable "rustup" -Arguments @("target", "add", $Target) -WorkingDirectory $RepoRoot | Out-Null

Write-Host ""
Write-Host "=== Slint + Tokio Windows validation ==="
Invoke-Cargo -Name "slint-format" -Arguments @("fmt", "--manifest-path", $SlintManifest, "--", "--check") | Out-Null
Invoke-Cargo -Name "slint-check" -Arguments @("check", "--locked", "--manifest-path", $SlintManifest, "--target", $Target) | Out-Null
Invoke-Cargo -Name "slint-tests" -Arguments @("test", "--locked", "--manifest-path", $SlintManifest, "--target", $Target) | Out-Null
Invoke-Cargo -Name "slint-clippy" -Arguments @("clippy", "--locked", "--manifest-path", $SlintManifest, "--target", $Target, "--all-targets", "--", "-D", "warnings") | Out-Null
$slintReleaseBuildExit = Invoke-Cargo -Name "slint-release-build" -Arguments @("build", "--locked", "--manifest-path", $SlintManifest, "--target", $Target, "--release")
$slintExe = $null
if ($slintReleaseBuildExit -eq 0) {
    $slintExe = Get-CargoBinaryPath -Manifest $SlintManifest -PackageName "meowcord-slint-tokio-poc" -Profile "release"
}
if ($null -ne $slintExe -and (Test-Path -LiteralPath $slintExe -PathType Leaf)) {
    try {
        Write-Host ""
        Write-Host "Launching the Slint GUI. Complete each check while the window is open."
        $slintProcess = Start-Process -FilePath $slintExe -WorkingDirectory $RepoRoot -PassThru
        Read-ManualCheck -Name "Slint window opens and renders controls" -Instruction "Confirm the native window and Start/Cancel controls are visible."
        Read-ManualCheck -Name "Slint UI remains responsive during async work" -Instruction "Start the task and confirm the window remains movable and responsive while it runs."
        Read-ManualCheck -Name "Slint task completion, cancellation and restart" -Instruction "Verify normal completion, cancel-before-completion, then start a replacement task."
        Read-ManualCheck -Name "Slint close during active task" -Instruction "Start a new task and close the window before it completes; confirm shutdown invalidates pending UI updates and exits cleanly."
        Write-Host "Close the Slint window now."
        [void](Read-Host "Press Enter after the window has closed")
        [void]$slintProcess.WaitForExit(5000)
        $slintProcess.Refresh()
        if ($slintProcess.HasExited) {
            Add-Result -Name "Slint process exits after window close" -Status "PASS" -Details "Process exited with code $($slintProcess.ExitCode)"
        }
        else {
            Add-Result -Name "Slint process exits after window close" -Status "FAIL" -Details "Process was still running five seconds after the close prompt"
            $slintProcess | Stop-Process -Force -ErrorAction SilentlyContinue
        }
    }
    catch {
        Add-Result -Name "Slint interactive GUI checks" -Status "FAIL" -Details $_.Exception.Message
    }
}
else {
    Add-Result -Name "Slint interactive GUI checks" -Status "NOT RUN" -Details "Release executable was not found; inspect the Slint build logs."
}

Write-Host ""
Write-Host "=== LiveKit Windows audio validation ==="
Invoke-Cargo -Name "livekit-format" -Arguments @("fmt", "--manifest-path", $LiveKitManifest, "--", "--check") | Out-Null
Invoke-Cargo -Name "livekit-check" -Arguments @("check", "--locked", "--manifest-path", $LiveKitManifest, "--target", $Target) | Out-Null
Invoke-Cargo -Name "livekit-tests" -Arguments @("test", "--locked", "--manifest-path", $LiveKitManifest, "--target", $Target) | Out-Null
$livekitDebugBuildExit = Invoke-Cargo -Name "livekit-debug-build" -Arguments @("build", "--locked", "--manifest-path", $LiveKitManifest, "--target", $Target)
$livekitDebugExe = $null
if ($livekitDebugBuildExit -eq 0) {
    $livekitDebugExe = Get-CargoBinaryPath -Manifest $LiveKitManifest -PackageName "meowcord-livekit-windows-poc" -Profile "debug"
}
$smokeScript = Join-Path $RepoRoot "poc/livekit-windows/scripts/test-env-preflight.ps1"
if ($null -ne $livekitDebugExe -and (Test-Path -LiteralPath $livekitDebugExe -PathType Leaf)) {
    $currentPowerShell = (Get-Process -Id $PID).Path
    Invoke-LoggedCommand -Name "livekit-environment-preflight-smoke" -Executable $currentPowerShell -Arguments @("-NoProfile", "-File", $smokeScript, "-ExecutablePath", $livekitDebugExe) -WorkingDirectory $RepoRoot | Out-Null
}
else {
    Add-Result -Name "LiveKit environment preflight smoke" -Status "NOT RUN" -Details "Debug executable was not found; inspect the LiveKit build logs."
}

Invoke-Cargo -Name "livekit-clippy" -Arguments @("clippy", "--locked", "--manifest-path", $LiveKitManifest, "--target", $Target, "--all-targets", "--", "-D", "warnings") | Out-Null
$livekitReleaseBuildExit = Invoke-Cargo -Name "livekit-release-build" -Arguments @("build", "--locked", "--manifest-path", $LiveKitManifest, "--target", $Target, "--release")
$livekitReleaseExe = $null
if ($livekitReleaseBuildExit -eq 0) {
    $livekitReleaseExe = Get-CargoBinaryPath -Manifest $LiveKitManifest -PackageName "meowcord-livekit-windows-poc" -Profile "release"
}
if ($null -ne $livekitReleaseExe -and (Test-Path -LiteralPath $livekitReleaseExe -PathType Leaf)) {
    $deviceListExitCode = Invoke-LoggedCommand -Name "livekit-audio-device-enumeration" -Executable $livekitReleaseExe -Arguments @("--list-devices") -WorkingDirectory $RepoRoot
    if ($deviceListExitCode -eq 0) {
        Read-ManualCheck -Name "LiveKit recording and playout device enumeration" -Instruction "Review the device-enumeration log and confirm the expected real microphone and speaker devices appear."
        Read-ManualCheck -Name "LiveKit device selection" -Instruction "Select valid device IDs and verify an invalid ID produces a clear error."
        Read-ManualCheck -Name "LiveKit bidirectional two-client audio" -Instruction "Using two independent clients in the same room, confirm both participants can actually hear one another."
        Read-ManualCheck -Name "LiveKit microphone mute and unmute" -Instruction "Mute and unmute each publisher and confirm the remote participant hears the expected change."
        Read-ManualCheck -Name "LiveKit local speaker mute policy" -Instruction "Confirm speaker mute affects only the local listener and does not override a publisher-muted track."
        Read-ManualCheck -Name "LiveKit AEC acoustic echo test" -Instruction "With two clients, compare speaker-to-microphone echo and confirm the enabled AEC reduces audible echo."
        Read-ManualCheck -Name "LiveKit noise suppression and gain control test" -Instruction "Run repeatable quiet and noisy input checks; record observed noise suppression and level consistency without assuming configuration guarantees quality."
        Read-ManualCheck -Name "LiveKit disconnect, reconnect and device-removal cleanup" -Instruction "Exercise quit, Ctrl+C, remote disconnect, reconnect and device removal; check that audio resources are released."
        Read-ManualCheck -Name "LiveKit publish-denied token cleanup" -Instruction "Using a short-lived token without microphone publish permission, confirm publication failure tears down the room and preserves the original error."
    }
    else {
        Add-Result -Name "LiveKit physical audio checks" -Status "NOT RUN" -Details "Device enumeration command failed; inspect the device-enumeration log."
    }
}
else {
    Add-Result -Name "LiveKit physical audio checks" -Status "NOT RUN" -Details "Release executable was not found; inspect the LiveKit build logs."
}

$reportPath = Join-Path $OutputDirectory "phase0-acceptance.md"
$reportLines = New-Object System.Collections.Generic.List[string]
$reportLines.Add("# meowCord Phase 0 Windows Acceptance Report")
$reportLines.Add("")
$reportLines.Add("- Generated: $(Get-Date -Format "yyyy-MM-dd HH:mm:ss zzz")")
$reportLines.Add("- Host: $osDescription")
$reportLines.Add("- PowerShell: $($PSVersionTable.PSVersion)")
$reportLines.Add("- Target: $Target")
$reportLines.Add("- Repository commit: $gitCommit")
$reportLines.Add("")
$reportLines.Add("## Results")
$reportLines.Add("")
foreach ($result in $script:Results) {
    $details = ([string]$result.Details).Replace("|", "\|").Replace([Environment]::NewLine, " ")
    if ([string]::IsNullOrWhiteSpace($details)) {
        $details = "No notes"
    }
    $line = "- **$($result.Status): $($result.Name)**. $details"
    if (-not [string]::IsNullOrWhiteSpace($result.Log)) {
        $line += " Log: $($result.Log)."
    }
    $reportLines.Add($line)
}
$reportLines.Add("")
$reportLines.Add("## Credential handling")
$reportLines.Add("")
$reportLines.Add("This report does not read or record LIVEKIT_URL or LIVEKIT_TOKEN. Review any manually entered notes before sharing. Do not attach terminal screenshots that expose tokens or API secrets.")
$reportLines.Add("")
$reportLines.Add("## Follow-up")
$reportLines.Add("")
$reportLines.Add("Resolve every FAIL and NOT RUN result. CI/build success does not replace the physical GUI, device, acoustic and two-client acceptance checks.")

Set-Content -LiteralPath $reportPath -Value $reportLines -Encoding UTF8
Write-Host ""
Write-Host "Acceptance report saved to: $reportPath"
Write-Host "Review all FAIL and NOT RUN items before treating Phase 0 as accepted."

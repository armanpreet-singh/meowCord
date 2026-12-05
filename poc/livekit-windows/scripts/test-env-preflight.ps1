param(
    [Parameter(Mandatory = $true)]
    [string]$ExecutablePath
)

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false

if (-not (Test-Path -LiteralPath $ExecutablePath -PathType Leaf)) {
    throw "LiveKit PoC executable not found: $ExecutablePath"
}

$script:ExecutablePath = (Resolve-Path -LiteralPath $ExecutablePath).Path
$script:UrlMarker = "wss://preflight-smoke.invalid"
$script:TokenMarker = "PREFLIGHT_SMOKE_TOKEN_MUST_NOT_BE_PRINTED"

$originalUrl = [Environment]::GetEnvironmentVariable("LIVEKIT_URL", "Process")
$originalToken = [Environment]::GetEnvironmentVariable("LIVEKIT_TOKEN", "Process")

function Set-ProcessEnvironmentVariable {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,
        [AllowNull()]
        [string]$Value,
        [switch]$Remove
    )

    if ($Remove) {
        # Remove through PowerShell's process environment provider. Setting a
        # variable to $null can be surfaced as an empty value to child processes.
        Remove-Item -LiteralPath "Env:$Name" -ErrorAction SilentlyContinue
    }
    else {
        [Environment]::SetEnvironmentVariable($Name, $Value, "Process")
    }
}

function Invoke-PreflightCase {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,
        [Parameter(Mandatory = $true)]
        [string]$ExpectedMessage
    )

    $stdoutPath = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString() + ".stdout")
    $stderrPath = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString() + ".stderr")

    try {
        $process = Start-Process -FilePath $script:ExecutablePath -ArgumentList @("--join") -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
        $exitCode = $process.ExitCode
        $stdoutText = if (Test-Path -LiteralPath $stdoutPath) { Get-Content -LiteralPath $stdoutPath -Raw } else { "" }
        $stderrText = if (Test-Path -LiteralPath $stderrPath) { Get-Content -LiteralPath $stderrPath -Raw } else { "" }
        $outputText = [string]::Join([Environment]::NewLine, @($stdoutText, $stderrText))
    }
    finally {
        Remove-Item -LiteralPath $stdoutPath, $stderrPath -Force -ErrorAction SilentlyContinue
    }

    if ($exitCode -ne 1) {
        throw "$Name failed: expected exit code 1, received $exitCode."
    }

    if (-not $outputText.Contains($ExpectedMessage)) {
        $safeOutput = $outputText.Replace($script:UrlMarker, "[REDACTED_URL]").Replace($script:TokenMarker, "[REDACTED_TOKEN]")
        throw "$Name failed: expected preflight error was not found. Captured output: $safeOutput"
    }

    if ($outputText.Contains($script:UrlMarker) -or $outputText.Contains($script:TokenMarker)) {
        throw "$Name failed: a supplied configuration value was printed."
    }

    if ($outputText -match "Voice processing configured|Connected to LiveKit room|Microphone track published") {
        throw "$Name failed: room/audio startup continued after invalid configuration."
    }

    Write-Host "PASS: $Name"
}

try {
    # URL cases. A non-empty token is supplied so URL validation is the first failure.
    Set-ProcessEnvironmentVariable -Name "LIVEKIT_TOKEN" -Value $script:TokenMarker
    foreach ($case in @(
        @{ Name = "missing LIVEKIT_URL"; Unset = $true; Message = "LIVEKIT_URL is required when using --join" },
        @{ Name = "empty LIVEKIT_URL"; Value = ""; Message = "LIVEKIT_URL must not be empty when using --join" },
        @{ Name = "space-only LIVEKIT_URL"; Value = " "; Message = "LIVEKIT_URL must not be empty when using --join" },
        @{ Name = "tab-only LIVEKIT_URL"; Value = "`t"; Message = "LIVEKIT_URL must not be empty when using --join" },
        @{ Name = "newline-only LIVEKIT_URL"; Value = "`n"; Message = "LIVEKIT_URL must not be empty when using --join" },
        @{ Name = "mixed-whitespace LIVEKIT_URL"; Value = " `t`n "; Message = "LIVEKIT_URL must not be empty when using --join" }
    )) {
        if ($case.Unset) {
            Set-ProcessEnvironmentVariable -Name "LIVEKIT_URL" -Remove
        }
        else {
            Set-ProcessEnvironmentVariable -Name "LIVEKIT_URL" -Value $case.Value
        }
        Invoke-PreflightCase -Name $case.Name -ExpectedMessage $case.Message
    }

    # Token cases. A non-empty URL is supplied so token validation is exercised.
    Set-ProcessEnvironmentVariable -Name "LIVEKIT_URL" -Value $script:UrlMarker
    foreach ($case in @(
        @{ Name = "missing LIVEKIT_TOKEN"; Unset = $true; Message = "LIVEKIT_TOKEN is required when using --join" },
        @{ Name = "empty LIVEKIT_TOKEN"; Value = ""; Message = "LIVEKIT_TOKEN must not be empty when using --join" },
        @{ Name = "space-only LIVEKIT_TOKEN"; Value = " "; Message = "LIVEKIT_TOKEN must not be empty when using --join" },
        @{ Name = "tab-only LIVEKIT_TOKEN"; Value = "`t"; Message = "LIVEKIT_TOKEN must not be empty when using --join" },
        @{ Name = "newline-only LIVEKIT_TOKEN"; Value = "`n"; Message = "LIVEKIT_TOKEN must not be empty when using --join" },
        @{ Name = "mixed-whitespace LIVEKIT_TOKEN"; Value = " `t`n "; Message = "LIVEKIT_TOKEN must not be empty when using --join" }
    )) {
        if ($case.Unset) {
            Set-ProcessEnvironmentVariable -Name "LIVEKIT_TOKEN" -Remove
        }
        else {
            Set-ProcessEnvironmentVariable -Name "LIVEKIT_TOKEN" -Value $case.Value
        }
        Invoke-PreflightCase -Name $case.Name -ExpectedMessage $case.Message
    }

    Write-Host "All 12 LiveKit environment preflight smoke cases passed."
}
finally {
    if ($null -eq $originalUrl) {
        Set-ProcessEnvironmentVariable -Name "LIVEKIT_URL" -Remove
    }
    else {
        Set-ProcessEnvironmentVariable -Name "LIVEKIT_URL" -Value $originalUrl
    }

    if ($null -eq $originalToken) {
        Set-ProcessEnvironmentVariable -Name "LIVEKIT_TOKEN" -Remove
    }
    else {
        Set-ProcessEnvironmentVariable -Name "LIVEKIT_TOKEN" -Value $originalToken
    }
}

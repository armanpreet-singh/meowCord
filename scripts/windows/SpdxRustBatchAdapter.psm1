Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "SpdxValidatorProtocol.psm1") -Force

function New-SpdxRustProcessStartInfo {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$ExecutablePath,

        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$WorkingDirectory
    )

    if ([string]::IsNullOrWhiteSpace($ExecutablePath)) {
        throw "Rust SPDX validator executable path is required."
    }
    if ([string]::IsNullOrWhiteSpace($WorkingDirectory)) {
        throw "Rust SPDX validator working directory is required."
    }

    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $ExecutablePath
    $startInfo.WorkingDirectory = $WorkingDirectory
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardInput = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    return $startInfo
}

function Invoke-SpdxRustValidationBatch {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]]$Expressions,

        [Parameter(Mandatory = $true)]
        [string]$ExecutablePath,

        [Parameter(Mandatory = $true)]
        [string]$WorkingDirectory
    )

    if (-not (Test-Path -LiteralPath $ExecutablePath -PathType Leaf)) {
        throw "Rust SPDX validator executable not found: $ExecutablePath. Build it with cargo build --release --locked --manifest-path tools/spdx-validator/Cargo.toml."
    }
    if (-not [System.BitConverter]::IsLittleEndian) {
        throw "The SPDX validator framing protocol requires a little-endian host."
    }

    $utf8 = [System.Text.UTF8Encoding]::new($false, $true)
    $startInfo = New-SpdxRustProcessStartInfo -ExecutablePath $ExecutablePath -WorkingDirectory $WorkingDirectory
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $startInfo
    $records = New-Object System.Collections.Generic.List[object]

    try {
        if (-not $process.Start()) {
            throw "The Rust SPDX validator process could not be started."
        }

        $inputStream = $process.StandardInput.BaseStream
        $outputStream = $process.StandardOutput.BaseStream
        foreach ($expression in $Expressions) {
            if ($null -eq $expression) {
                $expression = ""
            }

            Write-SpdxRustFrame -Stream $inputStream -Value ([string]$expression) -Encoding $utf8 -MaximumBytes 1048576 -FieldName "input expression"
            $inputStream.Flush()

            $record = Read-SpdxRustRecord -Stream $outputStream -Encoding $utf8 -MaximumFieldBytes 4194304
            [void]$records.Add($record)
        }

        $process.StandardInput.Close()
        $trailingByte = $outputStream.ReadByte()
        if ($trailingByte -ne -1) {
            throw "Rust SPDX validator returned unexpected bytes after the final six-field record."
        }

        $process.WaitForExit()
        $standardError = $process.StandardError.ReadToEnd()
        if ($process.ExitCode -ne 0) {
            throw "Rust SPDX validator exited with code $($process.ExitCode). $standardError"
        }

        return $records.ToArray()
    }
    catch {
        $failureMessage = $_.Exception.Message
        $standardError = ""
        try {
            if (-not $process.HasExited) {
                $process.Kill()
                $process.WaitForExit()
            }
        }
        catch {
        }
        try {
            $standardError = $process.StandardError.ReadToEnd()
        }
        catch {
        }

        if ([string]::IsNullOrWhiteSpace($standardError)) {
            throw "Rust SPDX validator failed: $failureMessage"
        }
        throw "Rust SPDX validator failed: $failureMessage Stderr: $standardError"
    }
    finally {
        $process.Dispose()
    }
}

Export-ModuleMember -Function New-SpdxRustProcessStartInfo, Invoke-SpdxRustValidationBatch

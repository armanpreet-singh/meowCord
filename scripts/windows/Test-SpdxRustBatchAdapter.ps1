[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "SpdxRustBatchAdapter.psm1") -Force

$script:Assertions = 0
function Assert-Equal {
    param([string]$Name,[AllowNull()][object]$Expected,[AllowNull()][object]$Actual)
    if ([string]$Expected -cne [string]$Actual) {
        throw "$Name failed: expected '$Expected', got '$Actual'."
    }
    $script:Assertions++
}
function Assert-Throws {
    param([string]$Name,[scriptblock]$Action,[string]$ExpectedMessage)
    try { & $Action }
    catch {
        if ($_.Exception.Message -notlike "*$ExpectedMessage*") {
            throw "$Name failed with unexpected error: $($_.Exception.Message)"
        }
        $script:Assertions++
        return
    }
    throw "$Name did not throw the expected error containing '$ExpectedMessage'."
}

# Construct, but do not start, a process using the exact redirected-stream
# settings required by the Rust length-prefixed stdin/stdout protocol.
$executablePath = Join-Path $env:TEMP "spdx-validator-not-launched-$PID.exe"
$workingDirectory = $PSScriptRoot
$startInfo = New-SpdxRustProcessStartInfo -ExecutablePath $executablePath -WorkingDirectory $workingDirectory
Assert-Equal -Name "process executable path" -Expected $executablePath -Actual $startInfo.FileName
Assert-Equal -Name "process working directory" -Expected $workingDirectory -Actual $startInfo.WorkingDirectory
Assert-Equal -Name "shell execution disabled" -Expected $false -Actual $startInfo.UseShellExecute
Assert-Equal -Name "window creation disabled" -Expected $true -Actual $startInfo.CreateNoWindow
Assert-Equal -Name "standard input redirected" -Expected $true -Actual $startInfo.RedirectStandardInput
Assert-Equal -Name "standard output redirected" -Expected $true -Actual $startInfo.RedirectStandardOutput
Assert-Equal -Name "standard error redirected" -Expected $true -Actual $startInfo.RedirectStandardError

Assert-Throws -Name "empty executable path rejected" -ExpectedMessage "executable path is required" -Action {
    New-SpdxRustProcessStartInfo -ExecutablePath "" -WorkingDirectory $workingDirectory
}
Assert-Throws -Name "empty working directory rejected" -ExpectedMessage "working directory is required" -Action {
    New-SpdxRustProcessStartInfo -ExecutablePath $executablePath -WorkingDirectory ""
}

$missingExecutable = Join-Path $env:TEMP "spdx-validator-missing-$PID.exe"
Assert-Throws -Name "missing Rust executable fails before process start" -ExpectedMessage "Rust SPDX validator executable not found" -Action {
    Invoke-SpdxRustValidationBatch -Expressions @("MIT") -ExecutablePath $missingExecutable -WorkingDirectory $workingDirectory
}

# Empty license expressions are valid golden inputs and must survive PowerShell
# parameter binding so the protocol can send a zero-length UTF-8 frame.
Assert-Throws -Name "empty expression reaches executable preflight" -ExpectedMessage "Rust SPDX validator executable not found" -Action {
    Invoke-SpdxRustValidationBatch -Expressions @("") -ExecutablePath $missingExecutable -WorkingDirectory $workingDirectory
}

Write-Host "[PASS] SPDX Rust batch adapter preflight tests passed ($script:Assertions assertions; no process or Rust executable launched)."

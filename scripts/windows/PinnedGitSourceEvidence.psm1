Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$script:PinnedGitStores = @{}

function Assert-PinnedGitRepository {
    param([Parameter(Mandatory = $true)][string]$Repository)
    if ($Repository -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') {
        throw "Pinned Git source repository must be an owner/name slug; found '$Repository'."
    }
    return $Repository
}

function Assert-PinnedGitCommit {
    param([Parameter(Mandatory = $true)][string]$Commit)
    if ($Commit -notmatch '^[0-9a-fA-F]{40}$') {
        throw "Pinned Git source commit must be an immutable 40-character SHA; found '$Commit'."
    }
    return $Commit.ToLowerInvariant()
}

function Assert-PinnedGitPath {
    param([Parameter(Mandatory = $true)][string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or
        $normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe or empty pinned Git source path: '$Path'."
    }
    return $normalized.Trim("/")
}

function Test-PinnedGitTransientTransportFailure {
    param([Parameter(Mandatory = $true)][AllowEmptyString()][string]$Message)
    return $Message -match '(?i)empty reply from server|remote end hung up unexpectedly|early EOF|connection reset|failed to connect|operation timed out|timed out|HTTP/2 stream .* was not closed cleanly|TLS connection was non-properly terminated|HTTP 429|HTTP 502|HTTP 503|HTTP 504|\b(?:429|502|503|504)\b'
}

function Get-GitBlobSha1FromBytes {
    param([Parameter(Mandatory = $true)][AllowEmptyCollection()][byte[]]$Bytes)
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $Bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $Bytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($Bytes, 0, $payload, $prefix.Length, $Bytes.Length)
    $sha = [System.Security.Cryptography.SHA1]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-", "").ToLowerInvariant()
    }
    finally {
        $sha.Dispose()
    }
}

function Get-PinnedRawSourceUrl {
    param(
        [Parameter(Mandatory = $true)][string]$Repository,
        [Parameter(Mandatory = $true)][string]$Commit,
        [Parameter(Mandatory = $true)][string]$Path
    )
    $Repository = Assert-PinnedGitRepository -Repository $Repository
    $Commit = Assert-PinnedGitCommit -Commit $Commit
    $Path = Assert-PinnedGitPath -Path $Path
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    return "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
}

function Get-PinnedGitBlobSha1 {
    param(
        [Parameter(Mandatory = $true)][string]$Repository,
        [Parameter(Mandatory = $true)][string]$Commit,
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$GitRemoteUrl
    )
    $Repository = Assert-PinnedGitRepository -Repository $Repository
    $Commit = Assert-PinnedGitCommit -Commit $Commit
    $Path = Assert-PinnedGitPath -Path $Path
    if ([string]::IsNullOrWhiteSpace($GitRemoteUrl)) {
        $GitRemoteUrl = "https://github.com/$Repository.git"
    }
    $key = "$Repository|$Commit|$GitRemoteUrl"

    if (-not $script:PinnedGitStores.ContainsKey($key)) {
        $gitDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-pinned-source-" + [guid]::NewGuid().ToString("N"))
        New-Item -ItemType Directory -Path $gitDirectory -Force | Out-Null
        try {
            & git -C $gitDirectory init --quiet
            if ($LASTEXITCODE -ne 0) { throw "Could not initialize the isolated pinned-source Git object store." }
            $fetchSucceeded = $false
            $fetchOutput = @()
            for ($attempt = 1; $attempt -le 4; $attempt++) {
                $fetchOutput = @(& git -C $gitDirectory fetch --quiet --no-tags --depth=1 $GitRemoteUrl $Commit 2>&1 | ForEach-Object { $_.ToString() })
                $fetchExitCode = $LASTEXITCODE
                if ($fetchExitCode -eq 0) {
                    $fetchSucceeded = $true
                    break
                }
                $fetchMessage = $fetchOutput -join [Environment]::NewLine
                $transientTransportFailure = Test-PinnedGitTransientTransportFailure -Message $fetchMessage
                if (-not $transientTransportFailure -or $attempt -eq 4) {
                    throw "Could not fetch immutable commit $Commit from $GitRemoteUrl using Git transport (exit $fetchExitCode). $fetchMessage"
                }
                $delaySeconds = 5 * $attempt
                Write-Warning "Transient Git transport failure fetching pinned $Repository@$Commit (attempt $attempt/4). Retrying in $delaySeconds seconds."
                Start-Sleep -Seconds $delaySeconds
            }
            if (-not $fetchSucceeded) {
                throw "Could not fetch immutable commit $Commit from $GitRemoteUrl after four Git transport attempts. $($fetchOutput -join [Environment]::NewLine)"
            }
            $script:PinnedGitStores[$key] = $gitDirectory
        }
        catch {
            if (Test-Path -LiteralPath $gitDirectory) {
                Remove-Item -LiteralPath $gitDirectory -Recurse -Force
            }
            throw
        }
    }

    $gitDirectory = [string]$script:PinnedGitStores[$key]
    $objectSpec = "{0}:{1}" -f $Commit, $Path
    $blobOutput = & git -C $gitDirectory rev-parse --verify $objectSpec 2>$null
    $gitExitCode = $LASTEXITCODE
    $blob = ($blobOutput | Out-String).Trim().ToLowerInvariant()
    if ($gitExitCode -ne 0 -or $blob -notmatch '^[0-9a-f]{40}$') {
        throw "Pinned upstream Git tree has no regular blob for $Repository/$Path at commit $Commit."
    }
    return $blob
}


function Get-PinnedGitTreeEntry {
    param(
        [Parameter(Mandatory = $true)][string]$Repository,
        [Parameter(Mandatory = $true)][string]$Commit,
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$GitRemoteUrl
    )
    $Repository = Assert-PinnedGitRepository -Repository $Repository
    $Commit = Assert-PinnedGitCommit -Commit $Commit
    $Path = Assert-PinnedGitPath -Path $Path
    if ([string]::IsNullOrWhiteSpace($GitRemoteUrl)) {
        $GitRemoteUrl = "https://github.com/$Repository.git"
    }

    # Ensure the immutable commit is present in the isolated object store.
    $blob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path -GitRemoteUrl $GitRemoteUrl
    $storeKey = "$Repository|$Commit|$GitRemoteUrl"
    $gitDirectory = [string]$script:PinnedGitStores[$storeKey]
    $entryOutput = @(& git -C $gitDirectory ls-tree $Commit -- $Path 2>&1)
    $gitExitCode = $LASTEXITCODE
    if ($gitExitCode -ne 0) {
        throw "Could not inspect pinned Git tree entry for $Repository/$Path at $Commit. $($entryOutput -join [Environment]::NewLine)"
    }
    $entries = @()
    foreach ($line in $entryOutput) {
        $text = $line.ToString()
        if ($text -match '^([0-7]{6})\s+(blob|tree|commit)\s+([0-9a-f]{40})\t(.+)
    param(
        [Parameter(Mandatory = $true)][string]$Repository,
        [Parameter(Mandatory = $true)][string]$Commit,
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Destination,
        [string]$GitRemoteUrl
    )
    $Repository = Assert-PinnedGitRepository -Repository $Repository
    $Commit = Assert-PinnedGitCommit -Commit $Commit
    $Path = Assert-PinnedGitPath -Path $Path
    if ([string]::IsNullOrWhiteSpace($GitRemoteUrl)) {
        $GitRemoteUrl = "https://github.com/$Repository.git"
    }
    $rawUrl = Get-PinnedRawSourceUrl -Repository $Repository -Commit $Commit -Path $Path
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path -GitRemoteUrl $GitRemoteUrl

    $storeKey = "$Repository|$Commit|$GitRemoteUrl"
    if (-not $script:PinnedGitStores.ContainsKey($storeKey)) {
        throw "Pinned Git source object store was not initialized for $Repository@$Commit."
    }
    $gitDirectory = [string]$script:PinnedGitStores[$storeKey]
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null

    # Read the exact blob bytes from the already-fetched immutable commit. This avoids
    # a second, independently rate-limited raw.githubusercontent.com request.
    $gitCommand = Get-Command git -ErrorAction Stop
    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $gitCommand.Source
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    foreach ($argument in @("-C", $gitDirectory, "cat-file", "blob", $expectedBlob)) {
        $startInfo.ArgumentList.Add([string]$argument)
    }

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $startInfo
    $fileStream = $null
    try {
        if (-not $process.Start()) {
            throw "Could not start Git to read pinned blob $expectedBlob."
        }
        $fileStream = [System.IO.File]::Create($Destination)
        $process.StandardOutput.BaseStream.CopyTo($fileStream)
        $fileStream.Flush()
        $fileStream.Dispose()
        $fileStream = $null
        $stderr = $process.StandardError.ReadToEnd()
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) {
            if (Test-Path -LiteralPath $Destination) {
                Remove-Item -LiteralPath $Destination -Force
            }
            throw "Could not read pinned Git blob $expectedBlob for $Repository/$Path at commit $Commit. $stderr"
        }
    }
    catch {
        if (Test-Path -LiteralPath $Destination) {
            Remove-Item -LiteralPath $Destination -Force
        }
        throw
    }
    finally {
        if ($null -ne $fileStream) {
            $fileStream.Dispose()
        }
        $process.Dispose()
    }

    $bytes = [System.IO.File]::ReadAllBytes($Destination)
    if ($bytes.Length -eq 0) {
        # Git represents an empty regular file as the SHA-1 of the "blob 0\\0" header.
        $emptyBlobHeader = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f 0) + [char]0)
        $emptyBlobHasher = [System.Security.Cryptography.SHA1]::Create()
        try {
            $actualBlob = ([System.BitConverter]::ToString($emptyBlobHasher.ComputeHash($emptyBlobHeader))).Replace("-", "").ToLowerInvariant()
        }
        finally {
            $emptyBlobHasher.Dispose()
        }
    }
    else {
        $actualBlob = Get-GitBlobSha1FromBytes -Bytes $bytes
    }
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    $sha256 = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash.ToLowerInvariant()
    return [pscustomobject]@{
        Repository = $Repository
        Commit = $Commit
        SourcePath = $Path
        RawUrl = $rawUrl
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = $sha256
    }
}

function Clear-PinnedGitSourceStores {
    foreach ($gitDirectory in @($script:PinnedGitStores.Values)) {
        if (Test-Path -LiteralPath $gitDirectory) {
            Remove-Item -LiteralPath $gitDirectory -Recurse -Force
        }
    }
    $script:PinnedGitStores.Clear()
}

Export-ModuleMember -Function Test-PinnedGitTransientTransportFailure, Get-GitBlobSha1FromBytes, Get-PinnedRawSourceUrl, Get-PinnedGitBlobSha1, Get-PinnedGitTreeEntry, Get-PinnedGitSourceFile, Clear-PinnedGitSourceStores
) {
            if ($Matches[4] -ceq $Path) {
                $entries += [pscustomobject]@{
                    Mode = $Matches[1]
                    Type = $Matches[2]
                    ObjectSha = $Matches[3]
                    Path = $Matches[4]
                }
            }
        }
    }
    if ($entries.Count -ne 1 -or $entries[0].Type -cne "blob" -or $entries[0].ObjectSha -cne $blob) {
        throw "Pinned Git tree entry is missing, ambiguous or inconsistent for $Repository/$Path at $Commit."
    }
    return $entries[0]
}

function Get-PinnedGitSourceFile {
    param(
        [Parameter(Mandatory = $true)][string]$Repository,
        [Parameter(Mandatory = $true)][string]$Commit,
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Destination,
        [string]$GitRemoteUrl
    )
    $Repository = Assert-PinnedGitRepository -Repository $Repository
    $Commit = Assert-PinnedGitCommit -Commit $Commit
    $Path = Assert-PinnedGitPath -Path $Path
    if ([string]::IsNullOrWhiteSpace($GitRemoteUrl)) {
        $GitRemoteUrl = "https://github.com/$Repository.git"
    }
    $rawUrl = Get-PinnedRawSourceUrl -Repository $Repository -Commit $Commit -Path $Path
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path -GitRemoteUrl $GitRemoteUrl

    $storeKey = "$Repository|$Commit|$GitRemoteUrl"
    if (-not $script:PinnedGitStores.ContainsKey($storeKey)) {
        throw "Pinned Git source object store was not initialized for $Repository@$Commit."
    }
    $gitDirectory = [string]$script:PinnedGitStores[$storeKey]
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null

    # Read the exact blob bytes from the already-fetched immutable commit. This avoids
    # a second, independently rate-limited raw.githubusercontent.com request.
    $gitCommand = Get-Command git -ErrorAction Stop
    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $gitCommand.Source
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    foreach ($argument in @("-C", $gitDirectory, "cat-file", "blob", $expectedBlob)) {
        $startInfo.ArgumentList.Add([string]$argument)
    }

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $startInfo
    $fileStream = $null
    try {
        if (-not $process.Start()) {
            throw "Could not start Git to read pinned blob $expectedBlob."
        }
        $fileStream = [System.IO.File]::Create($Destination)
        $process.StandardOutput.BaseStream.CopyTo($fileStream)
        $fileStream.Flush()
        $fileStream.Dispose()
        $fileStream = $null
        $stderr = $process.StandardError.ReadToEnd()
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) {
            if (Test-Path -LiteralPath $Destination) {
                Remove-Item -LiteralPath $Destination -Force
            }
            throw "Could not read pinned Git blob $expectedBlob for $Repository/$Path at commit $Commit. $stderr"
        }
    }
    catch {
        if (Test-Path -LiteralPath $Destination) {
            Remove-Item -LiteralPath $Destination -Force
        }
        throw
    }
    finally {
        if ($null -ne $fileStream) {
            $fileStream.Dispose()
        }
        $process.Dispose()
    }

    $bytes = [System.IO.File]::ReadAllBytes($Destination)
    if ($bytes.Length -eq 0) {
        # Git represents an empty regular file as the SHA-1 of the "blob 0\\0" header.
        $emptyBlobHeader = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f 0) + [char]0)
        $emptyBlobHasher = [System.Security.Cryptography.SHA1]::Create()
        try {
            $actualBlob = ([System.BitConverter]::ToString($emptyBlobHasher.ComputeHash($emptyBlobHeader))).Replace("-", "").ToLowerInvariant()
        }
        finally {
            $emptyBlobHasher.Dispose()
        }
    }
    else {
        $actualBlob = Get-GitBlobSha1FromBytes -Bytes $bytes
    }
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    $sha256 = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash.ToLowerInvariant()
    return [pscustomobject]@{
        Repository = $Repository
        Commit = $Commit
        SourcePath = $Path
        RawUrl = $rawUrl
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = $sha256
    }
}

function Clear-PinnedGitSourceStores {
    foreach ($gitDirectory in @($script:PinnedGitStores.Values)) {
        if (Test-Path -LiteralPath $gitDirectory) {
            Remove-Item -LiteralPath $gitDirectory -Recurse -Force
        }
    }
    $script:PinnedGitStores.Clear()
}

Export-ModuleMember -Function Test-PinnedGitTransientTransportFailure, Get-GitBlobSha1FromBytes, Get-PinnedRawSourceUrl, Get-PinnedGitBlobSha1, Get-PinnedGitSourceFile, Clear-PinnedGitSourceStores

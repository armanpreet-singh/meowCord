[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$queueScript = Join-Path $PSScriptRoot "New-PackageLicenseReviewQueue.ps1"
if (-not (Test-Path -LiteralPath $queueScript -PathType Leaf)) {
    throw "Queue generator not found: $queueScript"
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-review-queue-smoke-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Description)
    if ([string]$Actual -cne [string]$Expected) {
        throw "$Description failed. Expected '$Expected', got '$Actual'."
    }
}

try {
    $inventory = @(
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "valid-with-evidence"; Version = "1.0.0"; Source = "registry"; LicenseExpression = "MIT"; LicenseFileDeclared = ""; LicenseFileExists = "False"; LicenseEvidenceFileCount = "1"; PackageId = "fixture#valid@1.0.0" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "custom-no-evidence"; Version = "1.0.0"; Source = "registry"; LicenseExpression = "LicenseRef-Vendor OR MIT"; LicenseFileDeclared = ""; LicenseFileExists = "False"; LicenseEvidenceFileCount = "0"; PackageId = "fixture#custom@1.0.0" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "custom-with-evidence"; Version = "1.0.0"; Source = "registry"; LicenseExpression = "LicenseRef-Vendor OR MIT"; LicenseFileDeclared = ""; LicenseFileExists = "False"; LicenseEvidenceFileCount = "2"; PackageId = "fixture#custom-evidence@1.0.0" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "legacy-no-evidence"; Version = "1.0.0"; Source = "registry"; LicenseExpression = "MIT/Apache-2.0"; LicenseFileDeclared = ""; LicenseFileExists = "False"; LicenseEvidenceFileCount = "0"; PackageId = "fixture#legacy@1.0.0" },
        [pscustomobject]@{ Project = "fixture"; Kind = "workspace"; Name = "root-no-license"; Version = "0.1.0"; Source = "local"; LicenseExpression = ""; LicenseFileDeclared = ""; LicenseFileExists = "False"; LicenseEvidenceFileCount = "0"; PackageId = "fixture#root@0.1.0" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "valid-no-evidence"; Version = "1.0.0"; Source = "registry"; LicenseExpression = "Apache-2.0"; LicenseFileDeclared = ""; LicenseFileExists = "False"; LicenseEvidenceFileCount = "0"; PackageId = "fixture#valid-missing@1.0.0" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "native-with-evidence"; Version = "1.0.0"; Source = "registry"; LicenseExpression = "Apache-2.0"; LicenseFileDeclared = ""; LicenseFileExists = "False"; LicenseEvidenceFileCount = "1"; PackageId = "fixture#native@1.0.0" }
    )

    $spdx = @(
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "valid-with-evidence"; Version = "1.0.0"; PackageId = "fixture#valid@1.0.0"; LicenseExpression = "MIT"; ValidationStatus = "VALID"; UsedLicenseIds = "MIT"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "ok" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "custom-no-evidence"; Version = "1.0.0"; PackageId = "fixture#custom@1.0.0"; LicenseExpression = "LicenseRef-Vendor OR MIT"; ValidationStatus = "VALID_WITH_CUSTOM_REFERENCE"; UsedLicenseIds = "MIT"; UsedExceptionIds = ""; CustomLicenseRefs = "LicenseRef-Vendor"; CustomExceptionRefs = ""; Diagnostics = "custom" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "custom-with-evidence"; Version = "1.0.0"; PackageId = "fixture#custom-evidence@1.0.0"; LicenseExpression = "LicenseRef-Vendor OR MIT"; ValidationStatus = "VALID_WITH_CUSTOM_REFERENCE"; UsedLicenseIds = "MIT"; UsedExceptionIds = ""; CustomLicenseRefs = "LicenseRef-Vendor"; CustomExceptionRefs = ""; Diagnostics = "custom" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "legacy-no-evidence"; Version = "1.0.0"; PackageId = "fixture#legacy@1.0.0"; LicenseExpression = "MIT/Apache-2.0"; ValidationStatus = "NON_STANDARD_SEPARATOR"; UsedLicenseIds = ""; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "slash" },
        [pscustomobject]@{ Project = "fixture"; Kind = "workspace"; Name = "root-no-license"; Version = "0.1.0"; PackageId = "fixture#root@0.1.0"; LicenseExpression = ""; ValidationStatus = "NO_LICENSE_DECLARATION"; UsedLicenseIds = ""; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "missing" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "valid-no-evidence"; Version = "1.0.0"; PackageId = "fixture#valid-missing@1.0.0"; LicenseExpression = "Apache-2.0"; ValidationStatus = "VALID"; UsedLicenseIds = "Apache-2.0"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "ok" },
        [pscustomobject]@{ Project = "fixture"; Kind = "dependency"; Name = "native-with-evidence"; Version = "1.0.0"; PackageId = "fixture#native@1.0.0"; LicenseExpression = "Apache-2.0"; ValidationStatus = "VALID"; UsedLicenseIds = "Apache-2.0"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "ok" }
    )

    $evidence = @(
        [pscustomobject]@{ Project = "fixture"; Package = "valid-with-evidence"; Version = "1.0.0"; PackageId = "fixture#valid@1.0.0"; RelativePath = "LICENSE-MIT"; ArtifactPath = (Join-Path $tempRoot "license-files/fixture/valid-1.0/LICENSE-MIT"); SizeBytes = "100"; Sha256 = ("a" * 64) },
        [pscustomobject]@{ Project = "fixture"; Package = "custom-with-evidence"; Version = "1.0.0"; PackageId = "fixture#custom-evidence@1.0.0"; RelativePath = "LICENSES/LicenseRef-Vendor.md"; ArtifactPath = (Join-Path $tempRoot "license-files/fixture/custom-evidence-1.0/LICENSES/LicenseRef-Vendor.md"); SizeBytes = "150"; Sha256 = ("c" * 64) },
        [pscustomobject]@{ Project = "fixture"; Package = "custom-with-evidence"; Version = "1.0.0"; PackageId = "fixture#custom-evidence@1.0.0"; RelativePath = "LICENSES/LICENSE-MIT.txt"; ArtifactPath = (Join-Path $tempRoot "license-files/fixture/custom-evidence-1.0/LICENSES/LICENSE-MIT.txt"); SizeBytes = "160"; Sha256 = ("d" * 64) },
        [pscustomobject]@{ Project = "fixture"; Package = "native-with-evidence"; Version = "1.0.0"; PackageId = "fixture#native@1.0.0"; RelativePath = "LICENSE-APACHE"; ArtifactPath = (Join-Path $tempRoot "license-files/fixture/native-1.0/LICENSE-APACHE"); SizeBytes = "200"; Sha256 = ("b" * 64) }
    )

    $native = @(
        [pscustomobject]@{ Project = "fixture"; Package = "native-with-evidence"; Version = "1.0.0"; PackageId = "fixture#native@1.0.0"; Signals = "custom-build" }
    )

    $inventoryPath = Join-Path $tempRoot "inventory.csv"
    $spdxPath = Join-Path $tempRoot "spdx.csv"
    $evidencePath = Join-Path $tempRoot "evidence.csv"
    $nativePath = Join-Path $tempRoot "native.csv"
    $outputPath = Join-Path $tempRoot "out"
    $inventory | Export-Csv -LiteralPath $inventoryPath -NoTypeInformation -Encoding UTF8
    $spdx | Export-Csv -LiteralPath $spdxPath -NoTypeInformation -Encoding UTF8
    $evidence | Export-Csv -LiteralPath $evidencePath -NoTypeInformation -Encoding UTF8
    $native | Export-Csv -LiteralPath $nativePath -NoTypeInformation -Encoding UTF8

    & $queueScript -InventoryCsvPath $inventoryPath -SpdxValidationCsvPath $spdxPath -EvidenceCsvPath $evidencePath -NativeBuildFootprintCsvPath $nativePath -OutputDirectory $outputPath

    $queuePath = Join-Path $outputPath "package-license-review-queue.csv"
    if (-not (Test-Path -LiteralPath $queuePath -PathType Leaf)) { throw "Queue CSV was not generated." }
    $queue = @(Import-Csv -LiteralPath $queuePath)
    Assert-Equal $queue.Count 7 "Queue row count"

    $custom = $queue | Where-Object { $_.Name -eq "custom-no-evidence" }
    Assert-Equal $custom.ReviewPriority "P1" "Custom reference priority"
    Assert-Equal $custom.ReviewCategory "CUSTOM_REFERENCE_MISSING_EVIDENCE" "Custom reference category"
    Assert-Equal $custom.ReviewState "OPEN" "Custom reference initial state"

    $customWithEvidence = $queue | Where-Object { $_.Name -eq "custom-with-evidence" }
    Assert-Equal $customWithEvidence.ReviewPriority "P1" "Custom reference with evidence priority"
    Assert-Equal $customWithEvidence.ReviewCategory "CUSTOM_REFERENCE_TEXT_MATCH" "Custom reference with evidence category"
    Assert-Equal $customWithEvidence.ReviewState "OPEN" "Custom reference with evidence initial state"
    Assert-Equal $customWithEvidence.CandidateEvidenceCount "2" "Custom reference candidate evidence count"
    if (($customWithEvidence.CandidateEvidencePaths -split "; ") -notcontains "license-files/fixture/custom-evidence-1.0/LICENSES/LicenseRef-Vendor.md") {
        throw "Custom LicenseRef text under LICENSES/ was not retained in the review queue."
    }
    if ($customWithEvidence.RecommendedAction -like "*no candidate license/notice file*") {
        throw "Custom LicenseRef with captured text was incorrectly reported as missing evidence."
    }

    $legacy = $queue | Where-Object { $_.Name -eq "legacy-no-evidence" }
    Assert-Equal $legacy.ReviewCategory "LEGACY_SEPARATOR_MISSING_EVIDENCE" "Legacy separator category"

    $root = $queue | Where-Object { $_.Name -eq "root-no-license" }
    Assert-Equal $root.ReviewPriority "P0" "Missing declaration priority"
    Assert-Equal $root.ReviewCategory "WORKSPACE_LICENSE_DECISION" "Missing declaration category"

    $missing = $queue | Where-Object { $_.Name -eq "valid-no-evidence" }
    Assert-Equal $missing.ReviewPriority "P2" "Standard identifier missing evidence priority"

    $nativeRow = $queue | Where-Object { $_.Name -eq "native-with-evidence" }
    Assert-Equal $nativeRow.HasNativeBuildSignal "True" "Native build signal flag"
    Assert-Equal $nativeRow.NativeBuildSignals "custom-build" "Native build signal value"
    Assert-Equal $nativeRow.CandidateEvidenceCount "1" "Native package evidence count"
    if ($nativeRow.RecommendedAction -notlike "*native build/link signals*") { throw "Native package action did not include a native build review note." }

    $normal = $queue | Where-Object { $_.Name -eq "valid-with-evidence" }
    Assert-Equal $normal.CandidateEvidencePaths "license-files/fixture/valid-1.0/LICENSE-MIT" "Normalized artifact evidence path"
    Assert-Equal $normal.CandidateEvidenceSha256 ("a" * 64) "Evidence SHA-256"

    if (-not (Test-Path -LiteralPath (Join-Path $outputPath "package-license-review-queue.md") -PathType Leaf)) {
        throw "Queue Markdown summary was not generated."
    }

    Write-Host "[PASS] Package license review queue join/classification smoke tests passed."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}

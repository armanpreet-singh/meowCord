[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$InventoryCsvPath,

    [Parameter(Mandatory = $true)]
    [string]$SpdxValidationCsvPath,

    [Parameter(Mandatory = $true)]
    [string]$EvidenceCsvPath,

    [Parameter(Mandatory = $true)]
    [string]$NativeBuildFootprintCsvPath,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Assert-CsvHeaders {
    param(
        [object[]]$Rows,
        [string[]]$RequiredHeaders,
        [string]$Path
    )

    if ($Rows.Count -eq 0) {
        throw "CSV contains no data rows: $Path"
    }

    $available = @($Rows[0].PSObject.Properties.Name)
    $missing = @($RequiredHeaders | Where-Object { $_ -notin $available })
    if ($missing.Count -gt 0) {
        throw "CSV '$Path' is missing required column(s): $($missing -join ', ')."
    }
}

function Get-PackageKey {
    param([string]$Project, [string]$PackageId)
    return "${Project}::${PackageId}"
}

function Get-QueueDecision {
    param(
        [string]$ValidationStatus,
        [int]$EvidenceCount,
        [bool]$HasNativeBuildSignal,
        [bool]$DeclaredLicenseFileMissing
    )

    $priority = "P3"
    $category = "STANDARD_ID_TEXT_MATCH"
    $action = "Compare each declared SPDX identifier with the captured package license text; inspect attribution, notice and redistribution terms."

    switch ($ValidationStatus) {
        "NO_LICENSE_DECLARATION" {
            $priority = "P0"
            $category = "WORKSPACE_LICENSE_DECISION"
            $action = "Add or document the repository-owned PoC license decision and verify that required package-level notices are present."
        }
        { $_ -in @("INVALID_SYNTAX", "UNKNOWN_IDENTIFIER", "DEPRECATED_IDENTIFIER") } {
            $priority = "P0"
            $category = "SPDX_METADATA_CORRECTION"
            $action = "Inspect the original package metadata and source license text; resolve the expression without silently rewriting upstream metadata."
        }
        "VALID_WITH_CUSTOM_REFERENCE" {
            $priority = "P1"
            if ($EvidenceCount -eq 0) {
                $category = "CUSTOM_REFERENCE_MISSING_EVIDENCE"
                $action = "Locate and review the package-specific text defining each custom LicenseRef or AdditionRef. The current evidence collector captured no candidate license/notice file."
            }
            else {
                $category = "CUSTOM_REFERENCE_TEXT_MATCH"
                $action = "Match each custom LicenseRef or AdditionRef to the exact captured package text and record which commercial, royalty-free or other terms apply."
            }
        }
        "NON_STANDARD_SEPARATOR" {
            $priority = "P1"
            if ($EvidenceCount -eq 0) {
                $category = "LEGACY_SEPARATOR_MISSING_EVIDENCE"
                $action = "Inspect upstream package metadata and locate the original license texts for the slash-separated value. Do not convert '/' to SPDX OR automatically."
            }
            else {
                $category = "LEGACY_SEPARATOR_SOURCE_TEXT"
                $action = "Inspect every captured license text and upstream metadata to determine whether the slash-separated value represents a choice, conjunction or legacy shorthand. Do not rewrite it automatically."
            }
        }
        default {
            if ($EvidenceCount -eq 0) {
                $priority = "P2"
                $category = "STANDARD_ID_MISSING_EVIDENCE"
                $action = "Locate the authoritative package license/notice text; the existing filename-based collector found no candidate file. Inspect upstream source and registry metadata."
            }
        }
    }

    if ($DeclaredLicenseFileMissing -and $ValidationStatus -ne "NO_LICENSE_DECLARATION") {
        if ($category -notlike "*MISSING_EVIDENCE") {
            $category = "DECLARED_LICENSE_FILE_MISSING; $category"
        }
        $action += " Also locate the Cargo-declared license_file path, which was not present in the resolved package source."
        if ($priority -eq "P3") { $priority = "P2" }
    }

    if ($HasNativeBuildSignal) {
        $action += " Review native build/link signals separately, including build scripts, Cargo links, native-library outputs and upstream third-party notices."
    }

    return [pscustomobject]@{
        ReviewPriority = $priority
        ReviewCategory = $category
        RecommendedAction = $action
    }
}

$inputPaths = @($InventoryCsvPath, $SpdxValidationCsvPath, $EvidenceCsvPath, $NativeBuildFootprintCsvPath)
foreach ($path in $inputPaths) {
    $fullPath = [System.IO.Path]::GetFullPath($path)
    if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
        throw "Required input CSV was not found: $fullPath"
    }
}

$InventoryCsvPath = [System.IO.Path]::GetFullPath($InventoryCsvPath)
$SpdxValidationCsvPath = [System.IO.Path]::GetFullPath($SpdxValidationCsvPath)
$EvidenceCsvPath = [System.IO.Path]::GetFullPath($EvidenceCsvPath)
$NativeBuildFootprintCsvPath = [System.IO.Path]::GetFullPath($NativeBuildFootprintCsvPath)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

$inventoryRows = @(Import-Csv -LiteralPath $InventoryCsvPath)
$spdxRows = @(Import-Csv -LiteralPath $SpdxValidationCsvPath)
$evidenceRows = @(Import-Csv -LiteralPath $EvidenceCsvPath)
$nativeRows = @(Import-Csv -LiteralPath $NativeBuildFootprintCsvPath)

Assert-CsvHeaders -Rows $inventoryRows -Path $InventoryCsvPath -RequiredHeaders @(
    "Project", "Kind", "Name", "Version", "Source", "LicenseExpression",
    "LicenseFileDeclared", "LicenseFileExists", "LicenseEvidenceFileCount", "PackageId"
)
Assert-CsvHeaders -Rows $spdxRows -Path $SpdxValidationCsvPath -RequiredHeaders @(
    "Project", "Kind", "Name", "Version", "PackageId", "LicenseExpression",
    "ValidationStatus", "UsedLicenseIds", "UsedExceptionIds", "CustomLicenseRefs", "CustomExceptionRefs", "Diagnostics"
)
Assert-CsvHeaders -Rows $evidenceRows -Path $EvidenceCsvPath -RequiredHeaders @(
    "Project", "Package", "Version", "PackageId", "RelativePath", "ArtifactPath", "SizeBytes", "Sha256"
)
Assert-CsvHeaders -Rows $nativeRows -Path $NativeBuildFootprintCsvPath -RequiredHeaders @(
    "Project", "Package", "Version", "PackageId", "Signals"
)

if ($inventoryRows.Count -ne $spdxRows.Count) {
    throw "Inventory/SPDX row count mismatch: $($inventoryRows.Count) versus $($spdxRows.Count)."
}

$inventoryByKey = @{}
foreach ($row in $inventoryRows) {
    $key = Get-PackageKey -Project ([string]$row.Project) -PackageId ([string]$row.PackageId)
    if ($inventoryByKey.ContainsKey($key)) {
        throw "Duplicate inventory package identity: $($row.Project) $($row.PackageId)"
    }
    $inventoryByKey[$key] = $row
}

$spdxByKey = @{}
foreach ($row in $spdxRows) {
    $key = Get-PackageKey -Project ([string]$row.Project) -PackageId ([string]$row.PackageId)
    if ($spdxByKey.ContainsKey($key)) {
        throw "Duplicate SPDX validation package identity: $($row.Project) $($row.PackageId)"
    }
    if (-not $inventoryByKey.ContainsKey($key)) {
        throw "SPDX validation row has no matching dependency inventory row: $($row.Project) $($row.PackageId)"
    }
    if ([string]$inventoryByKey[$key].LicenseExpression -cne [string]$row.LicenseExpression) {
        throw "Inventory/SPDX license expression mismatch for $($row.Project) $($row.PackageId)."
    }
    $spdxByKey[$key] = $row
}

if ($spdxByKey.Count -ne $inventoryByKey.Count) {
    throw "Not every dependency inventory row has an SPDX validation result."
}

$evidenceByKey = @{}
foreach ($row in $evidenceRows) {
    $key = Get-PackageKey -Project ([string]$row.Project) -PackageId ([string]$row.PackageId)
    if (-not $inventoryByKey.ContainsKey($key)) {
        throw "Evidence row has no matching dependency inventory package: $($row.Project) $($row.PackageId)"
    }
    if (-not $evidenceByKey.ContainsKey($key)) {
        $evidenceByKey[$key] = New-Object -TypeName 'System.Collections.Generic.List[object]'
    }
    if ([string]$row.Sha256 -notmatch "^[0-9A-Fa-f]{64}$") {
        throw "Evidence row has an invalid SHA-256 value: $($row.Project) $($row.Package) $($row.RelativePath)"
    }
    $pathMatch = [regex]::Match([string]$row.ArtifactPath, "(?i)license-files[\\/](.+)$")
    if (-not $pathMatch.Success) {
        throw "Evidence artifact path does not point into license-files: $($row.ArtifactPath)"
    }
    [void]$evidenceByKey[$key].Add([pscustomobject]@{
        RelativePath = "license-files/" + $pathMatch.Groups[1].Value.Replace("\", "/")
        Sha256 = ([string]$row.Sha256).ToLowerInvariant()
        SizeBytes = [string]$row.SizeBytes
        SourceRelativePath = [string]$row.RelativePath
    })
}

$nativeByKey = @{}
foreach ($row in $nativeRows) {
    $key = Get-PackageKey -Project ([string]$row.Project) -PackageId ([string]$row.PackageId)
    if (-not $inventoryByKey.ContainsKey($key)) {
        throw "Native build footprint row has no matching dependency inventory package: $($row.Project) $($row.PackageId)"
    }
    if ($nativeByKey.ContainsKey($key)) {
        throw "Duplicate native build footprint package identity: $($row.Project) $($row.PackageId)"
    }
    $nativeByKey[$key] = [string]$row.Signals
}

$queueRows = New-Object System.Collections.Generic.List[object]
foreach ($inventory in $inventoryRows) {
    $key = Get-PackageKey -Project ([string]$inventory.Project) -PackageId ([string]$inventory.PackageId)
    $spdx = $spdxByKey[$key]
    $packageEvidence = @()
    if ($evidenceByKey.ContainsKey($key)) {
        $packageEvidence = @($evidenceByKey[$key].ToArray())
    }

    $expectedEvidenceCount = 0
    if (-not [string]::IsNullOrWhiteSpace([string]$inventory.LicenseEvidenceFileCount)) {
        $expectedEvidenceCount = [int]$inventory.LicenseEvidenceFileCount
    }
    if ($expectedEvidenceCount -ne $packageEvidence.Count) {
        throw "Inventory/evidence count mismatch for $($inventory.Project) $($inventory.Name): expected $expectedEvidenceCount, found $($packageEvidence.Count)."
    }

    $hasNativeSignal = $nativeByKey.ContainsKey($key)
    $nativeSignals = ""
    if ($hasNativeSignal) { $nativeSignals = $nativeByKey[$key] }

    $declaredFileMissing = -not [string]::IsNullOrWhiteSpace([string]$inventory.LicenseFileDeclared) -and [string]$inventory.LicenseFileExists -ne "True"
    $decision = Get-QueueDecision -ValidationStatus ([string]$spdx.ValidationStatus) -EvidenceCount $packageEvidence.Count -HasNativeBuildSignal $hasNativeSignal -DeclaredLicenseFileMissing $declaredFileMissing

    $queueRows.Add([pscustomobject]@{
        ReviewPriority = $decision.ReviewPriority
        ReviewCategory = $decision.ReviewCategory
        ReviewState = "OPEN"
        Project = $inventory.Project
        Kind = $inventory.Kind
        Name = $inventory.Name
        Version = $inventory.Version
        PackageId = $inventory.PackageId
        Source = $inventory.Source
        LicenseExpression = $inventory.LicenseExpression
        ValidationStatus = $spdx.ValidationStatus
        UsedLicenseIds = $spdx.UsedLicenseIds
        UsedExceptionIds = $spdx.UsedExceptionIds
        CustomLicenseRefs = $spdx.CustomLicenseRefs
        CustomExceptionRefs = $spdx.CustomExceptionRefs
        Diagnostics = $spdx.Diagnostics
        LicenseFileDeclared = $inventory.LicenseFileDeclared
        LicenseFileExists = $inventory.LicenseFileExists
        CandidateEvidenceCount = $packageEvidence.Count
        CandidateEvidencePaths = (@($packageEvidence | ForEach-Object { $_.RelativePath }) -join "; ")
        CandidateEvidenceSha256 = (@($packageEvidence | ForEach-Object { $_.Sha256 }) -join "; ")
        HasNativeBuildSignal = $hasNativeSignal
        NativeBuildSignals = $nativeSignals
        RecommendedAction = $decision.RecommendedAction
    }) | Out-Null
}

$priorityOrder = @{ "P0" = 0; "P1" = 1; "P2" = 2; "P3" = 3 }
$orderedRows = @($queueRows.ToArray() | Sort-Object @{ Expression = { $priorityOrder[$_.ReviewPriority] } }, Project, Name, Version)
$csvPath = Join-Path $OutputDirectory "package-license-review-queue.csv"
$orderedRows | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8

$categoryGroups = @($orderedRows | Group-Object ReviewCategory | Sort-Object Name)
$priorityGroups = @($orderedRows | Group-Object ReviewPriority | Sort-Object Name)
$projectGroups = @($orderedRows | Group-Object Project | Sort-Object Name)
$nativeCount = @($orderedRows | Where-Object { $_.HasNativeBuildSignal }).Count
$missingEvidenceCount = @($orderedRows | Where-Object { $_.CandidateEvidenceCount -eq 0 }).Count
$report = @(
    "# Package-level license source review queue",
    "",
    "- Packages queued: $($orderedRows.Count)",
    "- Packages with no candidate license/notice file captured: $missingEvidenceCount",
    "- Packages with Cargo native build/link signals: $nativeCount",
    "- Queue CSV: package-license-review-queue.csv",
    "",
    "## Review priority",
    ""
)
foreach ($group in $priorityGroups) { $report += "- $($group.Name): $($group.Count)" }
$report += @("", "## Review category", "")
foreach ($group in $categoryGroups) { $report += "- $($group.Name): $($group.Count)" }
$report += @("", "## Project", "")
foreach ($group in $projectGroups) { $report += "- $($group.Name): $($group.Count)" }
$report += @(
    "",
    "## Priority interpretation",
    "",
    "- P0: missing declarations or SPDX metadata errors that need correction/owner decision before relying on the package record.",
    "- P1: custom license references or legacy slash-separated expressions requiring direct upstream text review.",
    "- P2: standard identifiers with missing candidate evidence, or a missing declared license_file path.",
    "- P3: candidate text exists and must be matched against the declared SPDX identifiers and notice obligations.",
    "",
    "Every row starts as OPEN. Candidate files and hashes are pointers for human review, not proof of completeness or legal approval. Native build/link signals add a separate review action; they do not prove that an artifact is shipped. This queue does not rewrite Cargo metadata, determine license compatibility or choose the Slint distribution route."
)
$reportPath = Join-Path $OutputDirectory "package-license-review-queue.md"
Set-Content -LiteralPath $reportPath -Value $report -Encoding UTF8

Write-Host "[PASS] Created package-level license review queue for $($orderedRows.Count) packages."
Write-Host "[INFO] Candidate evidence missing: $missingEvidenceCount; native build/link signals: $nativeCount."
foreach ($group in $priorityGroups) { Write-Host "[INFO] $($group.Name): $($group.Count)" }
foreach ($group in $categoryGroups) { Write-Host "[INFO] $($group.Name): $($group.Count)" }

<#
.SYNOPSIS
Auto-updates stale Bicep API versions and reports unresolved warnings.

.DESCRIPTION
This script scans Bicep files (default: src/modules), runs bicep lint, and finds
use-recent-api-versions warnings. For each warning, it updates resource type
API versions to the next acceptable stable version reported by the linter.

Preview API versions are skipped to reduce the chance of automated breaking
changes from large version jumps.

This script only updates Bicep files. It does not perform any git operations.

.PARAMETER ModulesDirectoryPath
Root directory containing Bicep modules to scan.
Default: src/modules

.PARAMETER FailOnUnresolvedWarnings
When set, the script throws an error if unresolved lint warnings or auto-update misses remain.

.EXAMPLE
./scripts/Update-BicepApiVersions.ps1
Scans src/modules and updates outdated API versions in place.

.EXAMPLE
./scripts/Update-BicepApiVersions.ps1 -FailOnUnresolvedWarnings
Runs updates and fails if unresolved warnings remain.

.NOTES
Requires Bicep CLI in PATH.
#>

[CmdletBinding()]
param(
    [Parameter()]
    [string] $ModulesDirectoryPath = 'src/modules',

    [Parameter()]
    [switch] $FailOnUnresolvedWarnings
)

$ErrorActionPreference = 'Stop'

function Test-CommandExists {
    param([Parameter(Mandatory = $true)][string] $Name)

    if (-not (Get-Command -Name $Name -ErrorAction SilentlyContinue)) {
        throw "Required command '$Name' was not found in PATH."
    }
}

function Get-ApiVersionInfo {
    param([Parameter(Mandatory = $true)][string] $Version)

    $versionMatch = [regex]::Match($Version, '^(?<date>[0-9]{4}-[0-9]{2}-[0-9]{2})(?:-(?<suffix>[A-Za-z0-9]+))?$')
    if (-not $versionMatch.Success) {
        return $null
    }

    [PSCustomObject]@{
        Value     = $Version
        Date      = [datetime]::ParseExact($versionMatch.Groups['date'].Value, 'yyyy-MM-dd', $null)
        Suffix    = $versionMatch.Groups['suffix'].Value
        IsPreview = -not [string]::IsNullOrWhiteSpace($versionMatch.Groups['suffix'].Value)
    }
}

function Select-TargetApiVersion {
    param(
        [Parameter(Mandatory = $true)][string] $OldVersion,
        [Parameter(Mandatory = $true)][string[]] $AcceptableVersions
    )

    $oldVersionInfo = Get-ApiVersionInfo -Version $OldVersion
    if (-not $oldVersionInfo) {
        return $null
    }

    $stableCandidates = foreach ($candidate in ($AcceptableVersions | Sort-Object -Unique)) {
        $candidateInfo = Get-ApiVersionInfo -Version $candidate
        if ($candidateInfo -and -not $candidateInfo.IsPreview) {
            $candidateInfo
        }
    }

    $nextStableCandidate = $stableCandidates |
    Sort-Object Date, Value |
    Where-Object {
        ($_.Date -gt $oldVersionInfo.Date) -or
        (($_.Date -eq $oldVersionInfo.Date) -and $oldVersionInfo.IsPreview)
    } |
    Select-Object -First 1

    if ($nextStableCandidate) {
        return $nextStableCandidate.Value
    }

    return $null
}

function Get-LintWarnings {
    param([Parameter(Mandatory = $true)][string] $FilePath)

    $warnings = @()
    $lintOutput = (& bicep lint $FilePath 2>&1 | Out-String)
    $pattern = [regex]"Use more recent API version for '([^']+)'. '([^']+)' .*Acceptable versions: (.+)$"

    foreach ($line in ([regex]::Split($lintOutput, '\r?\n'))) {
        $lineMatch = $pattern.Match($line)
        if ($lineMatch.Success) {
            $resourceType = $lineMatch.Groups[1].Value
            $oldVersion = $lineMatch.Groups[2].Value
            $acceptableVersions = @()
            foreach ($rawCandidate in ($lineMatch.Groups[3].Value -split ',\s*')) {
                $candidate = $rawCandidate.Trim()
                if ([string]::IsNullOrWhiteSpace($candidate)) {
                    continue
                }

                # Keep only the API version token and discard trailing docs text from lint output.
                $versionMatch = [regex]::Match($candidate, '^([0-9]{4}-[0-9]{2}-[0-9]{2}(?:-[A-Za-z0-9]+)?)')
                if ($versionMatch.Success) {
                    $acceptableVersions += $versionMatch.Groups[1].Value
                }
            }

            if ($acceptableVersions.Count -gt 0) {
                $targetVersion = Select-TargetApiVersion -OldVersion $oldVersion -AcceptableVersions $acceptableVersions
                $warnings += [PSCustomObject]@{
                    ResourceType       = $resourceType
                    OldVersion         = $oldVersion
                    NewVersion         = $targetVersion
                    AcceptableVersions = $acceptableVersions
                }
            }
        }
    }

    return $warnings
}

function Get-NativeApiVersionWaivers {
    param([Parameter(Mandatory = $true)][string] $FilePath)

    $lines = Get-Content -Path $FilePath
    for ($lineIndex = 0; $lineIndex -lt ($lines.Count - 1); $lineIndex++) {
        $directiveMatch = [regex]::Match($lines[$lineIndex], '^\s*#disable-next-line\s+(?<rules>.*?)\s*$')
        $disabledRules = if ($directiveMatch.Success) { $directiveMatch.Groups['rules'].Value -split '[,\s]+' } else { @() }
        if (-not $directiveMatch.Success -or $disabledRules -cnotcontains 'use-recent-api-versions') {
            continue
        }

        $resourceMatch = [regex]::Match($lines[$lineIndex + 1], "^\s*resource\s+\w+\s+'(?<token>[^']+@[^']+)'\s*=")
        if (-not $resourceMatch.Success) {
            continue
        }

        $tokenParts = $resourceMatch.Groups['token'].Value -split '@', 2
        if ($tokenParts.Count -ne 2 -or -not (Get-ApiVersionInfo -Version $tokenParts[1])) {
            continue
        }

        $reasonMatch = if ($lineIndex -gt 0) {
            [regex]::Match($lines[$lineIndex - 1], '^\s*//\s*(?<reason>\S.*)\s*$')
        }
        else {
            [System.Text.RegularExpressions.Match]::Empty
        }
        $reason = if ($reasonMatch.Success) {
            $reasonMatch.Groups['reason'].Value.Trim()
        }
        else {
            'Native Bicep #disable-next-line use-recent-api-versions directive.'
        }

        [PSCustomObject]@{
            File         = $FilePath
            ResourceType = $tokenParts[0]
            Version      = $tokenParts[1]
            Reason       = $reason
        }
    }
}

function Get-ApiVersionWaiverReason {
    param(
        [Parameter(Mandatory = $true)][string] $FilePath,
        [Parameter(Mandatory = $true)][string] $ResourceType,
        [Parameter(Mandatory = $true)][string] $Version
    )

    $waiver = Get-NativeApiVersionWaivers -FilePath $FilePath |
        Where-Object { $_.ResourceType -ceq $ResourceType -and $_.Version -ceq $Version } |
        Select-Object -First 1

    if ($waiver) {
        return $waiver.Reason
    }

    return $null
}

function Update-FileApiVersions {
    param(
        [Parameter(Mandatory = $true)][string] $FilePath,
        [Parameter(Mandatory = $true)][array] $Warnings
    )

    $content = Get-Content -Path $FilePath -Raw
    $original = $content
    $changeCount = 0
    $appliedUpdates = @()
    $unmatchedWarnings = @()
    $waivedWarnings = @()

    $uniqueWarnings = $Warnings | Sort-Object ResourceType, OldVersion, NewVersion -Unique

    foreach ($warning in $uniqueWarnings) {
        $waiverReason = Get-ApiVersionWaiverReason -FilePath $FilePath -ResourceType $warning.ResourceType -Version $warning.OldVersion
        if (-not [string]::IsNullOrWhiteSpace($waiverReason)) {
            $waivedWarnings += [PSCustomObject]@{
                File         = $FilePath
                ResourceType = $warning.ResourceType
                Version      = $warning.OldVersion
                Reason       = $waiverReason
            }
            Write-Warning "API version waiver in effect for $FilePath :: $($warning.ResourceType)@$($warning.OldVersion) :: $waiverReason"
            continue
        }

        if ([string]::IsNullOrWhiteSpace($warning.NewVersion)) {
            $unmatchedWarnings += $warning
            Write-Warning "Could not select a stable incremental API version in $FilePath :: $($warning.ResourceType)@$($warning.OldVersion)"
            continue
        }

        $oldToken = "$($warning.ResourceType)@$($warning.OldVersion)"
        $newToken = "$($warning.ResourceType)@$($warning.NewVersion)"
        $escapedOld = [regex]::Escape($oldToken)
        $replacementCount = [regex]::Matches($content, $escapedOld).Count

        if ($replacementCount -gt 0) {
            $content = [regex]::Replace($content, $escapedOld, $newToken)
            $changeCount += $replacementCount
            $appliedUpdates += [PSCustomObject]@{
                File             = $FilePath
                ResourceType     = $warning.ResourceType
                OldVersion       = $warning.OldVersion
                NewVersion       = $warning.NewVersion
                ReplacementCount = $replacementCount
            }
            Write-Host -ForegroundColor Green "UPDATED $FilePath :: $oldToken -> $newToken ($replacementCount x)"
        }
        else {
            $unmatchedWarnings += $warning
            Write-Warning "Could not auto-update in $FilePath :: $oldToken -> $newToken"
        }
    }

    if ($content -ne $original) {
        Set-Content -Path $FilePath -Value $content -NoNewline
    }

    return [PSCustomObject]@{
        AppliedUpdates    = $appliedUpdates
        ChangeCount       = $changeCount
        UnmatchedWarnings = $unmatchedWarnings
        WaivedWarnings    = $waivedWarnings
    }
}

function Write-VersionBumpMarkers {
    param(
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][array] $AppliedUpdates,
        [Parameter(Mandatory = $true)][string] $RootPath
    )

    if (-not $AppliedUpdates -or $AppliedUpdates.Count -eq 0) {
        return
    }

    foreach ($update in ($AppliedUpdates | Sort-Object File, ResourceType, OldVersion, NewVersion)) {
        $relativeFile = [System.IO.Path]::GetRelativePath($RootPath, $update.File).Replace('\\', '/')
        Write-Host "VERSION_BUMP=$relativeFile|$($update.ResourceType)|$($update.OldVersion)|$($update.NewVersion)|$($update.ReplacementCount)"
    }
}

function Write-UnmatchedFileMarkers {
    param(
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][array] $UnmatchedItems,
        [Parameter(Mandatory = $true)][string] $RootPath
    )

    if (-not $UnmatchedItems -or $UnmatchedItems.Count -eq 0) {
        return
    }

    $relativeFiles = $UnmatchedItems |
    Select-Object -ExpandProperty File -Unique |
    ForEach-Object { [System.IO.Path]::GetRelativePath($RootPath, $_).Replace('\\', '/') } |
    Sort-Object -Unique

    foreach ($relativeFile in $relativeFiles) {
        Write-Host "UNMATCHED_FILE=$relativeFile"
    }
}

function Write-WaivedApiVersionMarkers {
    param(
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][array] $WaivedItems,
        [Parameter(Mandatory = $true)][string] $RootPath
    )

    foreach ($item in ($WaivedItems | Sort-Object File, ResourceType, Version -Unique)) {
        $relativeFile = [System.IO.Path]::GetRelativePath($RootPath, $item.File).Replace('\', '/')
        Write-Host "WAIVED_API_VERSION=$relativeFile|$($item.ResourceType)|$($item.Version)|$($item.Reason)"
    }
}

Test-CommandExists -Name 'bicep'

$rootPath = Resolve-Path -Path (Join-Path $PSScriptRoot '..')
$targetDirectory = Join-Path $rootPath $ModulesDirectoryPath

if (-not (Test-Path -Path $targetDirectory -PathType Container)) {
    throw "Modules directory not found: $targetDirectory"
}

$bicepFiles = Get-ChildItem -Path $targetDirectory -Recurse -Filter *.bicep -File
if (-not $bicepFiles) {
    throw "No .bicep files found under: $targetDirectory"
}

Write-Host "Scanning Bicep files in '$targetDirectory'..."

$changedFiles = @()
$filesWithWarnings = @()
$appliedUpdates = @()
$unmatchedItems = @()
$waivedItems = @()
$totalReplacements = 0
$totalWarnings = 0
$totalUnmatched = 0

# Native directives suppress Bicep lint output, so discover them directly from
# source to keep them visible in the workflow waiver summary.
foreach ($file in $bicepFiles) {
    $waivedItems += @(Get-NativeApiVersionWaivers -FilePath $file.FullName)
}

foreach ($file in $bicepFiles) {
    $warnings = Get-LintWarnings -FilePath $file.FullName
    if (-not $warnings -or $warnings.Count -eq 0) {
        continue
    }

    $filesWithWarnings += $file.FullName
    $totalWarnings += $warnings.Count
    $updateResult = Update-FileApiVersions -FilePath $file.FullName -Warnings $warnings
    $replacements = $updateResult.ChangeCount

    if ($updateResult.AppliedUpdates.Count -gt 0) {
        $appliedUpdates += $updateResult.AppliedUpdates
    }
    $waivedItems += $updateResult.WaivedWarnings

    if ($updateResult.UnmatchedWarnings.Count -gt 0) {
        $totalUnmatched += $updateResult.UnmatchedWarnings.Count
        foreach ($unmatched in $updateResult.UnmatchedWarnings) {
            $unmatchedItems += [PSCustomObject]@{
                File         = $file.FullName
                ResourceType = $unmatched.ResourceType
                OldVersion   = $unmatched.OldVersion
                NewVersion   = $unmatched.NewVersion
            }
        }
    }

    if ($replacements -gt 0) {
        $changedFiles += $file.FullName
        $totalReplacements += $replacements
    }
}

Write-Host ''
Write-Host 'Scan complete.'
Write-Host "- Warnings found: $totalWarnings"
Write-Host "- Replacements made: $totalReplacements"
Write-Host "- Could not auto-update: $totalUnmatched"
Write-Host "- Files changed: $($changedFiles.Count)"

if ($changedFiles.Count -eq 0) {
    if ($totalWarnings -gt 0) {
        Write-Warning 'No files were changed. Review warnings above for items that could not be auto-updated.'
    }
    else {
        Write-Host -ForegroundColor Green 'PASS: No updates were required.'
    }

    Write-Host "AUTO_UPDATE_MISSES=$totalUnmatched"
    Write-Host 'LINT_REMAINING=0'
    Write-VersionBumpMarkers -AppliedUpdates $appliedUpdates -RootPath $rootPath
    Write-UnmatchedFileMarkers -UnmatchedItems $unmatchedItems -RootPath $rootPath
    Write-WaivedApiVersionMarkers -WaivedItems $waivedItems -RootPath $rootPath
    # Match the normal completion path so native lint exit codes do not leak to the caller.
    $global:LASTEXITCODE = 0
    return
}

Write-Host ''
Write-Host 'Re-running lint to check remaining use-recent-api-versions warnings...'
$remaining = 0
foreach ($file in $filesWithWarnings | Sort-Object -Unique) {
    $remainingWarnings = Get-LintWarnings -FilePath $file
    $unwaivedWarnings = @($remainingWarnings | Where-Object {
        [string]::IsNullOrWhiteSpace((Get-ApiVersionWaiverReason -FilePath $file -ResourceType $_.ResourceType -Version $_.OldVersion))
    })
    if ($unwaivedWarnings.Count -gt 0) {
        $remaining++
        Write-Warning "Remaining warning(s) in: $file"
    }
}

if ($unmatchedItems.Count -gt 0) {
    Write-Warning 'Some resources could not be auto-updated. Review this summary:'
    foreach ($item in $unmatchedItems | Sort-Object File, ResourceType, OldVersion -Unique) {
        Write-Warning "- $($item.File) :: $($item.ResourceType)@$($item.OldVersion) -> $($item.NewVersion)"
    }
}

if (($remaining -eq 0) -and ($totalUnmatched -eq 0)) {
    Write-Host -ForegroundColor Green 'PASS: API version auto-update completed and lint recheck is clean.'
}
else {
    Write-Warning "WARN: Remaining lint files = $remaining; auto-update misses = $totalUnmatched"
}

Write-Host "AUTO_UPDATE_MISSES=$totalUnmatched"
Write-Host "LINT_REMAINING=$remaining"
Write-VersionBumpMarkers -AppliedUpdates $appliedUpdates -RootPath $rootPath
Write-UnmatchedFileMarkers -UnmatchedItems $unmatchedItems -RootPath $rootPath
Write-WaivedApiVersionMarkers -WaivedItems $waivedItems -RootPath $rootPath

if ($FailOnUnresolvedWarnings -and (($remaining -gt 0) -or ($totalUnmatched -gt 0))) {
    throw "Unresolved warnings detected. Remaining lint files: $remaining; auto-update misses: $totalUnmatched"
}

# Prevent bicep lint warning exit codes from leaking as script exit code when warnings are informational.
$global:LASTEXITCODE = 0

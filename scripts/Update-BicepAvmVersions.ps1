<#
.SYNOPSIS
Auto-updates Azure Verified Module (AVM) references in Bicep files to the latest stable version.

.DESCRIPTION
This script scans Bicep files for 'br/public:avm/...' module references, resolves the latest stable version of each module from the Microsoft Container Registry, and updates the reference in place.

Pre-release versions are never selected. How large a jump is allowed is controlled by -MaxBump, because AVM modules are still in 0.x, where a minor bump can carry breaking changes.

Every edited file is compiled with the Bicep CLI. If the build fails, the file is restored. When a file holds several references, the script retries them one at a time so a single bad module does not block the rest of the file.

Edits are applied as a literal substring replacement on the raw file content, so line endings, encoding and trailing newlines are left exactly as they were.

The script writes machine-readable markers to stdout so a calling workflow can summarise the run:

- AVM_BUMP=<file>|<module>|<oldVersion>|<newVersion>|<bumpType>
- AVM_SKIP=<module>|<currentVersion>|<latestVersion>|<reason>
- AVM_REVERT=<file>|<module>|<oldVersion>|<newVersion>
- AVM_UPDATED=<count>
- AVM_REVERTED=<count>
- AVM_LOOKUP_FAILED=<count>

This script only updates Bicep files. It does not perform any git operations.

.PARAMETER Path
Directory to scan for Bicep files, relative to the repository root.
Default: src

.PARAMETER MaxBump
Largest version jump to apply: 'patch', 'minor' or 'major'.
Default: minor

.PARAMETER IgnoreModule
AVM module paths to leave alone, for example 'avm/res/network/public-ip-address'.

.PARAMETER FailOnRevert
When set, the script throws if any update had to be reverted after a failed build.

.EXAMPLE
./scripts/Update-BicepAvmVersions.ps1
Scans src and applies patch and minor bumps.

.EXAMPLE
./scripts/Update-BicepAvmVersions.ps1 -MaxBump patch
Applies patch bumps only, which is the conservative option for unattended runs.

.EXAMPLE
./scripts/Update-BicepAvmVersions.ps1 -MaxBump major -IgnoreModule 'avm/res/key-vault/vault'
Applies every available bump except for the named module.

.NOTES
Requires Bicep CLI in PATH and outbound access to mcr.microsoft.com.
#>

[CmdletBinding()]
param(
    [Parameter()]
    [string] $Path = 'src',

    [Parameter()]
    [ValidateSet('patch', 'minor', 'major')]
    [string] $MaxBump = 'minor',

    [Parameter()]
    [string[]] $IgnoreModule = @(),

    [Parameter()]
    [switch] $FailOnRevert
)

$ErrorActionPreference = 'Stop'

# Matches the registry reference and captures the module path and version separately, for example br/public:avm/res/network/public-ip-address:0.4.2
$script:AvmReferencePattern = [regex] "br/public:(?<module>avm/[a-z0-9\-/]+):(?<version>\d+\.\d+\.\d+)"

$script:LatestVersionCache = @{}

function Test-CommandExists {
    param([Parameter(Mandatory = $true)][string] $Name)

    if (-not (Get-Command -Name $Name -ErrorAction SilentlyContinue)) {
        throw "Required command '$Name' was not found in PATH."
    }
}

function Get-LatestStableVersion {
    <#
        Resolves the highest stable version of an AVM module from its MCR tag list. Returns $null when the lookup fails, so one unreachable module does not abort the whole run.
    #>
    param([Parameter(Mandatory = $true)][string] $Module)

    if ($script:LatestVersionCache.ContainsKey($Module)) {
        return $script:LatestVersionCache[$Module]
    }

    # The MCR repository name is the module path prefixed with 'bicep/'.
    $tagsUrl = "https://mcr.microsoft.com/v2/bicep/$Module/tags/list"
    $latest = $null

    try {
        $response = Invoke-RestMethod -Uri $tagsUrl -TimeoutSec 30
        $latest = $response.tags |
        ForEach-Object {
            $parsed = $null
            if ([System.Management.Automation.SemanticVersion]::TryParse($_, [ref] $parsed)) {
                # Drop pre-release tags; only published stable versions are candidates.
                if ([string]::IsNullOrEmpty($parsed.PreReleaseLabel)) { $parsed }
            }
        } |
        Sort-Object -Descending |
        Select-Object -First 1
    }
    catch {
        Write-Warning "Version lookup failed for ${Module}: $($_.Exception.Message)"
    }

    $script:LatestVersionCache[$Module] = $latest
    return $latest
}

function Get-BumpType {
    param(
        [Parameter(Mandatory = $true)][System.Management.Automation.SemanticVersion] $Current,
        [Parameter(Mandatory = $true)][System.Management.Automation.SemanticVersion] $Latest
    )

    if ($Latest.Major -gt $Current.Major) { return 'major' }
    if ($Latest.Minor -gt $Current.Minor) { return 'minor' }
    if ($Latest.Patch -gt $Current.Patch) { return 'patch' }
    return 'none'
}

function Test-BumpAllowed {
    param(
        [Parameter(Mandatory = $true)][string] $BumpType,
        [Parameter(Mandatory = $true)][string] $Limit
    )

    $rank = @{ patch = 1; minor = 2; major = 3 }
    return $rank[$BumpType] -le $rank[$Limit]
}

function Get-RepositoryRelativePath {
    param(
        [Parameter(Mandatory = $true)][string] $FilePath,
        [Parameter(Mandatory = $true)][string] $RootPath
    )

    # Markers are consumed by Linux-hosted workflow steps and rendered into Markdown, so always emit forward slashes regardless of the platform the script runs on.
    return [System.IO.Path]::GetRelativePath($RootPath, $FilePath).Replace('\', '/')
}

function Set-FileContent {
    param(
        [Parameter(Mandatory = $true)][string] $FilePath,
        [Parameter(Mandatory = $true)][string] $Content
    )

    # WriteAllText with an explicit BOM-less encoding, so the only bytes that change are the version tokens themselves. Nothing here splits or rejoins lines.
    [System.IO.File]::WriteAllText($FilePath, $Content, [System.Text.UTF8Encoding]::new($false))
}

function Test-BicepBuilds {
    param([Parameter(Mandatory = $true)][string] $FilePath)

    $buildOutput = (& bicep build $FilePath --stdout 2>&1 | Out-String)
    if ($LASTEXITCODE -eq 0) {
        return [PSCustomObject]@{ Success = $true; Output = $buildOutput }
    }

    return [PSCustomObject]@{ Success = $false; Output = $buildOutput }
}

Test-CommandExists -Name 'bicep'

$rootPath = Resolve-Path -Path (Join-Path $PSScriptRoot '..')
$targetDirectory = Join-Path $rootPath $Path

if (-not (Test-Path -Path $targetDirectory -PathType Container)) {
    throw "Path not found: $targetDirectory"
}

$bicepFiles = Get-ChildItem -Path $targetDirectory -Recurse -Filter *.bicep -File
if (-not $bicepFiles) {
    throw "No .bicep files found under: $targetDirectory"
}

Write-Host "Scanning Bicep files in '$targetDirectory' (max bump: $MaxBump)..."

$appliedBumps = @()
$revertedBumps = @()
$skippedModules = @()
$lookupFailures = @()

foreach ($file in $bicepFiles) {
    $originalContent = Get-Content -Path $file.FullName -Raw
    if (-not $originalContent) { continue }

    $referenceMatches = $script:AvmReferencePattern.Matches($originalContent)
    if ($referenceMatches.Count -eq 0) { continue }

    # One candidate per distinct module and version pair in this file. The replacement is a literal substring swap, so a single candidate covers every occurrence of that reference.
    $candidates = @()
    foreach ($reference in $referenceMatches) {
        $module = $reference.Groups['module'].Value
        $currentVersion = $reference.Groups['version'].Value

        if ($candidates | Where-Object { $_.Module -eq $module -and $_.CurrentVersion -eq $currentVersion }) {
            continue
        }

        if ($IgnoreModule -contains $module) {
            $skippedModules += [PSCustomObject]@{
                Module = $module; CurrentVersion = $currentVersion; LatestVersion = '-'; Reason = 'ignored by parameter'
            }
            continue
        }

        $latest = Get-LatestStableVersion -Module $module
        if (-not $latest) {
            if ($lookupFailures -notcontains $module) { $lookupFailures += $module }
            continue
        }

        $current = [System.Management.Automation.SemanticVersion] $currentVersion
        $bumpType = Get-BumpType -Current $current -Latest $latest

        if ($bumpType -eq 'none') { continue }

        if (-not (Test-BumpAllowed -BumpType $bumpType -Limit $MaxBump)) {
            $skippedModules += [PSCustomObject]@{
                Module = $module; CurrentVersion = $currentVersion; LatestVersion = $latest.ToString(); Reason = "$bumpType bump exceeds -MaxBump $MaxBump"
            }
            continue
        }

        $candidates += [PSCustomObject]@{
            Module         = $module
            CurrentVersion = $currentVersion
            LatestVersion  = $latest.ToString()
            BumpType       = $bumpType
            OldToken       = "br/public:$module`:$currentVersion"
            NewToken       = "br/public:$module`:$($latest.ToString())"
        }
    }

    if ($candidates.Count -eq 0) { continue }

    $relativeFile = Get-RepositoryRelativePath -FilePath $file.FullName -RootPath $rootPath

    # Apply every candidate, then build once. This is the common case and costs a single build.
    $content = $originalContent
    foreach ($candidate in $candidates) {
        $content = $content.Replace($candidate.OldToken, $candidate.NewToken)
    }
    Set-FileContent -FilePath $file.FullName -Content $content

    $buildResult = Test-BicepBuilds -FilePath $file.FullName
    if ($buildResult.Success) {
        foreach ($candidate in $candidates) {
            $appliedBumps += [PSCustomObject]@{ File = $relativeFile; Candidate = $candidate }
            Write-Host -ForegroundColor Green "UPDATED $relativeFile :: $($candidate.Module) $($candidate.CurrentVersion) -> $($candidate.LatestVersion) ($($candidate.BumpType))"
        }
        continue
    }

    # The combined build failed. Revert and retry one candidate at a time so that a single incompatible module does not hold back the others in this file.
    Write-Warning "Combined build failed for $relativeFile, isolating candidates..."
    Set-FileContent -FilePath $file.FullName -Content $originalContent

    $keptContent = $originalContent
    foreach ($candidate in $candidates) {
        $trialContent = $keptContent.Replace($candidate.OldToken, $candidate.NewToken)
        Set-FileContent -FilePath $file.FullName -Content $trialContent

        $trialResult = Test-BicepBuilds -FilePath $file.FullName
        if ($trialResult.Success) {
            $keptContent = $trialContent
            $appliedBumps += [PSCustomObject]@{ File = $relativeFile; Candidate = $candidate }
            Write-Host -ForegroundColor Green "UPDATED $relativeFile :: $($candidate.Module) $($candidate.CurrentVersion) -> $($candidate.LatestVersion) ($($candidate.BumpType))"
        }
        else {
            $revertedBumps += [PSCustomObject]@{ File = $relativeFile; Candidate = $candidate }
            Write-Warning "REVERTED $relativeFile :: $($candidate.Module) $($candidate.CurrentVersion) -> $($candidate.LatestVersion) (build failed)"
        }
    }

    Set-FileContent -FilePath $file.FullName -Content $keptContent
}

Write-Host ''
Write-Host 'Scan complete.'
Write-Host "- Updated: $($appliedBumps.Count)"
Write-Host "- Reverted after failed build: $($revertedBumps.Count)"
Write-Host "- Skipped: $($skippedModules.Count)"
Write-Host "- Lookup failures: $($lookupFailures.Count)"

foreach ($applied in ($appliedBumps | Sort-Object File, { $_.Candidate.Module })) {
    $c = $applied.Candidate
    Write-Host "AVM_BUMP=$($applied.File)|$($c.Module)|$($c.CurrentVersion)|$($c.LatestVersion)|$($c.BumpType)"
}

foreach ($reverted in ($revertedBumps | Sort-Object File, { $_.Candidate.Module })) {
    $c = $reverted.Candidate
    Write-Host "AVM_REVERT=$($reverted.File)|$($c.Module)|$($c.CurrentVersion)|$($c.LatestVersion)"
}

foreach ($skipped in ($skippedModules | Sort-Object Module, CurrentVersion -Unique)) {
    Write-Host "AVM_SKIP=$($skipped.Module)|$($skipped.CurrentVersion)|$($skipped.LatestVersion)|$($skipped.Reason)"
}

foreach ($failure in ($lookupFailures | Sort-Object -Unique)) {
    Write-Host "AVM_SKIP=$failure|-|-|version lookup failed"
}

Write-Host "AVM_UPDATED=$($appliedBumps.Count)"
Write-Host "AVM_REVERTED=$($revertedBumps.Count)"
Write-Host "AVM_LOOKUP_FAILED=$($lookupFailures.Count)"

if ($FailOnRevert -and $revertedBumps.Count -gt 0) {
    throw "$($revertedBumps.Count) update(s) were reverted after a failed build."
}

# Prevent bicep build warning exit codes from leaking as the script exit code.
$global:LASTEXITCODE = 0

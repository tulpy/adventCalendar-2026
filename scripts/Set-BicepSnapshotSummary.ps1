<#
.SYNOPSIS
  Generates a summary of Bicep snapshot validation results for changed parameter files.

.DESCRIPTION
  This script processes a list of Bicep parameter files, runs snapshot validation on each file
  using the Bicep CLI, and generates a summary of the differences found. The summary can be
  output to the GitHub Actions summary, a Markdown file, or the console.

.PARAMETER ToGitHubSummary
  If specified, the summary will be added to the GitHub Actions step summary.

.PARAMETER ToFile
  If specified, the summary will be written to a Markdown file in the docs/wiki/Bicep directory.

.PARAMETER ToConsole
  If specified, the summary will be printed to the console.

.PARAMETER Files
  An array of Bicep parameter files to validate. 

.PARAMETER Location
  The Azure location to use for snapshot validation. Default is "australiaeast".

.EXAMPLE
  .\Set-BicepSnapshotSummary.ps1 -ToGitHubSummary -Files "src\configuration\platform\platformConnectivity-hub.bicepparam"
  This example runs snapshot validation on the specified Bicep parameter file and adds the summary
  to the GitHub Actions step summary.

.NOTES
  - Ensure the Bicep CLI (version v0.36.177 or higher) is installed and available in the system PATH before running this script.
  - "bicep snapshot" is a preview feature and may change in future releases.
  - This script assumes it is run in the context of a GitHub Actions workflow when using the -ToGitHubSummary option.

  Author: Trent Steenholdt
  Date: November 2025
#>
[CmdletBinding()]
param(
  [Parameter(HelpMessage = "Output to GitHub summary")]
  [switch] $ToGitHubSummary,

  [Parameter(HelpMessage = "Output to Azure DevOps summary")]
  [switch] $ToAzureDevOpsSummary,

  [Parameter(HelpMessage = "Output to Markdown file")]
  [switch] $ToFile,

  [Parameter(HelpMessage = "Output to console")]
  [switch] $ToConsole,

  [Parameter(HelpMessage = "List of Bicep parameter files to validate")]
  [string[]] $Files = @("src\configuration\platform\roleAssignments.bicepparam"),

  [Parameter(HelpMessage = "Azure location for snapshot validation")]
  [string] $Location = "australiaeast"
)

$ErrorActionPreference = 'Stop'

# Fall back to console output if no output option specified
if (-not ($ToGitHubSummary -or $ToAzureDevOpsSummary -or $ToFile -or $ToConsole)) {
  $ToConsole = $true
  Write-Warning "No output option specified, defaulting to console output"
}

# Normalise and filter out empty entries
$files = $Files | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' }

# build summary header
$summary = "# Bicep Param Snapshot Summary`n`n"
$summary += "## Changed parameter files`n"

foreach ($f in $files) {
  $anchor = ($f -replace '[^a-zA-Z0-9]', '').ToLower()
  $summary += "- [$f](#$anchor)`n"
}

$summary += "`n---`n"

function Write-DebugLog($msg) { if ($DebugPreference -eq 'Continue') { Write-Debug "$msg" } }

function Get-ProviderSplit($p) {
  # split $p into multiple lines for better readability
  $maxLength = 60
  if ($p.Length -gt $maxLength) {
    $lines = @()
    for ($i = 0; $i -lt $p.Length; $i += $maxLength) {
      $len = [Math]::Min($maxLength, $p.Length - $i)
      $lines += $p.Substring($i, $len)
    }
    $p = $lines -join "<br/>"
  }
  return $p
}

function Get-CleanedPath($p) {
  # Find the provider segment
  if ($p -match '/providers/([^/]+)/([^''\),\]]+)') {
    $provider = $matches[1]
    $rest = $matches[2]

    $p = Get-ProviderSplit $p
  
    $providerChain = $provider + '/' + $rest + "<br/><pre>" + $p + "</pre>"

    return $providerChain.Trim()
  }


  # [EXTENSIONRESOURCEID(...)] case
  if ($p -match '\[EXTENSIONRESOURCEID\([^\)]*\)\]') {
    # Extract the resource type inside single quotes:
    # e.g. 'Microsoft.Authorization/roleDefinitions'
    $extMatch = [regex]::Match(
      $p,
      "EXTENSIONRESOURCEID\s*\([^']*'([^']+)'"
    )

    $p = Get-ProviderSplit $p

    if ($extMatch.Success) {
      $resType = $extMatch.Groups[1].Value.Trim()
      return "$resType<br/><pre>$p</pre>"
    }

    # fallback, show the whole expression if type not found
    return "<pre>$p</pre>"
  }

  return $p
}


function Get-SnapshotDiff {
  param(
    [string] $text
  )

  $rows = @()

  # split and normalise line endings
  $lines = $text -split "`n"

  $currentResourcePath = $null
  $currentArrayKey = $null
  $pendingOld = $null

  for ($i = 0; $i -lt $lines.Count; $i++) {

    $raw = $lines[$i]
    $line = $raw.Trim()
    if ($line -eq '') {
      Write-DebugLog "skip blank"
      continue
    }

    # resource block start:  - Microsoft.xxx or  + Microsoft.xxx
    $headerMatch = [regex]::Match($line, '^\s*([+-])\s+(.+)$')
    if ($headerMatch.Success) {
      $mode = $headerMatch.Groups[1].Value  # + or -
      $resPath = $headerMatch.Groups[2].Value
      Write-DebugLog "resource block start: $mode $resPath"

      $propLines = @()

      # skip exactly one blank line AFTER the header
      $j = $i + 1
      if ($j -lt $lines.Count -and $lines[$j].Trim() -eq '') {
        Write-DebugLog "skip single blank line after header"
        $j++
      }

      # now start capturing property lines
      for (; $j -lt $lines.Count; $j++) {
        $propRaw = $lines[$j]
        $propTrim = $propRaw.Trim()

        # stop scanning when next block begins
        if ($propTrim -eq '') { break }
        if ($propRaw -match '^\s*[+-]\s+(?!(\d+\s*:))') { break }
        if ($propTrim -match '^\s*~\s+') { break }
        if ($propTrim -match '^\s*Scope:') { break }

        # capture "key: value"
        $propMatch = [regex]::Match($propTrim, '^([A-Za-z0-9._-]+):\s*(.+)$')
        if ($propMatch.Success) {
          $key = $propMatch.Groups[1].Value
          $val = $propMatch.Groups[2].Value.Trim()

          if ($val.Length -gt 80) {
            $val = $val.Substring(0, 80) + '...'
          }

          $propLines += "${key}: $val"
        }
      }

      $propText = ($propLines -join "<br/>").Trim()
      $propText = "<pre>${propText}</pre>"

      if ($mode -eq '-') {
        Write-DebugLog "emit removed resource: $resPath"
        $rows += [PSCustomObject]@{
          Path = Get-CleanedPath $resPath
          Key  = 'resource'
          Old  = "Omitting:<br/>$propText"
          New  = ''
        }
      }
      else {
        Write-DebugLog "emit added resource: $resPath"
        $rows += [PSCustomObject]@{
          Path = Get-CleanedPath $resPath
          Key  = 'resource'
          Old  = ''
          New  = "Adding:<br/>$propText"
        }
      }

      # move index forward
      $i = $j - 1
      continue
    }


    Write-DebugLog "line: $line"

    # tilde resource header: ~ Microsoft.xxx   (no colon)
    $resMatch = [regex]::Match($line, '^\s*~\s*([^:]+)$')
    if ($resMatch.Success) {
      $currentResourcePath = $resMatch.Groups[1].Value.Trim()
      Write-DebugLog "resource header: $currentResourcePath"
      continue
    }

    # array header: ~ properties.x.y: [
    $arrayHeaderMatch = [regex]::Match($line, '^\s*~\s*([A-Za-z0-9._-]+):\s*\[')
    if ($arrayHeaderMatch.Success) {
      $currentArrayKey = $arrayHeaderMatch.Groups[1].Value
      Write-DebugLog "array key start: $currentArrayKey"
      continue
    }

    # inline scalar diff: ~ key: "old" => "new"
    $inlineMatch = [regex]::Match(
      $line,
      '^\s*~\s*([A-Za-z0-9._-]+):\s*(?:"([^"]*)"|(\S+))\s*=>\s*(?:"([^"]*)"|(\S+))'
    )

    if ($inlineMatch.Success) {
      $key = $inlineMatch.Groups[1].Value
      $old = if ($inlineMatch.Groups[2].Success -and $inlineMatch.Groups[2].Value) {
        $inlineMatch.Groups[2].Value
      }
      else {
        $inlineMatch.Groups[3].Value
      }

      $new = if ($inlineMatch.Groups[4].Success -and $inlineMatch.Groups[4].Value) {
        $inlineMatch.Groups[4].Value
      }
      else {
        $inlineMatch.Groups[5].Value
      }

      Write-DebugLog "inline diff: $key old=$old new=$new"

      $rows += [PSCustomObject]@{
        Path = Get-CleanedPath $currentResourcePath
        Key  = $key
        Old  = $old
        New  = $new
      }
      continue
    }

    # array element old: - 0: "value"
    $arrayOldMatch = [regex]::Match($line, '^\s*-\s*(?:\d+\s*:\s*)?"([^"]+)"')
    if ($arrayOldMatch.Success) {
      $pendingOld = $arrayOldMatch.Groups[1].Value
      Write-DebugLog "array old: $pendingOld"
      continue
    }

    # array element new: + 0: "value"
    $arrayNewMatch = [regex]::Match($line, '^\s*\+\s*(?:\d+\s*:\s*)?"([^"]+)"')
    if ($arrayNewMatch.Success) {
      $newVal = $arrayNewMatch.Groups[1].Value
      Write-DebugLog "array new: $newVal"

      if ($currentResourcePath -and $currentArrayKey -and $pendingOld) {
        Write-DebugLog "emit array diff path=$currentResourcePath key=$currentArrayKey old=$pendingOld new=$newVal"
        $rows += [PSCustomObject]@{
          Path = Get-CleanedPath $currentResourcePath
          Key  = $currentArrayKey
          Old  = $pendingOld
          New  = $newVal
        }
      }
      else {
        Write-DebugLog "array diff missing context, skipping row"
      }

      $pendingOld = $null
      # do not clear $currentArrayKey, there may be more elements
      continue
    }

    Write-DebugLog "ignored: '$line'"
  }

  return $rows
}

foreach ($f in $files) {
  $f = $f.Trim()
  if (-not $f) { continue }

  $paramFile = Join-Path $PSScriptRoot ".." $f
  Write-Host "Processing file: $paramFile" -ForegroundColor Green

  # run bicep snapshot validate
  $output = bicep snapshot $paramFile --mode validate --location $Location 2>&1 | Out-String

  If ($DebugPreference -eq 'Continue') {
    Write-Debug "Raw Bicep snapshot output:`n$output"
  }

  if ($LASTEXITCODE -ne 0) { $LASTEXITCODE = 0 }

  # strip ANSI colours
  $clean = $output -replace "`e\[[0-9;]*m", ""

  # drop generic headers
  $clean = $clean -replace '(?m)^[^\r\n]*:\s*(Warning|Info|Error)\b.*$', ''
  $clean = $clean -replace '(?m)^.*BCP\d+:.*$', ''
  $clean = $clean -replace '(?m)^WARNING:.*$', ''
  $clean = $clean -replace '(?m)^Snapshot validation failed\..*$', ''
  $clean = $clean -replace '(?m)^Expected no changes.*$', ''
  $clean = $clean -replace '(?m)^Warning BCP.*$', ''
  $clean = $clean -replace '(?m)^Scope:.*$', ''

  # Trim out any leftover blank lines
  $clean = $clean -split "`r?`n" | Where-Object { $_.Trim() -ne '' } | Out-String

  $clean = $clean.Trim()

  $rows = Get-SnapshotDiff -text $clean

  $anchor = ($f -replace '[^a-zA-Z0-9]', '').ToLower()
  $summary += "`n"
  $summary += "## $f <a id=""$anchor""></a>`n`n"
  $summary += "| Resource Provider | Property | Old | New  |`n"
  $summary += "|---|---|---|---|`n"

  foreach ($r in $rows) {
    # escape pipe characters in values so markdown table stays valid
    $oldEsc = ($r.Old -replace '\|', '\|')
    $newEsc = ($r.New -replace '\|', '\|')
    $summary += "| $($r.Path) | $($r.Key) | $oldEsc | $newEsc |`n"
  }

  $summary += "`nTotal identified changes: $($rows.Count)`n"

  $summary += "`n`n"
  $summary += "### Raw Snapshot Output`n`n"
  $summary += '```text'
  $summary += "`n" + $clean + "`n"
  $summary += '```'
  $summary += "`n---`n`n"

  Write-Host "Completed processing file: $paramFile" -ForegroundColor Green
}

if ($ToGitHubSummary) {
  # set GitHub Actions summary
  $ghSummaryPath = $env:GITHUB_STEP_SUMMARY
  if ($ghSummaryPath) {
    Write-Output $summary >> $ghSummaryPath
    Write-Host "GitHub Actions summary written." -ForegroundColor Green
    # force a clean step result in GitHub Actions
    $LASTEXITCODE = 0 # Avoid tee setting non-zero exit code in GitHub Actions
    exit 0
  }
  else {
    Write-Host "GITHUB_STEP_SUMMARY environment variable not set, cannot write summary" -ForegroundColor Yellow
  }
}
elseif ($ToAzureDevOpsSummary) {
  $summaryDirectory = if ($env:AGENT_TEMPDIRECTORY) { $env:AGENT_TEMPDIRECTORY } else { [System.IO.Path]::GetTempPath() }
  $summaryPath = Join-Path $summaryDirectory "bicep-snapshot-summary-$PID.md"
  Set-Content -Path $summaryPath -Value $summary -Encoding utf8
  Write-Host "##vso[task.uploadsummary]$summaryPath"
}
elseif ($ToConsole) {
  Write-Host "Bicep Snapshot Summary to console:`n" -ForegroundColor Green
  Write-Host $summary
}
elseif ($ToFile) {
  $outFile = Join-Path $PSScriptRoot "./docs/wiki/Bicep/Bicep-SnapshotSummary.md"
  Write-Host "Writing summary to file: $outFile" -ForegroundColor Green
  Set-Content -Path $outFile -Value $summary
}

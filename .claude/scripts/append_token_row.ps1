# Create or append to a submission's tokens_trail.csv. Run from the project root, with literal
# arguments: the blinding guard reads the command line, and an unexpanded $runId in a path
# looks like another run's directory.
#   powershell -File .claude/scripts/append_token_row.ps1 -Arch single-react -RunDir dataset1-r1 -Init
#   powershell -File .claude/scripts/append_token_row.ps1 -Arch single-react -RunDir dataset1-r1 -Step eda
# Warns when an `iter<N>` row is appended with `iter<N-1>` missing (a dropped checkpoint), and when
# a row repeats the previous row's cumulative total (two steps appended together).
param(
  [Parameter(Mandatory)][string]$Arch,
  [Parameter(Mandatory)][Alias("RunId")][string]$RunDir,
  [string]$Step,
  [switch]$Init,
  # orchestrator-workers: harness-measured sub-agent tokens so far, added to the cumulative total only
  [long]$SubagentTokens = 0,
  [string]$Trail = "submissions/$Arch/$RunDir/output/tokens_trail.csv",
  [string]$Python = "C:/Python310/python.exe"
)
$ErrorActionPreference = "Stop"

if (-not (Test-Path (Split-Path $Trail))) {
  throw "Token trail NOT updated: $(Split-Path $Trail) does not exist from $(Get-Location)."
}

# No BOM: Set-Content -Encoding utf8 prepends one on PowerShell 5.1.
$utf8 =New-Object System.Text.UTF8Encoding($false)
if ($Init) {
  if (Test-Path $Trail) { throw "Token trail already exists: $Trail. Not overwritten." }
  [System.IO.File]::WriteAllText($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Trail),
    "step,input_tokens,output_tokens,cumulative_tokens`r`n", $utf8)
  Write-Host "Token trail created: $Trail"
  return
}
if (-not $Step) { throw "Give -Step <label>, or -Init to create the trail." }
if (-not (Test-Path $Trail)) { throw "Token trail NOT updated: $Trail does not exist. Run with -Init first." }

# CLAUDE_CODE_SESSION_ID picks the session; the script's newest-transcript fallback cross-attributes
# counts when several sessions run from one project dir.
$tokout = & $Python ".claude/scripts/token_usage.py" | Out-String
$inTok  = [long]([regex]::Match($tokout, 'in\s+([\d,]+)').Groups[1].Value    -replace ',', '')
$outTok = [long]([regex]::Match($tokout, 'out\s+([\d,]+)').Groups[1].Value   -replace ',', '')
$total  = [long]([regex]::Match($tokout, 'total\s+([\d,]+)').Groups[1].Value -replace ',', '')
if ($total -le 0) {
  throw "Token trail NOT updated for ${Step} - total is $total (token script returned nothing parseable)."
}
$mainTotal = $total
$total     = $mainTotal + $SubagentTokens

$rows = @(Import-Csv $Trail)
if ($Step -match '^iter(\d+)$' -and [int]$Matches[1] -gt 1) {
  $prev = "iter$([int]$Matches[1] - 1)"
  if (-not ($rows | Where-Object { $_.step -eq $prev })) {
    Write-Warning "Trail has no '$prev' row before '$Step' - a checkpoint was skipped and cannot be reconstructed."
  }
}
if ($rows.Count -gt 0 -and [long]$rows[-1].cumulative_tokens -eq $total) {
  Write-Warning ("'$Step' has the same cumulative total as '$($rows[-1].step)' ($total): the earlier " +
    "row was appended late, together with this one. Append each row right after its step.")
}

Add-Content -Path $Trail -Value "$Step,$inTok,$outTok,$total"
Write-Host "Token trail updated: $Step  total=$total (main=$mainTotal, subagents=$SubagentTokens)"

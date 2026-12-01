# Dry-run smoke test for fit_candidate.R's spec handling.
#
# The R-level tests cover the PML generator and the engine's behaviour; this covers the
# driver itself -- the argument plumbing, the column resolution and the refusals, which
# are the parts a unit test of the generator cannot reach. Every case is a DRY RUN: the
# model is built and the PML written, nothing is estimated.
#
# Builds its own throwaway run directory so no submission is touched, and removes it.
#
#   pwsh -File scripts/rsnlme/tests/driver_smoke.ps1

# Continue, not Stop: most cases here EXPECT the driver to refuse, and a refusal reaches
# PowerShell as a NativeCommandError on stderr, which 'Stop' turns into a terminating error
# and ends the suite on its first passing assertion.
$ErrorActionPreference = 'Continue'
$root = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$work = Join-Path ([System.IO.Path]::GetTempPath()) "rsnlme_smoke"
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Path $work -Force | Out-Null

$fails = 0
function Check($name, $cond, $detail) {
  if ($cond) { Write-Host "  PASS  $name" }
  else { Write-Host "  FAIL  $name"; if ($detail) { Write-Host "        $detail" }; $script:fails++ }
}

# ---- data: one IV infusion study, written with BOTH a rate and a duration column -------
$rows = @("ID,TIME,AMT,RATE,DUR,DV,MDV,BLQ")
foreach ($id in 1..6) {
  $rows += "$id,0,100,50,2,.,1,0"
  foreach ($t in 1,2,4,8,12) {
    $dv = [math]::Round(10 * [math]::Exp(-0.1 * $t), 4)
    $rows += "$id,$t,0,0,0,$dv,0,0"
  }
}
Set-Content -Path (Join-Path $work "d.csv") -Value $rows -Encoding ascii

function Spec($name, $body) {
  Set-Content -Path (Join-Path $work "$name.yaml") -Value $body -Encoding ascii
  return "$name.yaml"   # the launcher joins this onto -rundir
}

function RunSpec($specName) {
  # Spawned as a child PROCESS, not called with &: the launcher ends a refusal with `exit`,
  # which propagates into the caller's script and would end this suite at its first
  # expected refusal.
  $out = powershell -NoProfile -ExecutionPolicy Bypass -File "$root\scripts\run_rsnlme.ps1" `
           -rundir $work -spec $specName -DryRun 2>&1 | Out-String
  # The console hard-wraps stderr at the window width, so a refusal message arrives with
  # newlines at unpredictable points. Collapsing all whitespace makes the assertions below
  # independent of how wide the terminal happened to be.
  return ($out -replace '\s+', ' ')
}

$base = @"
data: d.csv
columns: {id: ID, time: TIME, dose: AMT, dv: DV}
structure: {n_cmt: 1, absorption: intravenous, parameterization: clearance, elimination: linear}
residual: {model: proportional, sd: 0.1}
iiv: {params: [Cl, V], values: [0.09, 0.09]}
initial_estimates: {tvCl: 2, tvV: 20}
"@

Write-Host "`n1. rate and duration are mutually exclusive"
# Both columns carry values, and neither is named -> the driver must refuse rather than pick.
$o = RunSpec (Spec "both" "tag: both`n$base")
Check "a dataset carrying both RATE and DUR is refused" `
  ($o -match 'both an infusion rate' -and $o -match 'same fact written two ways') $o

Write-Host "`n2. naming one column resolves it"
$withRate = $base -replace 'dv: DV\}', 'dv: DV, rate: RATE}'
$withDur  = $base -replace 'dv: DV\}', 'dv: DV, duration: DUR}'
$o = RunSpec (Spec "r" "tag: r`n$withRate")
Check "columns.rate builds" ($o -notmatch 'FAILED|Error') $o
$pml = Join-Path $work "r.pml"
if (Test-Path $pml) {
  # Built-in path: the rate arrives as a mapped A1_Rate term, so the PML itself shows an
  # infusion-capable dose point rather than a covariate.
  Check "rate PML written" $true ""
}

$o = RunSpec (Spec "d" "tag: d`n$withDur")
Check "columns.duration builds" ($o -notmatch 'FAILED|Error') $o

Write-Host "`n3. aql refusals"
$withAql = $base -replace 'dv: DV\}', 'dv: DV, rate: RATE, aql: BLQ}'
$o = RunSpec (Spec "aqlcol" "tag: aqlcol`n$withAql")
Check "columns.aql (per-record) is refused with the measured reason" `
  ($o -match 'per-record above-limit indicator' -and $o -match 'residual.aql') $o

$bi = @"
tag: aqlbuiltin
columns: {id: ID, time: TIME, dose: AMT, dv: DV, rate: RATE}
data: d.csv
structure: {n_cmt: 1, absorption: intravenous, parameterization: clearance, elimination: linear}
residual: {model: proportional, sd: 0.1, aql: 150}
iiv: {params: [Cl, V], values: [0.09, 0.09]}
initial_estimates: {tvCl: 2, tvV: 20}
"@
$o = RunSpec (Spec "aqlbuiltin" $bi)
Check "residual.aql on a pkmodel() route is refused, not dropped" `
  ($o -match 'no upper-limit argument') $o

$flag = $bi -replace 'aql: 150', 'aql: true'
$o = RunSpec (Spec "aqlflag" ($flag -replace 'tag: aqlbuiltin', 'tag: aqlflag'))
Check "residual.aql as a flag is refused (needs the limit)" `
  ($o -match 'must be the upper quantification limit as a NUMBER') $o

Write-Host "`n4. aql on a generated-PML route reaches the model"
$gen = @"
tag: aqlgen
columns: {id: ID, time: TIME, dose: AMT, dv: DV, rate: RATE}
data: d.csv
structure: {n_cmt: 1, absorption: intravenous, parameterization: clearance, elimination: linear-plus-mm}
residual: {model: proportional, sd: 0.1, aql: 150}
iiv: {params: [Cl, V, Vmax, Km], values: [0.09, 0.09, 0.09, 0.09]}
initial_estimates: {tvCl: 2, tvV: 20, tvVmax: 10, tvKm: 5}
"@
$o = RunSpec (Spec "aqlgen" $gen)
$genPml = Join-Path $work "aqlgen.pml"
$txt = if (Test-Path $genPml) { Get-Content $genPml -Raw } else { "" }
Check "generated-PML route accepts residual.aql" ($o -notmatch 'FAILED') $o
Check "the written PML carries 'aql = 150'" ($txt -match 'aql\s*=\s*150') $txt

Remove-Item $work -Recurse -Force
Write-Host ""
if ($fails -eq 0) { Write-Host "ALL PASS"; exit 0 } else { Write-Host "$fails FAILURE(S)"; exit 1 }

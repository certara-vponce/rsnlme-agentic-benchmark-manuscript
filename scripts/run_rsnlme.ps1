# run_rsnlme.ps1 - Certara RsNLME launcher for Windows 11
# Usage: powershell -File scripts\run_rsnlme.ps1 -spec mymodel.yaml -rundir <run-directory>
# -spec is the bare filename only (not a full path); -rundir should have NO spaces in path.
#
# The only sanctioned way to invoke the NLME
# engine, so the install location and the engine-version declaration live in one place.
# Default engine: RsNLME 3.2 (-rsnlmeversion 3.2), declared once in $CanonicalRsNlmeVersion.
#
# The fit itself is built and run by scripts/rsnlme/fit_candidate.R, which reads the spec.
# This script owns only the environment: which R, which library, which parallel method, and
# whether the run produced the artifacts a submission needs.

param(
    # Required for -Mode fit. A VPC runs against an already-fitted run directory and needs
    # no spec, so it is not mandatory at the param() level; checked below instead.
    [string]$spec = "",      # Candidate spec file name (e.g. base-1cmt-oral-prop.yaml)

    # fit = build and estimate (default). vpc = post-fit visual predictive check via
    # Certara.RsNLME::vpcmodel(), the post-fit simulation.
    # There is no second model to write: the fitted model is re-simulated.
    [ValidateSet("fit", "vpc")]
    [string]$Mode = "fit",

    [string]$rundir = "",    # Run directory (default: current directory)

    [int]$cores = 4,         # MPI cores. 4 is the default; capped below at (logical cores - 1).

    [string]$parallelMethod = "LOCAL_MPI",   # "LOCAL_MPI" or "None" (serial fallback)

    # Keep this literal in sync with $CanonicalRsNlmeVersion below -- a PowerShell param()
    # default cannot reference a variable declared later in the script.
    [string]$rsnlmeversion = "3.2",

    [string]$rscript = "",   # Full path to Rscript.exe; overrides auto-detection

    [switch]$DryRun,         # Build and validate the model, write no fit

    # --- -Mode vpc only ---
    [int]$replicates = 1000,         # Simulated replicates (1000; 200 for a finalist screen)
    [int]$seed = 1234,
    [string]$stratify = "",          # Comma-separated dataset columns, e.g. "DOSE" or "DOSE,SEXF"
    [ValidateSet("none", "proportional", "additive")]
    [string]$predCorrection = "none",
    [string]$quantiles = "0.05,0.5,0.95",
    [int]$bins = 0,                  # eqcut bin count; 0 = observations per subject, clamped 4-20
    [switch]$AllowUnusableFit        # VPC a fit the plausibility gate rejected (documents a failure)
)

$ErrorActionPreference = "Stop"

# Fail with a specific exit code.
#
# `Write-Error` under `$ErrorActionPreference = "Stop"` raises a TERMINATING error, so the
# script aborts at that line and never reaches the `exit <code>` beneath it -- PowerShell
# then returns 1 for everything. That silently defeated this launcher's whole exit-code
# contract: "3 = non-converged" and "4 = converged but unusable" both arrived as 1, and so
# did "spec file not found", leaving an orchestrator no way to tell a modeling outcome from
# a typo. $Host.UI.WriteErrorLine writes to stderr without raising an error record, so the
# exit code below it actually survives.
function Fail {
    param([string]$Message, [int]$Code = 1)
    $Host.UI.WriteErrorLine($Message)
    exit $Code
}

# The project's canonical RsNLME engine, declared once. The NLME engine computes the
# objective function, so rows that share a methodology_version have to share an engine.
# score_submission.R holds the matching declaration and records a mismatch on the row.
$CanonicalRsNlmeVersion = "3.2"

# ---------------------------------------------------------------------------
# Resolve Rscript. R 4.6.1 is what is installed here; the project docs still name
# 4.5.1, so this auto-detects rather than hardcoding either. -rscript overrides.
# ---------------------------------------------------------------------------
if ($rscript -eq "") {
    $onPath = (Get-Command Rscript -ErrorAction SilentlyContinue)
    if ($onPath) {
        $rscript = $onPath.Source
    } else {
        $candidates = Get-ChildItem "C:\Program Files\R" -Directory -ErrorAction SilentlyContinue |
            Sort-Object Name -Descending |
            ForEach-Object { Join-Path $_.FullName "bin\Rscript.exe" } |
            Where-Object { Test-Path $_ }
        if ($candidates) { $rscript = $candidates[0] }
    }
}
if ($rscript -eq "" -or -not (Test-Path $rscript)) {
    Fail "Rscript.exe not found. Pass -rscript <full path>."
}

# ---------------------------------------------------------------------------
# Resolve the run directory and the spec inside it.
# ---------------------------------------------------------------------------
if ($rundir -eq "") { $rundir = (Get-Location).Path }
if (-not (Test-Path $rundir)) {
    Fail "Run directory does not exist: $rundir"
}
$rundir = (Resolve-Path $rundir).Path

if ($Mode -eq "fit") {
    if ($spec -eq "") {
        Fail "-spec is required for -Mode fit."
    }
    $specPath = Join-Path $rundir $spec
    if (-not (Test-Path $specPath)) {
        Fail "Spec file not found in run directory: $specPath"
    }
} else {
    # A VPC needs the fit, not the spec: it re-simulates the model that was estimated.
    $fitObjects = Get-ChildItem -Path $rundir -Filter "fitmodel_*.rds" -ErrorAction SilentlyContinue
    if (-not $fitObjects) {
        Fail "No saved fit (fitmodel_*.rds) in $rundir. A VPC is a post-fit diagnostic - run -Mode fit first."
    }
}

# The NLME engine shells out to MPI with the shared directory on the command line, and a
# path with spaces breaks MPI. Switch to serial automatically : the core count changes run time only, never the estimates.
if ($rundir -match " " -and $parallelMethod -ne "None") {
    Write-Warning "RUN DIRECTORY CONTAINS SPACES: $rundir"
    Write-Warning "MPI cannot take this path; running serial (-parallelMethod None, 1 core)."
    Write-Warning "Relocate the project to a space-free root (CLAUDE.md section 3) for parallel fits."
    $parallelMethod = "None"
    $cores = 1
}

# ---------------------------------------------------------------------------
# Core count. The MPI core count changes run time only, never the estimates, so it is
# clamped rather than refused: one fewer than the machine's logical cores, per the
# RsNLME house rule.
# ---------------------------------------------------------------------------
$logical = [int]$env:NUMBER_OF_PROCESSORS
if ($logical -gt 1 -and $cores -gt ($logical - 1)) {
    Write-Warning "Requested $cores cores but this machine has $logical logical cores; using $($logical - 1)."
    $cores = $logical - 1
}

$driver = if ($Mode -eq "vpc") {
    Join-Path $PSScriptRoot "rsnlme\vpc_candidate.R"
} else {
    Join-Path $PSScriptRoot "rsnlme\fit_candidate.R"
}
if (-not (Test-Path $driver)) {
    Fail "Driver not found: $driver"
}

Write-Host "Run directory  : $rundir"
Write-Host "Mode           : $Mode"
Write-Host "Spec file      : $(if ($spec -eq '') { '(not used in vpc mode)' } else { $spec })"
Write-Host "Rscript        : $rscript"
Write-Host "RsNLME         : $rsnlmeversion (canonical $CanonicalRsNlmeVersion)"
Write-Host "Parallel       : $parallelMethod x $cores"
Write-Host ""

if ($rsnlmeversion -ne $CanonicalRsNlmeVersion) {
    Write-Warning "NON-CANONICAL ENGINE: -rsnlmeversion $rsnlmeversion (canonical is $CanonicalRsNlmeVersion)."
    Write-Warning "A submission fitted on this engine is not comparable with the rest of the batch."
}

# ---------------------------------------------------------------------------
# Launch. --no-init-file is load-bearing, not tidiness: the project root carries an renv
# .Rprofile whose library has no Certara.RsNLME, so an ordinary Rscript call from a run
# directory resolves the wrong library and fails on library(Certara.RsNLME). Skipping the
# init file puts the user library back on .libPaths().
# ---------------------------------------------------------------------------
Push-Location $rundir
try {
    # Arguments are assembled into an ARRAY rather than written as a backtick-continued
    # command line. An empty string is not passed through to a native command by PowerShell:
    # it is dropped, so `--stratify $stratify` with no stratification emitted a bare
    # `--stratify` whose value became the NEXT token -- `--allow-unusable-fit` was eaten as
    # the stratify column list, and the VPC then failed on a column named after a flag.
    # Reported from a scored council run. An optional flag is now appended only when it has
    # a value, which makes that class of bug structurally impossible rather than fixed once.
    if ($Mode -eq "vpc") {
        $driverArgs = @(
            "--rundir", $rundir,
            "--cores", $cores,
            "--parallel", $parallelMethod,
            "--engine-version", $rsnlmeversion,
            "--replicates", $replicates,
            "--seed", $seed,
            "--pred-correction", $predCorrection,
            "--quantiles", $quantiles,
            "--bins", $bins
        )
        if (-not [string]::IsNullOrWhiteSpace($stratify)) {
            $driverArgs += @("--stratify", $stratify)
        }
        if ($AllowUnusableFit) { $driverArgs += "--allow-unusable-fit" }
    } else {
        $driverArgs = @(
            "--spec", $spec,
            "--rundir", $rundir,
            "--cores", $cores,
            "--parallel", $parallelMethod,
            "--engine-version", $rsnlmeversion
        )
        if ($DryRun) { $driverArgs += "--dry-run" }
    }

    & $rscript --no-init-file --no-restore $driver @driverArgs
    $code = $LASTEXITCODE
} finally {
    Pop-Location
}

Write-Host ""
if ($code -eq 4) {
    # Exit 4 is the driver's plausibility gate, not an execution failure: the engine ran to
    # completion and returned success, and the estimates are still nonsense (a negative
    # Michaelis constant, a 45,000 L volume, no standard errors). Kept distinct from a hard
    # failure because the artifacts DO exist and are worth reading -- the flags are in
    # fit_summary.yaml under quality_flags. Still a non-zero exit: an orchestrator must not
    # be able to treat this candidate as a usable fit by ignoring the message.
    # RetCode 1, 2 and 3 are all converged and never reach this branch on their own.
    Fail "RsNLME fit is UNUSABLE (exit 4): converged but failed the plausibility gate. See quality_flags in $rundir\fit_summary.yaml." $code
}
if ($code -ne 0) {
    Fail "RsNLME $Mode FAILED (exit $code). See $rundir for engine logs (out.txt, err*.txt, progress.txt)." $code
}

if ($Mode -eq "vpc") {
    $vpcSummary = Join-Path $rundir "vpc_summary.yaml"
    if (-not (Test-Path $vpcSummary)) {
        Fail "VPC reported success but $vpcSummary is missing - treat this VPC as failed." 2
    }
    Write-Host "VPC summary    : $vpcSummary"
    exit 0
}

# A dry run builds the model and writes the PML without estimating, so there is no
# fit_summary.yaml to check for and the post-flight check below would call a successful dry
# run a failure. That mattered more than it sounds: inspecting the generated PML is the only
# way to see the error model the engine actually built (a combined model's proportional
# component is not visible anywhere else), -DryRun is the documented way to do it, and an
# exit code saying "failed" on the one verification path is how that step gets skipped.
if ($DryRun) {
    $pml = Get-ChildItem -Path $rundir -Filter "*.pml" -ErrorAction SilentlyContinue |
           Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($pml) {
        Write-Host "Dry run complete. Generated model: $($pml.FullName)"
    } else {
        Fail "Dry run reported success but no .pml was written to $rundir." 2
    }
    exit 0
}

# Verify the artifacts a submission is built from actually exist. The driver writes
# fit_summary.yaml last, so its absence means the fit did not finish even on exit 0.
$summary = Join-Path $rundir "fit_summary.yaml"
if (-not (Test-Path $summary)) {
    Fail "Fit reported success but $summary is missing - treat this run as failed." 2
}
Write-Host "Fit summary    : $summary"
foreach ($f in @("dmp.txt", "theta.csv", "omega.csv")) {
    $p = Join-Path $rundir $f
    if (Test-Path $p) { Write-Host ("  {0,-12} present" -f $f) }
    else              { Write-Warning ("  {0,-12} MISSING" -f $f) }
}

exit 0

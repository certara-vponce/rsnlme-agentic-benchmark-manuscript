# scripts/rsnlme/tests/transit_reproduce_builtin.R
#
# Cross-check: does our explicit Savic chain reproduce PML's built-in transit(), and which
# stage-count/rate convention does the built-in use?
#
# RESULT (2026-10-27): the built-in with n = 3 matches an explicit 4-stage chain to 0.0004%,
# and differs from a 5-stage chain by 4.8%. So the built-in uses Savic's convention -- n
# TRANSIT compartments plus an absorption compartment, n+1 stages at Ktr = (n+1)/MTT -- and
# pml_absorption.R's generated chain reproduces it. This is the evidence behind the
#
# Takes ~1 min (two simulations per stage count). Run from anywhere:
#
#   Rscript --no-init-file scripts/rsnlme/tests/transit_reproduce_builtin.R
#
# Design. Both models deliver the chain straight into central, with NO extra Ka step -- the
# idiom the engine itself uses for pkmodel(absorption = "Gamma"). The only difference is
# whether the chain is built in or hand-written. Identical parameters, identical dosing,
# identical time grid; compare predicted concentrations.
#
# If the built-in with n = N matches our chain of N+1 stages, the built-in is Savic (MTT
# covers n transits + absorption). If it matches N stages, its MTT covers the chain only.
suppressMessages(library(Certara.RsNLME))

MTT <- 4
CL  <- 2
V   <- 20
DOSE <- 100
tgrid <- c(0.25, 0.5, 1, 1.5, 2, 3, 4, 6, 8, 12, 18, 24)

dat <- data.frame(
  ID   = 1L,
  TIME = c(0, tgrid),
  AMT  = c(DOSE, rep(NA_real_, length(tgrid))),
  DV   = c(NA_real_, rep(1, length(tgrid)))
)

# Explicit Savic chain: k stages in series (k = n_transit + 1), Ktr = k / MTT.
explicit_pml <- function(k) {
  stages <- paste0("As", seq_len(k))
  derivs <- c(
    sprintf("deriv(%s = -Ktr * %s)", stages[1], stages[1]),
    if (k >= 2) vapply(2:k, function(i) {
      sprintf("deriv(%s = Ktr * (%s - %s))", stages[i], stages[i - 1], stages[i])
    }, character(1))
  )
  paste0(
    "test(){\n",
    sprintf("  Ktr = %d / MeanDelayTime\n", k),
    paste0("  ", derivs, collapse = "\n"), "\n",
    sprintf("  deriv(A1 = Ktr * %s - Cl * C)\n", stages[k]),
    "  C = A1 / V\n",
    sprintf("  dosepoint(%s)\n", stages[1]),
    "  error(CEps = 0.01)\n",
    "  observe(CObs = C + CEps)\n",
    "  stparm(Cl = tvCl)\n  stparm(V = tvV)\n  stparm(MeanDelayTime = tvMeanDelayTime)\n",
    "  fixef(tvCl = c(, 1, ))\n  fixef(tvV = c(, 1, ))\n  fixef(tvMeanDelayTime = c(, 1, ))\n",
    "}\n"
  )
}

# Built-in transit(), delivering into central directly -- no extra Ka.
builtin_pml <- function(n) {
  paste0(
    "test(){\n",
    "  dosepoint(A1)\n",
    "  C = A1 / V\n",
    sprintf("  transit(A1, MeanDelayTime, %d, out = -Cl * C)\n", n),
    "  error(CEps = 0.01)\n",
    "  observe(CObs = C + CEps)\n",
    "  stparm(Cl = tvCl)\n  stparm(V = tvV)\n  stparm(MeanDelayTime = tvMeanDelayTime)\n",
    "  fixef(tvCl = c(, 1, ))\n  fixef(tvV = c(, 1, ))\n  fixef(tvMeanDelayTime = c(, 1, ))\n",
    "}\n"
  )
}

simulate_pml <- function(pml, dose_term, label) {
  wd <- file.path(tempdir(), paste0("sim_", label))
  dir.create(wd, showWarnings = FALSE, recursive = TRUE)
  m <- textualmodel(data = dat, pml = pml, modelName = label, workingDir = wd)
  m <- colMapping(m, c(id = "ID", time = "TIME", CObs = "DV",
                       stats::setNames("AMT", dose_term)))
  initFixedEffects(m) <- c(tvCl = CL, tvV = V, tvMeanDelayTime = MTT)
  res <- simmodel(
    m,
    simParams = NlmeSimulationParams(
      numReplicates = 1, seed = 1,
      simulationTables = list(tableParams(name = "sim.csv", timesList = tgrid,
                                          variablesList = "C", forSimulation = TRUE))
    ),
    runInBackground = FALSE
  )
  tab <- res[["sim"]]
  if (is.null(tab)) {
    cat("available result names:", paste(names(res), collapse = ", "), "\n")
    stop("no 'sim' table returned")
  }
  tab <- tab[order(tab$time), ]
  stats::aggregate(C ~ time, data = tab, FUN = mean)
}

cat(sprintf("MTT = %g, Cl = %g, V = %g, dose = %g\n\n", MTT, CL, V, DOSE))

ref <- simulate_pml(builtin_pml(3), "A1", "builtin_n3")
cat("built-in transit(..., n = 3):\n")
print(ref, row.names = FALSE)

for (k in 3:5) {
  got <- simulate_pml(explicit_pml(k), "As1", paste0("explicit_k", k))
  d <- max(abs(got$C - ref$C)) / max(abs(ref$C)) * 100
  cat(sprintf("\nexplicit chain, k = %d stages (Ktr = %d/MTT): max rel diff vs built-in n=3 = %.4f%%\n",
              k, k, d))
}

# scripts/rsnlme/tests/transit_speed_recovery.R
#
# Speed test + parameter recovery: explicit Savic chain vs PML's built-in transit().
#
# Data are SIMULATED from a known transit model, so this answers two questions at once --
# does each implementation recover the simulating MTT, and what does each cost to fit?
#
# RESULT (2026-10-27), truth Cl = 2, V = 20, MTT = 4:
#
#   explicit chain (k = n+1)   Cl 1.746   V 21.21   MTT 3.789   -2LL -713.82   23.9 s
#   built-in transit(n)        Cl 1.745   V 21.29   MTT 3.778   -2LL -711.67   35.0 s
#
# The two agree to within 0.3% on every parameter, so they are the same model; the residual
# gap to truth is one-replicate sampling noise. The explicit chain is ~1.5x faster, which is
# why pml_absorption.R emits it rather than calling the built-in. One fit each, so treat the
# speed magnitude as indicative.
#
# Takes ~1.5 min (one simulation plus two fits). Run from anywhere:
#
#   Rscript --no-init-file scripts/rsnlme/tests/transit_speed_recovery.R
suppressMessages(library(Certara.RsNLME))
set.seed(20261027)

TRUE_CL <- 2; TRUE_V <- 20; TRUE_MTT <- 4; N_TRANSIT <- 3
N_SUB <- 30; DOSE <- 100
tgrid <- c(0.25, 0.5, 1, 1.5, 2, 3, 4, 6, 8, 12, 18, 24)

# ---- 1. Simulate from the explicit chain (k = n+1 stages, Ktr = k/MTT) ----
sim_dat <- do.call(rbind, lapply(seq_len(N_SUB), function(i) {
  data.frame(ID = i, TIME = c(0, tgrid),
             AMT = c(DOSE, rep(NA_real_, length(tgrid))),
             DV  = c(NA_real_, rep(1, length(tgrid))))
}))

explicit_pml <- function(n, with_iiv) {
  k <- n + 1L
  s <- paste0("As", seq_len(k))
  derivs <- c(
    sprintf("deriv(%s = -Ktr * %s)", s[1], s[1]),
    vapply(2:k, function(i) sprintf("deriv(%s = Ktr * (%s - %s))", s[i], s[i - 1], s[i]),
           character(1))
  )
  sp <- if (with_iiv) {
    c("stparm(Cl = tvCl * exp(nCl))", "stparm(V = tvV * exp(nV))",
      "stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))")
  } else {
    c("stparm(Cl = tvCl)", "stparm(V = tvV)", "stparm(MeanDelayTime = tvMeanDelayTime)")
  }
  paste0(
    "test(){\n", sprintf("  Ktr = %d / MeanDelayTime\n", k),
    paste0("  ", derivs, collapse = "\n"), "\n",
    sprintf("  deriv(A1 = Ktr * %s - Cl * C)\n", s[k]),
    "  C = A1 / V\n", sprintf("  dosepoint(%s)\n", s[1]),
    "  error(CEps = 0.15)\n", "  observe(CObs = C * (1 + CEps))\n",
    paste0("  ", sp, collapse = "\n"), "\n",
    "  fixef(tvCl = c(, 1, ))\n  fixef(tvV = c(, 1, ))\n  fixef(tvMeanDelayTime = c(, 1, ))\n",
    if (with_iiv) "  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.09, 0.09, 0.09))\n" else "",
    "}\n"
  )
}

builtin_pml <- function(n) {
  paste0(
    "test(){\n  dosepoint(A1)\n  C = A1 / V\n",
    sprintf("  transit(A1, MeanDelayTime, %d, out = -Cl * C)\n", n),
    "  error(CEps = 0.15)\n  observe(CObs = C * (1 + CEps))\n",
    "  stparm(Cl = tvCl * exp(nCl))\n  stparm(V = tvV * exp(nV))\n",
    "  stparm(MeanDelayTime = tvMeanDelayTime * exp(nMeanDelayTime))\n",
    "  fixef(tvCl = c(, 1, ))\n  fixef(tvV = c(, 1, ))\n  fixef(tvMeanDelayTime = c(, 1, ))\n",
    "  ranef(diag(nCl, nV, nMeanDelayTime) = c(0.09, 0.09, 0.09))\n}\n"
  )
}

build <- function(pml, dose_term, data, label) {
  wd <- file.path(tempdir(), label)
  dir.create(wd, showWarnings = FALSE, recursive = TRUE)
  m <- textualmodel(data = data, pml = pml, modelName = label, workingDir = wd)
  colMapping(m, c(id = "ID", time = "TIME", CObs = "DV",
                  stats::setNames("AMT", dose_term)))
}

m_sim <- build(explicit_pml(N_TRANSIT, with_iiv = TRUE), "As1", sim_dat, "sim")
initFixedEffects(m_sim) <- c(tvCl = TRUE_CL, tvV = TRUE_V, tvMeanDelayTime = TRUE_MTT)
res <- simmodel(m_sim, simParams = NlmeSimulationParams(
  numReplicates = 1, seed = 42,
  simulationTables = list(tableParams(name = "sim.csv", timesList = tgrid,
                                      variablesList = "CObs", forSimulation = TRUE))),
  runInBackground = FALSE)

sim_obs <- res[["sim"]]
cat(sprintf("\nSimulated %d observations from %d subjects (MTT = %g, n_transit = %d)\n",
            nrow(sim_obs), N_SUB, TRUE_MTT, N_TRANSIT))
cat("sim table columns:", paste(names(sim_obs), collapse = ", "), "\n")

# Rebuild an estimation dataset from the simulated observations. The subject column's name is
# engine-chosen, so find it rather than assume it.
# The engine emits id1..id5 and leaves the unused ones entirely NA, so pick the first column
# that actually carries values rather than the first one that merely exists.
id_candidates <- intersect(c("ID", "id", "id1", "id2", "id3", "id4", "id5", "Subject"),
                           names(sim_obs))
id_col <- id_candidates[vapply(id_candidates,
                               function(k) !all(is.na(sim_obs[[k]])), logical(1))][1]
stopifnot(!is.na(id_col))
obs_col <- if ("CObs" %in% names(sim_obs)) "CObs" else "DV"
cat(sprintf("using id column '%s', observation column '%s'\n", id_col, obs_col))

print(utils::str(sim_obs))

ids <- as.integer(as.character(sim_obs[[id_col]]))
obs_rows <- data.frame(
  ID   = ids,
  TIME = as.numeric(sim_obs[["time"]]),
  AMT  = NA_real_,
  DV   = as.numeric(sim_obs[[obs_col]])
)
dose_rows <- data.frame(
  ID = sort(unique(ids)), TIME = 0, AMT = DOSE, DV = NA_real_
)
fit_dat <- rbind(dose_rows, obs_rows)
fit_dat <- fit_dat[order(fit_dat$ID, fit_dat$TIME, !is.na(fit_dat$DV)), ]
fit_dat <- fit_dat[is.na(fit_dat$DV) | fit_dat$DV > 0, ]
cat(sprintf("estimation dataset: %d rows, %d subjects, %d observations\n",
            nrow(fit_dat), length(unique(fit_dat$ID)), sum(!is.na(fit_dat$DV))))

# ---- 2. Fit both implementations ----
fit_one <- function(pml, dose_term, label) {
  m <- build(pml, dose_term, fit_dat, label)
  initFixedEffects(m) <- c(tvCl = 1, tvV = 10, tvMeanDelayTime = 1)
  t0 <- proc.time()[["elapsed"]]
  f <- fitmodel(m, method = "FOCE-ELS", numIterations = 200)
  el <- proc.time()[["elapsed"]] - t0
  th <- f$theta
  list(elapsed = el, ofv = f$Overall$`-2LL`,
       est = stats::setNames(th$Estimate, th$Parameter))
}

a <- fit_one(explicit_pml(N_TRANSIT, with_iiv = TRUE), "As1", "fit_explicit")
b <- fit_one(builtin_pml(N_TRANSIT), "A1", "fit_builtin")

cat("\n================ RESULT ================\n")
cat(sprintf("truth:            Cl = %.3f   V = %.2f   MTT = %.3f\n", TRUE_CL, TRUE_V, TRUE_MTT))
for (nm in c("explicit chain (k = n+1)", "built-in transit(n)")) {
  r <- if (grepl("explicit", nm)) a else b
  cat(sprintf("%-26s Cl = %-7.3f V = %-7.2f MTT = %-7.3f  -2LL = %-9.2f  %.1f s\n",
              nm, r$est[["tvCl"]], r$est[["tvV"]], r$est[["tvMeanDelayTime"]],
              r$ofv, r$elapsed))
}
cat(sprintf("\nspeed: explicit %.1f s vs built-in %.1f s  (explicit/built-in = %.2fx)\n",
            a$elapsed, b$elapsed, a$elapsed / b$elapsed))

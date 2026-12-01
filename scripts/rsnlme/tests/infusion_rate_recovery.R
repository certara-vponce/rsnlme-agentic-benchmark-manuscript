# scripts/rsnlme/tests/infusion_rate_recovery.R
#
# Does mapping the data's RATE column actually change the fit, and does the generated PML
# recover the simulating parameters when it does?
#
# The question matters because the failure it guards against is SILENT. A dose term with no
# rate mapping is a bolus: the whole amount at t = 0. That model converges, reports a
# plausible Cl and V, and says nothing about the infusion it ignored. So this fits the same
# simulated infusion study twice -- once with the rate mapped, once as a bolus -- and the
# test is that the second one is visibly wrong. If both fits agreed, the rate mapping would
# not be doing anything and the feature would be decorative.
#
# Data are simulated through the SHIPPED generator (build_absorption_pml with
# infusion_rate = TRUE), so a regression in the emitted PML fails this too.
#
# RESULT (2026-11-04), truth Cl = 2, V = 20, 1-hour infusion of 100:
#
#   rate mapped (infusion)    Cl 1.938   V 19.57   -2LL 244.56   (V bias  -2.2%)
#   rate ignored (bolus)      Cl 2.036   V 21.95   -2LL 909.65   (V bias  +9.8%)
#
# Reading the infusion as a bolus biases V by +10% and costs 665 OFV points: the bolus puts
# the whole dose in at t = 0, so the model needs a larger volume to explain why the early
# concentrations are not higher. Cl is barely touched -- which is the point. The damage is
# confined to one parameter, in a fit that converges and flags nothing.
#
# Takes ~1 min (one simulation plus two fits). Run from the project root:
#
#   Rscript --no-init-file scripts/rsnlme/tests/infusion_rate_recovery.R
suppressMessages(library(Certara.RsNLME))
set.seed(20261104)

script_dir <- function() {
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa) == 1) dirname(normalizePath(sub("^--file=", "", fa))) else "."
}
source(file.path(dirname(script_dir()), "pml_absorption.R"))

TRUE_CL <- 2; TRUE_V <- 20
N_SUB <- 25; DOSE <- 100; RATE <- 100          # 100 / 100 = a 1-hour infusion
tgrid <- c(0.25, 0.5, 0.75, 1, 1.25, 1.5, 2, 3, 4, 6, 8, 12, 18, 24)

iv_pml <- function(infusion) {
  build_absorption_pml(
    absorption = "intravenous", n_cmt = 1, elimination = "linear",
    residual_name = "proportional", sd = 0.1, prop_cv = NULL,
    iiv_params = c("Cl", "V"), iiv_values = c(0.09, 0.09),
    infusion_rate = infusion
  )
}

build <- function(pml, data, label, map_rate) {
  wd <- file.path(tempdir(), label)
  dir.create(wd, showWarnings = FALSE, recursive = TRUE)
  m <- textualmodel(data = data, pml = pml, modelName = label, workingDir = wd)
  mp <- c(id = "ID", time = "TIME", CObs = "DV", A1 = "AMT")
  if (map_rate) mp[PML_RATE_COVARIATE] <- "RATE"
  colMapping(m, mp)
}

# ---- 1. Simulate a 1-hour infusion study -------------------------------------------
sim_dat <- do.call(rbind, lapply(seq_len(N_SUB), function(i) {
  data.frame(ID = i, TIME = c(0, tgrid),
             AMT  = c(DOSE, rep(NA_real_, length(tgrid))),
             RATE = c(RATE, rep(NA_real_, length(tgrid))),
             DV   = c(NA_real_, rep(1, length(tgrid))))
}))

m_sim <- build(iv_pml(TRUE), sim_dat, "inf_sim", map_rate = TRUE)
initFixedEffects(m_sim) <- c(tvCl = TRUE_CL, tvV = TRUE_V)
res <- simmodel(m_sim, simParams = NlmeSimulationParams(
  numReplicates = 1, seed = 11,
  simulationTables = list(tableParams(name = "sim.csv", timesList = tgrid,
                                      variablesList = "CObs", forSimulation = TRUE))),
  runInBackground = FALSE)
sim_obs <- res[["sim"]]

# The engine emits id1..id5 and leaves the unused ones entirely NA, so pick the first
# column that actually carries values rather than the first one that merely exists.
id_candidates <- intersect(c("ID", "id", "id1", "id2", "id3", "id4", "id5", "Subject"),
                           names(sim_obs))
id_col <- id_candidates[vapply(id_candidates,
                               function(k) !all(is.na(sim_obs[[k]])), logical(1))][1]
stopifnot(!is.na(id_col))
obs_col <- if ("CObs" %in% names(sim_obs)) "CObs" else "DV"

ids <- as.integer(as.character(sim_obs[[id_col]]))
fit_dat <- rbind(
  data.frame(ID = sort(unique(ids)), TIME = 0, AMT = DOSE, RATE = RATE, DV = NA_real_),
  data.frame(ID = ids, TIME = as.numeric(sim_obs[["time"]]), AMT = NA_real_,
             RATE = NA_real_, DV = as.numeric(sim_obs[[obs_col]]))
)
fit_dat <- fit_dat[order(fit_dat$ID, fit_dat$TIME, !is.na(fit_dat$DV)), ]
fit_dat <- fit_dat[is.na(fit_dat$DV) | fit_dat$DV > 0, ]
cat(sprintf("simulated %d observations from %d subjects (%g over %g h)\n",
            sum(!is.na(fit_dat$DV)), N_SUB, DOSE, DOSE / RATE))

# ---- 2. Fit with the rate, and without it ------------------------------------------
fit_one <- function(infusion, label) {
  m <- build(iv_pml(infusion), fit_dat, label, map_rate = infusion)
  initFixedEffects(m) <- c(tvCl = 1, tvV = 10)
  f <- fitmodel(m, method = "FOCE-ELS", numIterations = 200)
  th <- f$theta
  list(ofv = f$Overall$`-2LL`, est = stats::setNames(th$Estimate, th$Parameter))
}

with_rate <- fit_one(TRUE,  "fit_infusion")
as_bolus  <- fit_one(FALSE, "fit_bolus")

bias <- function(r, p, truth) 100 * (r$est[[p]] - truth) / truth

cat("\n================ RESULT ================\n")
cat(sprintf("truth:                  Cl = %.3f   V = %.2f\n", TRUE_CL, TRUE_V))
cat(sprintf("rate mapped (infusion)  Cl = %-7.3f V = %-7.2f  -2LL = %-9.2f  (V bias %+.1f%%)\n",
            with_rate$est[["tvCl"]], with_rate$est[["tvV"]], with_rate$ofv,
            bias(with_rate, "tvV", TRUE_V)))
cat(sprintf("rate ignored (bolus)    Cl = %-7.3f V = %-7.2f  -2LL = %-9.2f  (V bias %+.1f%%)\n",
            as_bolus$est[["tvCl"]], as_bolus$est[["tvV"]], as_bolus$ofv,
            bias(as_bolus, "tvV", TRUE_V)))

ok_recovery <- abs(bias(with_rate, "tvCl", TRUE_CL)) < 10 &&
  abs(bias(with_rate, "tvV", TRUE_V)) < 10
ok_matters <- as_bolus$ofv > with_rate$ofv + 10

cat("\n")
cat(sprintf("  %s  the infusion fit recovers Cl and V to within 10%%\n",
            if (ok_recovery) "PASS" else "FAIL"))
cat(sprintf("  %s  ignoring the rate is visibly worse (-2LL higher by > 10)\n",
            if (ok_matters) "PASS" else "FAIL"))

if (!(ok_recovery && ok_matters)) quit(status = 1)

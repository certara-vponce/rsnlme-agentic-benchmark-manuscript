# Duration-coded infusion and upper-limit censoring: do they reach the engine, and does the
# duration spelling fit the SAME model the rate spelling does?
#
# The equivalence check is the point of part 1. A duration column is the same fact as a
# rate column (rate = amount / duration), so the two must land on the same estimates. If
# isDuration were wired backwards the fit would still converge -- on a regimen whose
# infusions are the wrong length -- so "it ran" proves nothing and only agreement does.
#
# Part 2 pins the three measured limits of `aql` so a later reader does not re-derive them:
# it has no mappable indicator, residualError() has no argument for it, and it clears the
# Gaussian methods anyway.
#
# Run from the project root:
#   Rscript --no-init-file scripts/rsnlme/tests/duration_aql_support.R

suppressMessages(library(Certara.RsNLME))
source(file.path("scripts", "rsnlme", "pml_absorption.R"))

fails <- 0L
ok <- function(cond, what) {
  if (isTRUE(cond)) cat("  PASS  ", what, "\n", sep = "")
  else { cat("  FAIL  ", what, "\n", sep = ""); fails <<- fails + 1L }
}
say <- function(...) cat("\n", sprintf(...), "\n", sep = "")

# ---------------------------------------------------------------------------
# A 1-compartment IV infusion study, simulated so the truth is known.
# ---------------------------------------------------------------------------
set.seed(20261104)

CL_TRUE <- 2.0; V_TRUE <- 20.0; DOSE <- 100; DUR_TRUE <- 2.0
times <- c(0.5, 1, 2, 3, 4, 6, 8, 12, 24)
n_id <- 24

conc <- function(t, cl, v, dose, dur) {
  k <- cl / v
  r <- dose / dur
  ifelse(t <= dur,
         r / cl * (1 - exp(-k * t)),
         r / cl * (1 - exp(-k * dur)) * exp(-k * (t - dur)))
}

rows <- do.call(rbind, lapply(seq_len(n_id), function(i) {
  cl_i <- CL_TRUE * exp(stats::rnorm(1, 0, 0.25))
  v_i  <- V_TRUE  * exp(stats::rnorm(1, 0, 0.20))
  cp   <- conc(times, cl_i, v_i, DOSE, DUR_TRUE)
  cp   <- cp * (1 + stats::rnorm(length(cp), 0, 0.10))
  rbind(
    data.frame(ID = i, TIME = 0, AMT = DOSE, RATE = DOSE / DUR_TRUE, DUR = DUR_TRUE,
               DV = NA_real_, MDV = 1L),
    data.frame(ID = i, TIME = times, AMT = 0, RATE = 0, DUR = 0,
               DV = pmax(cp, 1e-6), MDV = 0L)
  )
}))

dir.create(td <- file.path(tempdir(), "dur_aql"), showWarnings = FALSE, recursive = TRUE)

build_pk <- function(dat, kind) {
  Certara.RsNLME::pkmodel(
    isPopulation = TRUE, parameterization = "Clearance", absorption = "Intravenous",
    numCompartments = 1L, isClosedForm = TRUE,
    infusionAllowed = TRUE, isDuration = identical(kind, "duration"),
    data = dat, columnMap = FALSE, modelName = paste0("m_", kind), workingDir = td
  )
}

fit_one <- function(kind) {
  dat <- rows
  m <- build_pk(dat, kind)
  term <- if (identical(kind, "duration")) "A1_Duration" else "A1_Rate"
  col  <- if (identical(kind, "duration")) "DUR" else "RATE"
  m <- Certara.RsNLME::colMapping(
    m, c(id = "ID", time = "TIME", A1 = "AMT", CObs = "DV",
         stats::setNames(col, term)))
  m <- Certara.RsNLME::residualError(m, predName = "C", errorType = "Multiplicative", SD = 0.1)
  Certara.RsNLME::initFixedEffects(m) <- c(tvCl = 1.5, tvV = 15)
  f <- Certara.RsNLME::fitmodel(
    m, hostParams = Certara.RsNLME::hostParams(sharedDirectory = td, numCores = 1),
    params = Certara.RsNLME::engineParams(m, method = "FOCE-ELS", numIterations = 200))
  th <- stats::setNames(f$theta$Estimate, f$theta$Parameter)
  list(cl = unname(th[["tvCl"]]), v = unname(th[["tvV"]]),
       ll = f$Overall[["LogLik"]])
}

say("1. duration-coded vs rate-coded infusion -- same study written two ways")
res <- lapply(c("rate", "duration"), function(k) tryCatch(fit_one(k), error = function(e) e))
names(res) <- c("rate", "duration")

for (k in names(res)) {
  if (inherits(res[[k]], "error")) {
    cat(sprintf("  %-9s ERROR: %s\n", k, conditionMessage(res[[k]])))
  } else {
    cat(sprintf("  %-9s Cl %.4f   V %.4f   LL %.3f\n",
                k, res[[k]]$cl, res[[k]]$v, res[[k]]$ll))
  }
}

ok(!inherits(res$duration, "error"), "a DUR-coded infusion fits at all")
if (!inherits(res$rate, "error") && !inherits(res$duration, "error")) {
  rel <- function(a, b) abs(a - b) / abs(b)
  ok(rel(res$duration$cl, res$rate$cl) < 0.01, "duration and rate agree on Cl (<1%)")
  ok(rel(res$duration$v,  res$rate$v)  < 0.01, "duration and rate agree on V  (<1%)")
  ok(abs(res$duration$ll - res$rate$ll) < 0.5, "duration and rate agree on LogLik")
  # Guards against the wiring being right but the model being wrong: an infusion read as a
  # bolus biases V, so agreement with the SIMULATED truth is checked too.
  ok(rel(res$rate$v, V_TRUE) < 0.15, "V recovered within 15% of the simulated 20 L")
}

say("2. generated PML carries the duration spelling and the aql literal")
pml_dur <- build_absorption_pml(
  absorption = "intravenous", n_cmt = 1, elimination = "linear",
  residual_name = "proportional", sd = 0.1, prop_cv = NULL, iiv_params = c("Cl", "V"),
  infusion_rate = TRUE, infusion_kind = "duration")
ok(grepl("covariate(Duration)", pml_dur, fixed = TRUE), "emits covariate(Duration)")
ok(grepl("dosepoint(A1, duration = Duration)", pml_dur, fixed = TRUE),
   "emits dosepoint(A1, duration = Duration)")
ok(!grepl("rate =", pml_dur, fixed = TRUE), "does not also emit a rate option")

pml_rate <- build_absorption_pml(
  absorption = "intravenous", n_cmt = 1, elimination = "linear",
  residual_name = "proportional", sd = 0.1, prop_cv = NULL, iiv_params = c("Cl", "V"),
  infusion_rate = TRUE, infusion_kind = "rate")
ok(grepl("dosepoint(A1, rate = Rate)", pml_rate, fixed = TRUE), "rate spelling unchanged")

pml_aql <- build_absorption_pml(
  absorption = "intravenous", n_cmt = 1, elimination = "linear",
  residual_name = "proportional", sd = 0.1, prop_cv = NULL, iiv_params = c("Cl", "V"),
  aql = 150)
ok(grepl("aql = 150", pml_aql, fixed = TRUE), "emits the aql limit as a literal")

pml_both <- build_absorption_pml(
  absorption = "intravenous", n_cmt = 1, elimination = "linear",
  residual_name = "proportional", sd = 0.1, prop_cv = NULL, iiv_params = c("Cl", "V"),
  bql = TRUE, aql = 150)
ok(grepl("bql, aql = 150", pml_both, fixed = TRUE), "both limits, bql first per the grammar")

say("3. the engine accepts the generated aql model, and it costs the Gaussian methods")
m_aql <- tryCatch(
  Certara.RsNLME::textualmodel(data = rows, pml = pml_aql, modelName = "aqlchk",
                               workingDir = td),
  error = function(e) e)
ok(!inherits(m_aql, "error"),
   paste0("TDL5 accepts the generated aql PML",
          if (inherits(m_aql, "error")) paste0(" -- ", conditionMessage(m_aql)) else ""))

if (!inherits(m_aql, "error")) {
  # The measured asymmetry: bql exposes CObsBQL, aql exposes nothing mappable. This is why
  # fit_candidate.R refuses columns.aql instead of offering a per-record upper limit.
  terms <- unique(c(unlist(Certara.RsNLME::modelVariableNames(m_aql)),
                    tryCatch(names(m_aql@columnMapping@mapping), error = function(e) character(0))))
  ok(!any(grepl("AQL|UQL", terms, ignore.case = TRUE)),
     "aql exposes no mappable indicator term (so per-record AQL is impossible)")
  foce <- tryCatch({ Certara.RsNLME::engineParams(m_aql, method = "FOCE-ELS"); "accepted" },
                   error = function(e) "refused")
  ok(identical(foce, "refused"),
     "aql clears the Gaussian methods, so the Laplacian interlock must fire for it")
}

ok(!("isAQL" %in% names(formals(Certara.RsNLME::residualError))),
   "residualError() still has no isAQL (built-in path refusal stays correct)")

cat("\n", if (fails == 0L) "ALL PASS" else sprintf("%d FAILURE(S)", fails), "\n", sep = "")
quit(status = if (fails == 0L) 0L else 1L)

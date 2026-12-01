# Multi-analyte PML generation: is the single-analyte model untouched, and does the
# two-analyte model mean what it says?
#
# The first section is the one that matters most. `analytes` was added to a function every
# other candidate on this arm already goes through, so the regression risk is not "does the
# new path work" but "did the old path change". It asserts byte-identical output.
#
#   Rscript --no-init-file scripts/rsnlme/tests/multianalyte_generator.R

suppressMessages(library(Certara.RsNLME))
source(file.path("scripts", "rsnlme", "pml_absorption.R"))

fails <- 0L
ok <- function(cond, what) {
  if (isTRUE(cond)) cat("  PASS  ", what, "\n", sep = "")
  else { cat("  FAIL  ", what, "\n", sep = ""); fails <<- fails + 1L }
}
say <- function(...) cat("\n", sprintf(...), "\n", sep = "")

base_args <- list(n_cmt = 1, elimination = "linear", residual_name = "proportional",
                  sd = 0.1, prop_cv = NULL, iiv_params = c("Cl", "V"))

gen <- function(...) do.call(build_absorption_pml, utils::modifyList(base_args, list(...)))

# ---------------------------------------------------------------------------
say("1. the single-analyte path is unchanged")
# Explicit NULL vs omitted must agree, and both must still carry the old spellings.
for (route in c("intravenous", "first-order", "transit", "zero-order", "sequential")) {
  a <- gen(absorption = route, iiv_params = c("Cl", "V"))
  b <- gen(absorption = route, iiv_params = c("Cl", "V"), analytes = NULL)
  ok(identical(a, b), sprintf("%s: analytes = NULL is identical to omitting it", route))
}
one <- gen(absorption = "intravenous")
ok(grepl("observe(CObs = C * (1 + CEps))", one, fixed = TRUE), "still emits CObs/CEps")
ok(!grepl("Clf", one, fixed = TRUE), "no metabolite parameters leak into a 1-analyte model")

comb <- gen(absorption = "intravenous", residual_name = "combined", prop_cv = 0.2)
ok(grepl("stparm(CMultStdev = tvCMultStdev)", comb, fixed = TRUE),
   "combined error still names CMultStdev")

# ---------------------------------------------------------------------------
say("2. parent + metabolite")
PM <- list(list(role = "parent", residual_name = "proportional", sd = 0.1, prop_cv = NULL),
           list(role = "metabolite", residual_name = "additive", sd = 0.05, prop_cv = NULL))
two <- gen(absorption = "intravenous", iiv_params = c("Cl", "V", "Clf", "Clm", "Vm"),
           analytes = PM)

ok(grepl("deriv(Am = Clf * C - Clm * Cm)", two, fixed = TRUE), "metabolite ODE emitted")
ok(grepl("Cm = Am / Vm", two, fixed = TRUE), "metabolite concentration emitted")
# The parent must LOSE the mass it converts, or the two analytes are not one model.
ok(grepl("- Clf * C", two, fixed = TRUE), "formation is subtracted from the parent")
ok(grepl("observe(CObs = C * (1 + CEps))", two, fixed = TRUE), "parent observed on C")
ok(grepl("observe(MObs = Cm + MEps)", two, fixed = TRUE), "metabolite observed on Cm")
ok(grepl("error(CEps = 0.1)", two, fixed = TRUE) && grepl("error(MEps = 0.05)", two, fixed = TRUE),
   "one error() per analyte, each with its own SD")
ok(lengths(regmatches(two, gregexpr("observe(", two, fixed = TRUE))) == 2, "exactly two observes")

# ---------------------------------------------------------------------------
say("3. refusals")
try_err <- function(expr) tryCatch({ expr; NA_character_ }, error = conditionMessage)

m <- try_err(gen(absorption = "intravenous", iiv_params = c("Cl", "V"),
                 analytes = list(list(role = "parent", residual_name = "log-additive",
                                      sd = 0.1, prop_cv = NULL),
                                 list(role = "metabolite", residual_name = "proportional",
                                      sd = 0.1, prop_cv = NULL))))
ok(!is.na(m) && grepl("log-additive is refused", m) && grepl("exactly ONE residual", m),
   "log-additive is refused on a multi-analyte model (LTBS is silently lost)")

m <- try_err(gen(absorption = "intravenous", iiv_params = c("Cl", "V"),
                 analytes = list(list(role = "metabolite", residual_name = "proportional",
                                      sd = 0.1, prop_cv = NULL))))
ok(!is.na(m) && grepl("first analyte must be the parent", m), "metabolite-first is refused")

m <- try_err(gen(absorption = "intravenous", iiv_params = c("Cl", "V"),
                 analytes = list(list(role = "parent", residual_name = "proportional",
                                      sd = 0.1, prop_cv = NULL),
                                 list(role = "parent", residual_name = "proportional",
                                      sd = 0.1, prop_cv = NULL))))
ok(!is.na(m) && grepl("may appear once", m), "a duplicated role is refused")

m <- try_err(gen(absorption = "intravenous", iiv_params = c("Cl", "V", "Clf"),
                 analytes = list(list(role = "parent", residual_name = "proportional",
                                      sd = 0.1, prop_cv = NULL))))
ok(!is.na(m) && grepl("does not have", m),
   "IIV on a metabolite parameter is refused when there is no metabolite")

# ---------------------------------------------------------------------------
say("4. the engine accepts it, and FOCE-ELS survives two endpoints")
dat <- do.call(rbind, lapply(1:4, function(i) rbind(
  data.frame(ID = i, TIME = 0, AMT = 100, DV1 = NA_real_, DV2 = NA_real_, BLQ1 = 0L, BLQ2 = 0L),
  data.frame(ID = i, TIME = c(1, 2, 4, 8), AMT = 0,
             DV1 = c(8.1, 6.2, 3.9, 1.1), DV2 = c(1.2, 2.1, 2.4, 1.6),
             BLQ1 = 0L, BLQ2 = c(0L, 0L, 0L, 1L))
)))

build <- function(code, nm) {
  d <- file.path(tempdir(), paste0("mag_", nm))
  unlink(d, recursive = TRUE); dir.create(d, recursive = TRUE, showWarnings = FALSE)
  tryCatch(Certara.RsNLME::textualmodel(data = dat, pml = code, modelName = nm, workingDir = d),
           error = function(e) e)
}

m <- build(two, "pm")
ok(!inherits(m, "error"),
   paste0("TDL5 accepts the parent-metabolite PML",
          if (inherits(m, "error")) paste0(" -- ", conditionMessage(m)) else ""))

if (!inherits(m, "error")) {
  terms <- unique(c(unlist(Certara.RsNLME::modelVariableNames(m)),
                    names(m@columnMapping@mapping)))
  ok(all(c("CObs", "MObs") %in% terms), "both observations are mappable terms")
  mapped <- tryCatch({
    Certara.RsNLME::colMapping(m, c(id = "ID", time = "TIME", A1 = "AMT",
                                    CObs = "DV1", MObs = "DV2"))
    TRUE
  }, error = function(e) FALSE)
  ok(mapped, "each observation maps to its own column")
  ok(tryCatch({ Certara.RsNLME::engineParams(m, method = "FOCE-ELS"); TRUE },
              error = function(e) FALSE),
     "FOCE-ELS is still available with two continuous endpoints")
}

# The BQL prefix rule, asserted so a change in engine behaviour is caught here rather than
# by a run: the engine creates {Obs}BQL for every observation up to the LAST censored one,
# so censoring the metabolite alone also conjures CObsBQL.
say("5. the BQL prefix rule (engine behaviour this arm has to work around)")
two_mbql <- gen(absorption = "intravenous", iiv_params = c("Cl", "V", "Clf", "Clm", "Vm"),
                analytes = list(
                  list(role = "parent", residual_name = "proportional", sd = 0.1, prop_cv = NULL),
                  list(role = "metabolite", residual_name = "additive", sd = 0.05,
                       prop_cv = NULL, bql = TRUE)))
ok(grepl("observe(MObs = Cm + MEps, bql)", two_mbql, fixed = TRUE),
   "bql lands on the metabolite observe only")
m <- build(two_mbql, "pmbql")
if (!inherits(m, "error")) {
  bqterms <- grep("BQL", unique(c(unlist(Certara.RsNLME::modelVariableNames(m)),
                                  names(m@columnMapping@mapping))), value = TRUE)
  ok(setequal(bqterms, c("CObsBQL", "MObsBQL")),
     sprintf("censoring the metabolite alone yields BOTH indicators (got: %s)",
             paste(sort(bqterms), collapse = ", ")))
}

cat("\n", if (fails == 0L) "ALL PASS" else sprintf("%d FAILURE(S)", fails), "\n", sep = "")
quit(status = if (fails == 0L) 0L else 1L)

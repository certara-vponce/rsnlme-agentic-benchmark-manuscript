# scripts/rsnlme/tests/absorption_generator_regress.R
#
# Regression check on pml_absorption.R: every generated route x compartment count x elimination
# x error model produces PML, each structural guard fires, and omega_sections() resolves every
# accepted iiv layout and refuses the rest. Pure generation --
# no engine, runs in under a second. Run from anywhere:
#
#   Rscript --no-init-file scripts/rsnlme/tests/absorption_generator_regress.R

script_dir <- function() {
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa) == 1) dirname(normalizePath(sub("^--file=", "", fa))) else "."
}
source(file.path(dirname(script_dir()), "pml_absorption.R"))

n <- 0L
for (ab in GENERATED_ABSORPTION) {
  for (nc in 1:3) {
    for (el in GENERATED_ELIMINATION) {
      for (res in c("proportional", "additive", "combined", "log-additive")) {
        p <- absorption_param_names(ab, nc, el)
        s <- build_absorption_pml(ab, nc, el, res, 0.1, 0.2, iiv_params = p, n_transit = 3)
        stopifnot(is.character(s), length(s) == 1L, nchar(s) > 50)
        n <- n + 1L
      }
    }
  }
}
cat("generated", n, "variants OK\n")
cat("transit params:", paste(absorption_param_names("transit", 2, "linear"), collapse = ", "), "\n")
cat("sequential params:",
    paste(absorption_param_names("sequential", 1, "linear"), collapse = ", "), "\n")

r <- tryCatch(
  build_absorption_pml("transit", 1, "linear", "proportional", 0.1, 0.2,
                       iiv_params = "NTransit"),
  error = function(e) conditionMessage(e)
)
cat("NTransit iiv refused:", substr(r, 1, 55), "\n")

r <- tryCatch(
  build_absorption_pml("transit", 1, "linear", "proportional", 0.1, 0.2,
                       iiv_params = "Cl", n_transit = 2.5),
  error = function(e) "yes"
)
cat("fractional n_transit refused:", if (identical(r, "yes")) "yes" else "NO", "\n")

r <- tryCatch(
  build_absorption_pml("transit", 1, "linear", "proportional", 0.1, 0.2,
                       iiv_params = "Cl", n_transit = 3, estimate_n_transit = TRUE),
  error = function(e) "yes"
)
cat("estimate_n_transit refused:", if (identical(r, "yes")) "yes" else "NO", "\n")

# ---- linear-plus-mm and omega sections (B1/B2 of dataset1-r1 run-findings) ----
p <- absorption_param_names("first-order", 1, "linear-plus-mm")
stopifnot(identical(p, c("Cl", "Vmax", "Km", "V", "Ka")))
s <- build_absorption_pml("first-order", 1, "linear-plus-mm", "proportional", 0.1, NULL,
                          iiv_params = c("Cl", "V", "Ka"), iiv_values = c(0.09, 0.04, 0.2),
                          iiv_block_params = c("Cl", "V"))
stopifnot(grepl("deriv(A1 = Ka * Aa - Cl * C - Vmax * C / (Km + C))", s, fixed = TRUE),
          grepl("ranef(block(nCl, nV) = c(0.09, 0.006, 0.04), diag(nKa) = c(0.2))", s,
                fixed = TRUE))
s <- build_absorption_pml("intravenous", 2, "linear-plus-mm", "additive", 0.1, NULL,
                          iiv_params = c("Cl", "V"))
stopifnot(grepl("deriv(A1 = -Cl * C - Vmax * C / (Km + C) - Cl2 * (C - C2))", s, fixed = TRUE),
          grepl("dosepoint(A1)", s, fixed = TRUE))
cat("linear-plus-mm + subset block PML: OK\n")

# Full block: k variances and the k(k+1)/2 triangle both accepted; anything else refused.
sec <- omega_sections(c("Cl", "V", "Ka"), c(0.09, 0.04, 0.2), block = TRUE)
stopifnot(length(sec) == 1, length(sec[[1]]$values) == 6)
sec <- omega_sections(c("Cl", "V", "Ka"), c(0.09, 0.01, 0.04, 0.01, 0.01, 0.2), block = TRUE)
stopifnot(identical(sec[[1]]$values, c(0.09, 0.01, 0.04, 0.01, 0.01, 0.2)))
refused <- function(expr) inherits(tryCatch(expr, error = function(e) e), "error")
stopifnot(
  refused(omega_sections(c("Cl", "V", "Ka"), c(0.1, 0.1), block = TRUE)),
  refused(omega_sections(c("Cl", "V", "Ka"), rep(0.1, 6), block_params = c("Cl", "V"))),
  refused(omega_sections(c("Cl", "V"), NULL, block = TRUE, block_params = c("Cl", "V"))),
  refused(omega_sections(c("Cl", "V"), NULL, block_params = c("Cl", "Ka"))),
  refused(omega_sections(c("Cl", "V"), NULL, block_params = "Cl")),
  refused(build_absorption_pml("first-order", 1, "zero-order-elim", "proportional", 0.1, NULL,
                               iiv_params = "Cl"))
)
cat("omega_sections layouts and refusals: OK\n")

# ---- review fixes on 04eec4c5 ----
# block_params without values is refused by the shared resolver, so both constructors agree.
stopifnot(
  refused(omega_sections(c("Cl", "V", "Ka"), NULL, block_params = c("Cl", "V"))),
  refused(build_absorption_pml("transit", 1, "linear", "proportional", 0.1, NULL,
                               iiv_params = c("Cl", "V"), iiv_block_params = c("Cl", "V")))
)
stopifnot(
  identical(iiv_structure(omega_sections(c("Cl", "V"), c(0.1, 0.1))), "diagonal"),
  identical(iiv_structure(omega_sections(c("Cl", "V"), c(0.1, 0.1), block = TRUE)), "block"),
  identical(iiv_structure(omega_sections(c("Cl", "V", "Ka"), c(0.1, 0.1, 0.1),
                                         block_params = c("Cl", "V"))), "mixed"),
  identical(iiv_structure(list()), "diagonal")
)
# Mixed magnitudes: every value must appear exactly as format(v, digits = 10) writes it alone,
# which is what vpc_candidate.R's read-back looks for.
secs <- list(list(etas = c("nCl", "nV"), diagonal = FALSE, values = c(0.0412, 1.2e-05, 0.03)),
             list(etas = c("nKa", "nVmax"), diagonal = TRUE, values = c(1.5, 0.000731)))
txt <- ranef_pml(secs, digits = 10)
vals <- unlist(lapply(secs, `[[`, "values"))
stopifnot(all(vapply(vals, function(v) grepl(format(v, digits = 10), txt, fixed = TRUE),
                     logical(1))))
cat("review fixes (values check, iiv_structure, per-element format): OK\n")

# MM bounds: Vmax and Km carry a lower bound of 0; other parameters stay unbounded.
s <- build_absorption_pml("first-order", 1, "linear-plus-mm", "proportional", 0.1, 0.2,
                          iiv_params = c("Cl", "V"))
stopifnot(grepl("fixef(tvVmax = c(0, ", s, fixed = TRUE),
          grepl("fixef(tvKm = c(0, ", s, fixed = TRUE),
          grepl("fixef(tvCl = c(, ", s, fixed = TRUE))
cat("MM lower bounds: OK\n")

# rsnlme_diagnostic_tables.R -- present an RsNLME run directory as a table-shaped data frame.
#
# The shared plotting layer (nm_diagnostic_plots.R: plot_gof / plot_cwres / plot_eta_panel)
# is written against a table-shaped data frame -- ID, TIME, DV, PRED, IPRED, CWRES, IWRES,
# ETA1..n -- and against a named per-ETA shrinkage vector. The RsNLME engine computes every
# one of those quantities and writes them to residuals.csv, Eta.csv and omega.csv.
#
# So this file adapts the engine's tables to that shape rather than forking the plots.
#
# Sourcing is side-effect free.

#' Read an RsNLME run directory as a table-shaped data frame
#'
#' @param run_dir Directory holding residuals.csv (and optionally Eta.csv).
#' @param obs_name Observation variable to keep when the fit has several
#'   (residuals.csv stacks them in an `ObsName` column). Defaults to the first.
#' @return A data frame with the table column names, or NULL if residuals.csv is absent.
read_rsnlme_tab <- function(run_dir, obs_name = NULL) {
  resid_path <- file.path(run_dir, "residuals.csv")
  if (!file.exists(resid_path)) {
    message("read_rsnlme_tab: residuals.csv not found in ", run_dir, " -- skipping.")
    return(NULL)
  }
  res <- utils::read.csv(resid_path, stringsAsFactors = FALSE)

  if ("ObsName" %in% names(res)) {
    keep <- if (is.null(obs_name)) res$ObsName[1] else obs_name
    res <- res[res$ObsName == keep, , drop = FALSE]
  }

  num <- function(col) if (col %in% names(res)) suppressWarnings(as.numeric(res[[col]])) else NA_real_

  tab <- data.frame(
    ID    = res$ID,
    # IVAR is the engine's independent variable; TAD is time-after-dose and is NOT the
    # same axis, so don't substitute it when IVAR is present.
    TIME  = num("IVAR"),
    DV    = num("DV"),
    PRED  = num("PRED"),
    IPRED = num("IPRED"),
    CWRES = num("CWRES"),
    IWRES = num("IWRES"),
    # residuals.csv holds observation rows only; there are no dosing rows to filter, but
    # the plotting layer filters on MDV, so declare it.
    MDV   = 0L,
    stringsAsFactors = FALSE
  )

  # NPDE is only populated when the VPC is asked for it; carry it when real so a report can
  # use it, rather than emitting a column of NA that looks like a failed calculation.
  npde <- num("NPDE")
  if (any(!is.na(npde))) tab$NPDE <- npde

  # ETAs: Eta.csv is one row per subject, columns named after the random effects (nCl, nV).
  # The plotting layer matches on ETA<n>, so map positionally and keep the engine's own
  # names alongside for anyone reading the frame directly.
  eta_path <- file.path(run_dir, "Eta.csv")
  if (file.exists(eta_path)) {
    eta <- utils::read.csv(eta_path, stringsAsFactors = FALSE)
    eta_cols <- setdiff(names(eta), c("Scenario", "ID", "TableSource"))
    eta_cols <- eta_cols[!grepl("_shrinkage$", eta_cols)]
    if (length(eta_cols) > 0) {
      wide <- eta[, c("ID", eta_cols), drop = FALSE]
      names(wide) <- c("ID", sprintf("ETA%d", seq_along(eta_cols)))
      tab <- merge(tab, wide, by = "ID", all.x = TRUE, sort = FALSE)
      eta_labels <- stats::setNames(eta_cols, sprintf("ETA%d", seq_along(eta_cols)))
    }
  }

  tab <- tab[order(tab$ID, tab$TIME), , drop = FALSE]
  # Set after the merge and the subset: both drop non-standard attributes.
  if (exists("eta_labels", inherits = FALSE)) attr(tab, "eta_labels") <- eta_labels
  tab
}

#' Read eta shrinkage from an RsNLME run directory
#'
#' Returns a named numeric vector of PERCENTAGES keyed ETA1, ETA2, ...
#'
#' SD-scale shrinkage `1 - sd(eta_i) / sqrt(omega_ii)`, with the POPULATION SD (divide by
#' n), recomputed from Eta.csv. This equals the engine's own omega.csv
#' `Shrinkage` row. Using stats::sd() (n - 1) would bias shrinkage low in small samples.
#' Recomputed rather than read so a missing Shrinkage row cannot drop the figure; the engine row is kept in
#' the "engine_reported" attribute as a cross-check.
read_rsnlme_eta_shrinkage <- function(run_dir) {
  eta_path   <- file.path(run_dir, "Eta.csv")
  omega_path <- file.path(run_dir, "omega.csv")
  if (!file.exists(eta_path) || !file.exists(omega_path)) return(NULL)

  eta   <- utils::read.csv(eta_path, stringsAsFactors = FALSE)
  omega <- utils::read.csv(omega_path, stringsAsFactors = FALSE)

  eta_cols <- setdiff(names(eta), c("Scenario", "ID", "TableSource"))
  eta_cols <- eta_cols[!grepl("_shrinkage$", eta_cols)]
  if (length(eta_cols) == 0) return(NULL)

  # omega.csv stacks several labelled blocks (Omega, Correlation, Shrinkage) in one file;
  # the variance block is the rows whose Label is a random-effect name and that sit before
  # the Correlation header.
  label_rows <- which(omega$Label %in% eta_cols)
  omega_block <- omega[label_rows[seq_along(eta_cols)], , drop = FALSE]

  out <- vapply(seq_along(eta_cols), function(i) {
    nm  <- eta_cols[i]
    var <- suppressWarnings(as.numeric(omega_block[[nm]][i]))
    if (is.na(var) || var <= 0) return(NA_real_)
    x <- eta[[nm]][!is.na(eta[[nm]])]
    sd_pop <- sqrt(mean((x - mean(x))^2))   # divide by n
    100 * (1 - sd_pop / sqrt(var))
  }, numeric(1))

  names(out) <- sprintf("ETA%d", seq_along(eta_cols))

  shrink_row <- which(omega$Label == "Shrinkage")
  if (length(shrink_row) == 1) {
    engine <- vapply(eta_cols, function(nm) {
      100 * suppressWarnings(as.numeric(omega[[nm]][shrink_row]))
    }, numeric(1))
    attr(out, "engine_reported") <- stats::setNames(engine, names(out))
  }
  attr(out, "eta_labels") <- stats::setNames(eta_cols, names(out))
  out
}

#' Observed-vs-individual-prediction regression statistics
#'
#' Fits `DV ~ IPRED` over the observation rows of a table and returns the
#' R-squared and slope. A slope near 1 with a high R-squared says the individual
#' predictions track the observations without systematic compression; both are
#' reported raw, with no pass/fail threshold attached. `MDV` rows are dropped when
#' the column is present. Returns NULL (never zeros) when the columns are absent or
#' fewer than three usable pairs survive: an unavailable diagnostic is absent
#' rather than falsely precise.
fit_gof_stats <- function(tab) {
  if (!all(c("DV", "IPRED") %in% names(tab))) return(NULL)
  if ("MDV" %in% names(tab)) tab <- tab[tab$MDV == 0, , drop = FALSE]

  dv <- suppressWarnings(as.numeric(tab$DV))
  ipred <- suppressWarnings(as.numeric(tab$IPRED))
  keep <- is.finite(dv) & is.finite(ipred)
  if (sum(keep) < 3) return(NULL)
  dv <- dv[keep]
  ipred <- ipred[keep]

  # A degenerate IPRED (every prediction identical) has no slope to estimate.
  if (stats::var(ipred) <= 0) return(NULL)

  fit <- stats::lm(dv ~ ipred)
  list(
    r2 = unname(summary(fit)$r.squared),
    slope = unname(stats::coef(fit)[["ipred"]])
  )
}

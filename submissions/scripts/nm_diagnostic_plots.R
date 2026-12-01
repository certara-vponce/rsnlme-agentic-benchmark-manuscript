#!/usr/bin/env Rscript
# submissions/scripts/nm_diagnostic_plots.R
#
# Shared GOF / CWRES / ETA-shrinkage plotting, used two ways:
#
#   1. Standalone renderer, from any fitting/diagnosing agent with tool access:
#        Rscript submissions/scripts/nm_diagnostic_plots.R --run <candidate-dir> \
#          [--out <dir>] [--stem <name>]
#      Writes gof_dv_pred.png / cwres_panel.png / eta_panel.png to --out
#      (default <candidate-dir>/diagnostics/) and prints each written path to
#      stdout, so the calling agent can `Read` them straight away.
#      On a multi-observation-type run it additionally writes
#      gof_by_analyte.png / cwres_by_analyte.png / resid_time_by_analyte.png
#      and prints the per-analyte residual tables (Layer 1b below) -- the
#      pooled gof_dv_pred.png plots every analyte on one axis, which an
#      analyte contributing the most points can dominate.
#
#   2. `source()`d for its plotting functions only (plot_gof / plot_cwres /
#      plot_eta_panel), e.g. by a fit report, which reads its own tables via
#      `rsnlme_diagnostic_tables.R`. Sourcing never triggers rendering -- only
#      an actual `--run` CLI argument does.
#
# GOF/CWRES panels use `ggcertara::gof()` when the package is installed, and a
# plain ggplot2 fallback otherwise; the ETA panel is plain ggplot2 either way,
# since ggcertara has no ETA/shrinkage panel. ggcertara is a cosmetic theme
# layer, so a missing package must not stop the panels from rendering.
suppressPackageStartupMessages(library(ggplot2))
HAS_GGCERTARA <- requireNamespace("ggcertara", quietly = TRUE)
if (HAS_GGCERTARA) {
  suppressPackageStartupMessages(library(ggcertara))
  theme_set(theme_certara())
} else {
  message("ggcertara not installed -- GOF/CWRES panels will use a plain ggplot2 fallback.")
  theme_set(theme_bw())
}

# ==== Layer 1: pure plotting functions (no I/O) ==============================

#' DV vs PRED and DV vs IPRED, side by side as one faceted scatter
#'
#' The `ggcertara::gof()` fallback used when the package is unavailable.
#' Reshaped to long form (one `type` facet per prediction column) rather than
#' combined with a package like patchwork, so this has no dependency beyond
#' ggplot2 itself -- the point of a fallback is to have one.
gof_fallback <- function(tab, pred_cols = c(pred = "PRED", ipred = "IPRED")) {
  long <- do.call(rbind, lapply(names(pred_cols), function(col) {
    data.frame(dv = tab$dv, pred = tab[[col]], type = pred_cols[[col]],
               stringsAsFactors = FALSE)
  }))
  long$type <- factor(long$type, levels = unname(pred_cols))
  ggplot(long, aes(pred, dv)) +
    geom_point(alpha = 0.3, size = 0.7) +
    geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "red") +
    facet_wrap(~type, nrow = 1) +
    labs(x = "Prediction", y = "DV")
}

#' Residual vs TIME and vs PRED, side by side as one faceted scatter
#'
#' The `ggcertara::gof()` fallback for the CWRES panel, same rationale as
#' `gof_fallback()` above.
cwres_fallback <- function(tab) {
  long <- rbind(
    data.frame(x = tab$time, cwres = tab$cwres, type = "vs TIME", stringsAsFactors = FALSE),
    data.frame(x = tab$pred, cwres = tab$cwres, type = "vs PRED", stringsAsFactors = FALSE)
  )
  ggplot(long, aes(x, cwres)) +
    geom_point(alpha = 0.3, size = 0.7) +
    geom_hline(yintercept = 0, linetype = "dashed", colour = "red") +
    geom_hline(yintercept = c(-2, 2), linetype = "dotted", colour = "grey40") +
    facet_wrap(~type, nrow = 1, scales = "free_x") +
    labs(x = NULL, y = "CWRES")
}

#' DV vs PRED / IPRED goodness-of-fit scatter (ggcertara panels 4, 3, or a
#' plain ggplot2 fallback when ggcertara is unavailable -- see HAS_GGCERTARA)
#'
#' Returns NULL (plus a message) when `tab` lacks the needed columns -- same
#' "skip" behaviour `fit-report-template.Rmd` had before this was factored
#' out of it. `ggcertara::gof()` requires lowercase column names.
plot_gof <- function(tab) {
  if (!all(c("DV", "PRED", "IPRED") %in% names(tab))) {
    message("plot_gof: table missing DV/PRED/IPRED -- skipping.")
    return(NULL)
  }
  names(tab) <- tolower(names(tab))
  if (HAS_GGCERTARA) {
    gof(tab, panels = c(4, 3), layout = list(nrow = 1, ncol = 2))
  } else {
    gof_fallback(tab)
  }
}

#' CWRES vs TIME / PRED residual scatter (ggcertara panels 6, 5, or a plain
#' ggplot2 fallback when ggcertara is unavailable -- see HAS_GGCERTARA)
plot_cwres <- function(tab) {
  if (!all(c("TIME", "CWRES", "PRED") %in% names(tab))) {
    message("plot_cwres: table missing TIME/CWRES/PRED -- skipping.")
    return(NULL)
  }
  names(tab) <- tolower(names(tab))
  if (HAS_GGCERTARA) {
    gof(tab, panels = c(6, 5), layout = list(nrow = 1, ncol = 2))
  } else {
    cwres_fallback(tab)
  }
}

#' Per-ETA distribution panel, one histogram+density facet per ETA
#'
#' One row per subject (first occurrence of `id_col`) -- a table row repeats
#' a subject's ETAs on every observation row.
#' `shrinkage` (from `read_rsnlme_eta_shrinkage()`) is optional: when
#' supplied, each facet's strip is annotated with that ETA's shrinkage %; when
#' NULL, the strip reads "(shrinkage: n/a)" rather than silently omitting the
#' caveat -- a >30%-shrunk ETA's shape is the prior, not a data-driven finding.
plot_eta_panel <- function(tab, shrinkage = NULL, id_col = "ID", eta_labels = NULL) {
  eta_cols <- grep("^ETA\\d+$", names(tab), value = TRUE)
  if (length(eta_cols) == 0 || !(id_col %in% names(tab))) {
    message("plot_eta_panel: table has no ETA columns -- skipping.")
    return(NULL)
  }
  one_per_id <- tab[!duplicated(tab[[id_col]]), c(id_col, eta_cols), drop = FALSE]

  long <- do.call(rbind, lapply(eta_cols, function(col) {
    pct <- if (!is.null(shrinkage) && col %in% names(shrinkage)) shrinkage[[col]] else NA_real_
    # Engine's own eta name (RsNLME nCl, nV) beside ETA<n>, when known.
    name <- if (!is.null(eta_labels) && col %in% names(eta_labels)) {
      sprintf("%s [%s]", col, eta_labels[[col]])
    } else {
      col
    }
    strip <- if (is.na(pct)) {
      paste0(name, " (shrinkage: n/a)")
    } else {
      # round() before the zero-check avoids a "-0.0%" display artifact from
      # tiny negative shrinkage values (numerically ~0, common near a boundary).
      pct_r <- round(pct, 1)
      if (pct_r == 0) pct_r <- 0
      sprintf("%s (shrinkage %.1f%%)", name, pct_r)
    }
    data.frame(eta_name = strip, value = one_per_id[[col]], stringsAsFactors = FALSE)
  }))

  ggplot(long, aes(value)) +
    geom_histogram(aes(y = after_stat(density)), bins = 20, fill = "grey70", colour = "white") +
    geom_density(colour = "steelblue", linewidth = 0.6) +
    geom_vline(xintercept = 0, linetype = "dashed", colour = "red") +
    facet_wrap(~eta_name, scales = "free") +
    labs(x = "ETA value", y = "Density")
}

#' Largest absolute loess excursion of CWRES against TIME and against PRED
#'
#' A flat-looking and a trending loess differ by a fraction of a CWRES unit on an
#' axis spanning several, which is easy to misread in a PNG. This is that
#' difference as a number. Returns NULL when `tab` lacks the needed columns and
#' NA for a margin that cannot be fitted (too few points), never an error.
compute_cwres_loess_excursion <- function(tab) {
  if (!all(c("TIME", "CWRES", "PRED") %in% names(tab))) return(NULL)
  one <- function(x, y) {
    ok <- is.finite(x) & is.finite(y)
    if (sum(ok) < 10L) return(NA_real_)
    fit <- tryCatch(suppressWarnings(stats::loess(y[ok] ~ x[ok])),
                    error = function(e) NULL)
    if (is.null(fit)) return(NA_real_)
    max(abs(stats::fitted(fit)))
  }
  list(time = one(tab$TIME, tab$CWRES), pred = one(tab$PRED, tab$CWRES),
       n = sum(is.finite(tab$CWRES)))
}

#' % of CWRES points beyond +/-4 and +/-6 (magnitude check)
#'
#' Pure/no-I/O, same tier as plot_gof/plot_cwres/plot_eta_panel -- computed on the same
#' MDV==0-filtered `tab` the CLI wrapper already builds for plotting. Quantifies
#' "points routinely outside +/-4-6 in clusters".
compute_cwres_exceedance <- function(tab) {
  if (!"CWRES" %in% names(tab)) {
    message("compute_cwres_exceedance: table missing CWRES -- skipping.")
    return(NULL)
  }
  # A record the model predicts as exactly zero (typically TIME = 0 after an oral dose) has
  # IWRES = Inf and a spurious CWRES; counting it makes the statistic pure artifact.
  drop <- rep(FALSE, nrow(tab))
  if ("IPRED" %in% names(tab)) drop <- drop | (!is.na(tab$IPRED) & tab$IPRED == 0)
  if ("IWRES" %in% names(tab)) drop <- drop | (!is.na(tab$IWRES) & !is.finite(tab$IWRES))
  cwres <- tab$CWRES[!drop]
  n <- sum(!is.na(cwres))
  if (n == 0) {
    message("compute_cwres_exceedance: no non-NA CWRES values -- skipping.")
    return(NULL)
  }
  list(
    n            = n,
    n_excluded   = sum(drop & !is.na(tab$CWRES)),
    pct_beyond_4 = 100 * sum(abs(cwres) > 4, na.rm = TRUE) / n,
    pct_beyond_6 = 100 * sum(abs(cwres) > 6, na.rm = TRUE) / n
  )
}

# ==== Layer 1b: per-analyte views (multi-observation-type runs only) ========
#
# Pooling several observation types onto one axis averages their misfit away.
# When analyte concentrations span orders of magnitude the pooled cloud is
# dominated by whichever analyte contributes the most points, so a model
# over-predicting another analyte severalfold can still look clean. Everything
# below is additive to the pooled panels and activates only when the table
# actually distinguishes observation types.

#' Column identifying observation type, or NULL when the run is single-analyte
#'
#' `DVID` is the convention; `CMT` is the fallback for a run that
#' separates observations by compartment instead. A column carrying one distinct
#' value is not a stratifier, so it reads as single-analyte.
analyte_column <- function(tab) {
  for (col in c("DVID", "CMT")) {
    if (col %in% names(tab) && length(unique(stats::na.omit(tab[[col]]))) > 1L) {
      return(col)
    }
  }
  NULL
}

#' TRUE when the model was fitted log-transformed-both-sides
#'
#' The table carries no record of the error model, so LTBS is inferred from
#' negative `DV` values: on an LTBS fit `DV`/`IPRED` are already logs, and a
#' natural-scale concentration cannot go negative.
is_ltbs <- function(tab) {
  "DV" %in% names(tab) && any(tab$DV < 0, na.rm = TRUE)
}

#' Nominal-time bin per row, for the bias-versus-time breakdown
#'
#' Prefers an explicit nominal-time column when the table carries one. Otherwise
#' a sparse sampling grid is already its own set of bins, while a dense or
#' continuous time vector is cut into quantile bins labelled by each bin's
#' median time -- so the breakdown stays readable for either design.
nominal_time <- function(tab, max_levels = 25L, n_bins = 8L) {
  for (col in c("NTIME", "NTIM", "TAFD", "TAD")) {
    if (col %in% names(tab)) return(tab[[col]])
  }
  if (!("TIME" %in% names(tab))) return(NULL)
  times <- tab$TIME
  if (length(unique(stats::na.omit(times))) <= max_levels) return(times)

  probs  <- seq(0, 1, length.out = n_bins + 1L)
  breaks <- unique(stats::quantile(times, probs = probs, na.rm = TRUE))
  bins   <- cut(times, breaks = breaks, include.lowest = TRUE, labels = FALSE)
  bin_median <- tapply(times, bins, stats::median, na.rm = TRUE)
  round(unname(bin_median[as.character(bins)]), 2)
}

#' Attach `analyte`, `logres`, `pred_natural` and `nominal_time` columns
#'
#' Returns NULL (with a message) when the run is single-analyte or the table
#' lacks what the per-analyte views need, so callers can skip cleanly.
#'
#' `logres` is the residual in the log domain on either kind of fit:
#' `DV - IPRED` when the model was fitted log-transformed-both-sides (DV and
#' IPRED are already logs), `log(DV) - log(IPRED)` on a natural-scale fit. Rows
#' where a natural-scale `DV` or `IPRED` is not strictly positive (BLQ
#' placeholders, a collapsed prediction) are left `NA` rather than logged, so no
#' NaN/-Inf leaks into the medians below. `pred_natural` back-transforms `PRED`
#' when needed, so the CWRES facet can use a log x-axis on either kind of fit.
add_analyte_residuals <- function(tab) {
  analyte_col <- analyte_column(tab)
  if (is.null(analyte_col)) {
    message("add_analyte_residuals: one observation type -- no per-analyte views.")
    return(NULL)
  }
  if (!all(c("DV", "IPRED") %in% names(tab))) {
    message("add_analyte_residuals: table missing DV/IPRED -- skipping.")
    return(NULL)
  }

  ltbs <- is_ltbs(tab)
  tab$analyte <- factor(paste0(analyte_col, " ", tab[[analyte_col]]))

  if (ltbs) {
    tab$logres <- tab$DV - tab$IPRED
  } else {
    logres <- rep(NA_real_, nrow(tab))
    ok <- !is.na(tab$DV) & !is.na(tab$IPRED) & tab$DV > 0 & tab$IPRED > 0
    logres[ok] <- log(tab$DV[ok]) - log(tab$IPRED[ok])
    tab$logres <- logres
  }
  tab$logres[!is.finite(tab$logres)] <- NA_real_

  if ("PRED" %in% names(tab)) {
    tab$pred_natural <- if (ltbs) exp(tab$PRED) else tab$PRED
  }
  tab$dv_natural <- if (ltbs) exp(tab$DV) else tab$DV
  tab$ipred_natural <- if (ltbs) exp(tab$IPRED) else tab$IPRED
  tab$nominal_time <- nominal_time(tab)
  attr(tab, "ltbs") <- ltbs
  tab
}

#' Per-analyte residual summary: n, CWRES centre/spread, log-residual bias/RMSE
#'
#' `median_logres` is the number the pooled panels hide -- the systematic
#' multiplicative bias for that analyte, independent of how many points it
#' contributes. `fold_bias` is the same figure as a fold-change (>1 means DV
#' exceeds IPRED, i.e. the model under-predicts) so it can be read without
#' exponentiating by hand.
summarise_analyte_residuals <- function(tab) {
  if (is.null(tab)) return(NULL)

  by_analyte <- split(seq_len(nrow(tab)), tab$analyte)
  rows <- lapply(names(by_analyte), function(level) {
    i      <- by_analyte[[level]]
    cwres  <- if ("CWRES" %in% names(tab)) tab$CWRES[i] else NA_real_
    logres <- tab$logres[i]
    n_res  <- sum(!is.na(logres))
    med    <- if (n_res == 0) NA_real_ else stats::median(logres, na.rm = TRUE)
    data.frame(
      analyte       = level,
      n             = length(i),
      n_logres      = n_res,
      mean_cwres    = if (all(is.na(cwres))) NA_real_ else round(mean(cwres, na.rm = TRUE), 3),
      sd_cwres      = if (sum(!is.na(cwres)) < 2L) NA_real_ else round(stats::sd(cwres, na.rm = TRUE), 3),
      median_logres = round(med, 3),
      fold_bias     = round(exp(med), 2),
      rmse_logres   = if (n_res == 0) NA_real_ else round(sqrt(mean(logres^2, na.rm = TRUE)), 3),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

#' Median log residual by nominal time within analyte (analytes x times matrix)
#'
#' A bias confined to one mid-profile window averages out of an all-times
#' median, and that shape is exactly what a wrong linkage or absorption
#' structure leaves behind -- so it is tabulated separately rather than
#' collapsed. Columns are ordered by time, not lexically.
summarise_analyte_time_bias <- function(tab) {
  if (is.null(tab) || is.null(tab$nominal_time)) return(NULL)
  ok <- !is.na(tab$nominal_time) & !is.na(tab$logres)
  if (!any(ok)) return(NULL)

  wide <- tapply(
    tab$logres[ok],
    list(as.character(tab$analyte[ok]), tab$nominal_time[ok]),
    stats::median
  )
  wide <- wide[, order(suppressWarnings(as.numeric(colnames(wide)))), drop = FALSE]
  round(wide, 2)
}

#' DV vs IPRED goodness-of-fit, faceted by analyte
#'
#' The pooled `plot_gof()` scatter plots every observation type on one axis;
#' when analytes span orders of magnitude that axis is dominated by whichever
#' one contributes the most points, and a model that over- or under-predicts a
#' different analyte severalfold can still look clean pooled. Free scales per
#' facet, same reason as `plot_cwres_by_analyte()` below.
plot_gof_by_analyte <- function(tab) {
  if (is.null(tab) || !all(c("dv_natural", "ipred_natural") %in% names(tab))) {
    message("plot_gof_by_analyte: table missing DV/IPRED -- skipping.")
    return(NULL)
  }
  ok <- tab$dv_natural > 0 & tab$ipred_natural > 0 &
    is.finite(tab$dv_natural) & is.finite(tab$ipred_natural)
  if (!any(ok)) {
    message("plot_gof_by_analyte: no positive DV/IPRED pairs -- skipping.")
    return(NULL)
  }
  ggplot(tab[ok, ], aes(ipred_natural, dv_natural)) +
    geom_point(alpha = 0.3, size = 0.7) +
    geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "red") +
    scale_x_log10() +
    scale_y_log10() +
    facet_wrap(~analyte, scales = "free") +
    labs(x = "IPRED (log scale)", y = "DV (log scale)")
}

#' CWRES vs population prediction, faceted by analyte
#'
#' Free x scales per facet: analytes whose concentrations differ by orders of
#' magnitude would otherwise share an axis on which most of them are a vertical
#' line.
plot_cwres_by_analyte <- function(tab) {
  if (is.null(tab) || !all(c("CWRES", "pred_natural") %in% names(tab))) {
    message("plot_cwres_by_analyte: table missing CWRES/PRED -- skipping.")
    return(NULL)
  }
  ggplot(tab, aes(pred_natural, CWRES)) +
    geom_point(alpha = 0.3, size = 0.7) +
    geom_hline(yintercept = 0, linetype = "dashed", colour = "red") +
    geom_hline(yintercept = c(-2, 2), linetype = "dotted", colour = "grey40") +
    geom_smooth(method = "loess", formula = y ~ x, se = FALSE,
                colour = "firebrick", linewidth = 0.6) +
    scale_x_log10() +
    facet_wrap(~analyte, scales = "free_x") +
    labs(x = "Population prediction (log scale)", y = "CWRES")
}

#' Log-domain residual vs time, faceted by analyte
plot_resid_time_by_analyte <- function(tab) {
  if (is.null(tab) || !all(c("TIME", "logres") %in% names(tab))) {
    message("plot_resid_time_by_analyte: table missing TIME/logres -- skipping.")
    return(NULL)
  }
  ggplot(tab, aes(TIME, logres)) +
    geom_point(alpha = 0.25, size = 0.7) +
    geom_hline(yintercept = 0, linetype = "dashed", colour = "red") +
    geom_smooth(method = "loess", formula = y ~ x, se = FALSE,
                colour = "firebrick", linewidth = 0.6) +
    facet_wrap(~analyte) +
    labs(x = "Time", y = "log residual (DV - IPRED, log domain)")
}

# ==== Layer 2: CLI wrapper -- only executes when invoked with --run ====

.cli_args <- commandArgs(trailingOnly = TRUE)

if ("--run" %in% .cli_args) {
  get_arg <- function(flag, default = NULL) {
    i <- which(.cli_args == flag)
    if (length(i) == 0) return(default)
    .cli_args[i + 1L]
  }

  run_dir <- get_arg("--run")
  stem    <- get_arg("--stem", basename(run_dir))
  out_dir <- get_arg("--out", file.path(run_dir, "diagnostics"))

  # Only reached via `Rscript nm_diagnostic_plots.R --run ...`, so --file= is
  # guaranteed to be set -- same script_dir() pattern as nm_to_outputs.R.
  script_dir <- function() {
    cmd_args <- commandArgs(trailingOnly = FALSE)
    file_arg <- grep("^--file=", cmd_args, value = TRUE)
    if (length(file_arg) == 1) {
      return(dirname(normalizePath(sub("^--file=", "", file_arg))))
    }
    "submissions/scripts"
  }
  source(file.path(script_dir(), "rsnlme_diagnostic_tables.R"))

  # An RsNLME candidate's residuals.csv / Eta.csv / omega.csv are read into a
  # table-shaped frame for this plotting code.
  tab <- tryCatch(read_rsnlme_tab(run_dir), error = function(e) {
    message("nm_diagnostic_plots: ", conditionMessage(e))
    NULL
  })
  if (is.null(tab)) {
    message("No usable residuals.csv in ", run_dir, " -- nothing rendered.")
  } else {
    eta_labels <- attr(tab, "eta_labels")   # read before subsetting drops it
    if ("MDV" %in% names(tab)) tab <- tab[tab$MDV == 0, ]
    shrinkage <- read_rsnlme_eta_shrinkage(run_dir)
    cat("Engine: RsNLME (residuals.csv; shrinkage SD scale)\n")

    dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

    plots <- list(
      gof_dv_pred = plot_gof(tab),
      cwres_panel = plot_cwres(tab),
      eta_panel   = plot_eta_panel(tab, shrinkage, eta_labels = eta_labels)
    )

    for (nm in names(plots)) {
      p <- plots[[nm]]
      if (is.null(p)) next
      out_path <- file.path(out_dir, paste0(nm, ".png"))
      ggsave(out_path, plot = p, width = 10, height = 6, dpi = 150)
      cat(out_path, "\n")
    }

    cwres_stats <- compute_cwres_exceedance(tab)
    if (!is.null(cwres_stats)) {
      cat(sprintf("CWRES exceedance: %.1f%% beyond +/-4, %.1f%% beyond +/-6 (n=%d; %d record(s) excluded: IPRED=0 or non-finite IWRES)\n",
                   cwres_stats$pct_beyond_4, cwres_stats$pct_beyond_6, cwres_stats$n,
                   cwres_stats$n_excluded))
    }
    loess_ex <- compute_cwres_loess_excursion(tab)
    if (!is.null(loess_ex)) {
      cat(sprintf("CWRES loess excursion: max |loess| %.2f vs TIME, %.2f vs PRED (n=%d)\n",
                   loess_ex$time, loess_ex$pred, loess_ex$n))
    }

    # Additive per-analyte views: no-ops on a single-observation-type run.
    analyte_tab <- add_analyte_residuals(tab)
    if (!is.null(analyte_tab)) {
      analyte_plots <- list(
        gof_by_analyte         = plot_gof_by_analyte(analyte_tab),
        cwres_by_analyte       = plot_cwres_by_analyte(analyte_tab),
        resid_time_by_analyte  = plot_resid_time_by_analyte(analyte_tab)
      )
      for (nm in names(analyte_plots)) {
        p <- analyte_plots[[nm]]
        if (is.null(p)) next
        out_path <- file.path(out_dir, paste0(nm, ".png"))
        ggsave(out_path, plot = p, width = 11, height = 4, dpi = 150)
        cat(out_path, "\n")
      }

      cat("\nError domain: ",
          if (isTRUE(attr(analyte_tab, "ltbs"))) "log (LTBS)" else "natural",
          "\n\nPer-analyte residuals:\n", sep = "")
      print(summarise_analyte_residuals(analyte_tab), row.names = FALSE)

      time_bias <- summarise_analyte_time_bias(analyte_tab)
      if (!is.null(time_bias)) {
        cat("\nMedian log residual by nominal time, within analyte:\n")
        print(time_bias)
      }
    }
  }
}

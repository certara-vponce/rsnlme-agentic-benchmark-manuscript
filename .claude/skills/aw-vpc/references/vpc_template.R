#!/usr/bin/env Rscript
# .claude/skills/aw-vpc/references/vpc_template.R
#
# Sourced only by vpc_render.R -- never read directly by the agent. Runs the
# tidyvpc pipeline against an already-prepared consolidated dataset (see
# scripts/rsnlme/vpc_candidate.R); no engine output or dataset I/O happens here.
#
# tidyvpc API reference:
#   https://cloud.r-project.org/web/packages/tidyvpc/refman/tidyvpc.html

suppressPackageStartupMessages({
  library(tidyvpc)
  library(ggplot2)
})

#' Render one VPC/pcVPC plot from a prepared consolidated dataset
#'
#' @param prepared_df data frame from vpc_candidate.R: one row per
#'   (observation, replicate). Columns: ID, TIME, DVID (optional), DV
#'   (observed), PRED, IPRED, REP, DVSIM (simulated), plus every covariate
#'   carried by the original dataset (DOSE, WT, AGE, SEXF, ...).
#' @param strat character vector of stratification column names, or
#'   character(0)/NULL for unstratified.
#' @param pc logical, prediction-corrected VPC.
#' @param dvid numeric DVID to filter to, or NULL when not multi-analyte.
#' @param bin_method character: "eqcut"/"ntile" (equal-count), "breaks" to use
#'   bin_breaks, "centers", or a classInt method name ("jenks", "kmeans",
#'   "pretty", ...). vpc_render.R defaults to "eqcut" and explains why not
#'   "jenks".
#' @param bin_count integer, number of bins (ignored when bin_method == "breaks").
#' @param bin_breaks numeric vector of bin edges (only used with bin_method == "breaks").
#' @param out_png output PNG path.
#' @param title optional plot title.
#' @param xvar which column to plot/bin on: "TIME" (default, absolute study
#'   time) or "TAD" (time after the most recent dose, from the prepared data).
#'   Absolute TIME is unreadable on a multi-occasion design -- successive
#'   dosing intervals overlap in absolute time, superimposing their profiles
#'   into a sawtooth that can mask real model discrimination between two
#'   candidates whose OFVs differ by over a thousand points. Binning and
#'   row-pairing between observed and simulated data still happen in
#'   chronological (TIME) order either way -- xvar only changes what is
#'   plotted/binned on, never which observed row pairs with which simulated
#'   replicate row.
#' @param log_x,log_y logical, log10 axis. Bins are computed on raw xvar either
#'   way, so neither affects any statistic -- this is readability only. A
#'   schedule spanning more than two decades (1-1344 h with Tmax at 2 h) puts
#'   its entire absorption and alpha phase in a few pixels on a linear axis,
#'   leaving the promoted PNG a picture of the terminal tail.
#' @param xlab,ylab optional axis labels. Worth setting whenever the DV is not
#'   a plain concentration: an LTBS fit's y axis runs from 0 to -15 and needs to
#'   say so, since tidyvpc's default label does not. xlab defaults to "Time
#'   after dose" when xvar == "TAD" and is otherwise left to tidyvpc's default.
#'
#' @return list(png, stats, coverage, n_obs, n_strata, n_replicates, bin_method,
#'   n_bins, caption, xvar)
render_vpc <- function(prepared_df, strat = NULL, pc = FALSE, dvid = NULL,
                        bin_method = "eqcut", bin_count = 8, bin_breaks = NULL,
                        out_png, title = NULL, xvar = "TIME",
                        log_x = FALSE, log_y = FALSE,
                        xlab = NULL, ylab = NULL) {
  df <- prepared_df

  xvar <- match.arg(xvar, c("TIME", "TAD"))
  if (!xvar %in% names(df)) {
    stop(
      "--xvar ", xvar, " not found in the prepared data. TAD requires ",
      "a prepared data file that carries it -- re-run the VPC to add the column.",
      call. = FALSE
    )
  }
  if (is.null(xlab) && xvar == "TAD") xlab <- "Time after dose"

  if (!is.null(dvid)) {
    if (!"DVID" %in% names(df)) {
      stop("--dvid was given but the prepared data has no DVID column.", call. = FALSE)
    }
    df <- df[df$DVID == dvid, , drop = FALSE]
    if (nrow(df) == 0) {
      stop("No rows left after filtering to DVID = ", dvid, call. = FALSE)
    }
  } else if ("DVID" %in% names(df) && length(unique(df$DVID)) > 1) {
    stop(
      "Prepared data has ", length(unique(df$DVID)), " DVID values (",
      paste(sort(unique(df$DVID)), collapse = ", "),
      ") and --dvid was not given -- specify which analyte to plot.",
      call. = FALSE
    )
  }

  if (isTRUE(pc) && !"PRED" %in% names(df)) {
    stop(
      "Prediction-corrected VPC requested but the prepared data has no PRED column ",
      "(observed side).",
      call. = FALSE
    )
  }

  strat <- if (is.null(strat)) character(0) else strat[nzchar(strat)]
  missing_strat <- setdiff(strat, names(df))
  if (length(missing_strat) > 0) {
    stop(
      "Stratification column(s) not found in the prepared data: ",
      paste(missing_strat, collapse = ", "), ".",
      call. = FALSE
    )
  }

  # One row per observation (drop the replicate dimension) for observed().
  # sim_df carries the strat column(s) too -- stratify() needs them on both
  # the observed and simulated sides to split replicate rows by stratum.
  #
  # tidyvpc aligns observed and simulated rows POSITIONALLY, not by any join
  # key -- its own docs for simulated() state simulated data "must be ordered
  # by: Replicate, Subject (ID), Time" (matching row n of each replicate
  # block to row n of the observed data, which must in turn be sorted by
  # Subject (ID), Time). prepared_df's upstream row order (from
  # the prepared data's merge, sorted by ID/ORDINAL with REP cycling
  # innermost) does not satisfy this -- sort both explicitly here rather than
  # relying on merge()'s incidental order.
  obs_cols <- unique(c("ID", "TIME", "DV", "PRED", xvar, strat))
  sim_cols <- unique(c("ID", "TIME", "REP", "DVSIM", xvar, strat))
  obs_df <- unique(df[obs_cols])
  obs_df <- obs_df[order(obs_df$ID, obs_df$TIME), , drop = FALSE]
  sim_df <- df[sim_cols]
  sim_df <- sim_df[order(sim_df$REP, sim_df$ID, sim_df$TIME), , drop = FALSE]

  # X_AXIS is always the plotted/binned column; sorting above stays on absolute
  # TIME regardless of xvar, so the obs<->sim positional pairing tidyvpc
  # requires is unaffected by which column ends up on the x-axis.
  obs_df$X_AXIS <- obs_df[[xvar]]
  sim_df$X_AXIS <- sim_df[[xvar]]

  vpc <- tidyvpc::observed(obs_df, x = X_AXIS, yobs = DV, pred = PRED)
  vpc <- tidyvpc::simulated(vpc, data = sim_df, ysim = DVSIM, xsim = X_AXIS, repl = REP)

  if (length(strat) > 0) {
    strat_formula <- stats::as.formula(paste("~", paste(strat, collapse = " + ")))
    vpc <- tidyvpc::stratify(vpc, strat_formula)
  }

  if (identical(bin_method, "breaks")) {
    if (is.null(bin_breaks)) stop("bin_method = 'breaks' requires bin_breaks.", call. = FALSE)
    vpc <- tidyvpc::binning(vpc, bin = "breaks", breaks = bin_breaks)
  } else {
    vpc <- tidyvpc::binning(vpc, bin = bin_method, nbins = bin_count)
  }

  if (isTRUE(pc)) {
    vpc <- tidyvpc::predcorrect(vpc, pred = PRED, varcorr = TRUE)
  }

  vpc <- tidyvpc::vpcstats(vpc)

  p <- plot(vpc)
  if (!is.null(title)) p <- p + ggplot2::ggtitle(title)
  # Applied to the assembled plot, after binning and vpcstats(): the bins were
  # computed on raw time, so the transform is presentational and changes no
  # number in `stats` below.
  if (isTRUE(log_x)) p <- p + ggplot2::scale_x_log10()
  if (isTRUE(log_y)) p <- p + ggplot2::scale_y_log10()
  if (!is.null(xlab)) p <- p + ggplot2::xlab(xlab)
  if (!is.null(ylab)) p <- p + ggplot2::ylab(ylab)
  if (requireNamespace("ggcertara", quietly = TRUE)) {
    p <- p + ggcertara::theme_certara()
  } else {
    p <- p + ggplot2::theme_bw()
  }

  ggplot2::ggsave(out_png, plot = p, width = 8, height = 6, dpi = 300)

  n_strata <- if (length(strat) > 0) nrow(unique(obs_df[strat])) else 1L

  # The per-bin numbers behind the picture. vpcstats() computes them and this
  # function used to throw them away, leaving the 20%-of-bins gate as something
  # an agent had to eyeball off a PNG. tidyvpc 1.6.0's stats table carries, per
  # bin and per quantile line: `y` (the OBSERVED percentile) and `lo`/`md`/`hi`
  # (the simulated interval and its median).
  #
  # `covered` is the containment test: is the observed percentile inside the
  # simulated interval for that same percentile? That direction is the one that
  # is well defined -- the observed data is a single realization and has no
  # interval of its own.
  stats <- as.data.frame(vpc$stats, stringsAsFactors = FALSE)
  stats$qname <- c(q0.05 = "p05", q0.5 = "p50", q0.95 = "p95")[
    as.character(stats$qname)]
  stats$covered <- !is.na(stats$y) & !is.na(stats$lo) & !is.na(stats$hi) &
    stats$y >= stats$lo & stats$y <= stats$hi
  stats$pc <- isTRUE(pc)
  stats$strat_by <- if (length(strat) > 0) paste(strat, collapse = "+") else NA_character_

  # The bin count the render actually produced, per stratum (binning is
  # by-stratum by default). Reported instead of `bin_count`, which the "breaks"
  # path never consults -- a 13-bin render was captioned and manifested as 8.
  stratum_key <- if (length(strat) > 0) {
    do.call(paste, c(as.list(stats[strat]), sep = "|"))
  } else {
    rep("", nrow(stats))
  }
  n_bins <- max(tapply(as.character(stats$bin), stratum_key,
                       function(x) length(unique(x))))

  caption <- sprintf(
    "VPC%s%s, %d bins (%s), %d replicates, x = %s",
    if (isTRUE(pc)) ", prediction-corrected" else "",
    if (length(strat) > 0) paste0(", stratified by ", paste(strat, collapse = ", ")) else "",
    n_bins, bin_method, length(unique(sim_df$REP)), xvar
  )

  coverage <- vapply(c("p05", "p50", "p95"), function(q) {
    rows <- stats[stats$qname == q, , drop = FALSE]
    if (nrow(rows) == 0) NA_real_ else round(sum(rows$covered) / nrow(rows), 3)
  }, numeric(1))

  list(
    png = out_png,
    stats = stats,
    coverage = coverage,
    n_obs = nrow(obs_df),
    n_strata = n_strata,
    n_replicates = length(unique(sim_df$REP)),
    bin_method = bin_method,
    n_bins = n_bins,
    caption = caption,
    xvar = xvar
  )
}

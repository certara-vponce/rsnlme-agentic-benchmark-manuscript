# submissions/scripts/fit_metrics.R
#
# Fit-quality metrics computed from a submission's own conformant output/ --
# how good the fit is, as distinct from how close the structure came to truth.
# Introduced with scorer 1.7.0.
#
# Shared deliberately by score_submission.R (which writes these onto a new
# leaderboard row) and backfill_leaderboard_fit_metrics.R (which fills them in
# for rows scored before 1.7.0). One implementation, so a backfilled value and
# a freshly-scored one cannot silently disagree.
#
# Every metric is NA when its source artifact is absent. An unavailable
# diagnostic is absent, never a flattering zero: gof_r2 = 0 would read as a
# catastrophic fit and vpc_cov = 0 as a model that captures nothing, when what
# is actually true is that nobody measured.

# Where this file lives, so the RsNLME adapter beside it can be found regardless of the
# caller's cwd. Resolved at source time: --file= names the *entry* script, and both callers
# of this file sit in this same directory.
.fit_metrics_dir <- local({
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa) == 1) dirname(normalizePath(sub("^--file=", "", fa))) else "."
})

#' Worst-case RSE% over the estimated parameters of a submission
#'
#' Fixed rows carry no standard error by construction and a covariance abort
#' leaves every rse_pct NA -- both yield NA, which is the honest answer to "how
#' precise was this fit" when the engine never said.
max_rse_from_params <- function(params) {
  if (!all(c("rse_pct", "fixed") %in% names(params))) return(NA_real_)
  est_rse <- params$rse_pct[!params$fixed]
  if (length(est_rse) == 0 || all(is.na(est_rse))) return(NA_real_)
  round(max(est_rse, na.rm = TRUE), 1)
}

#' VPC bin coverage per percentile line
#'
#' The fraction of bins in which the OBSERVED percentile falls inside the
#' simulated prediction interval for that same percentile -- the direction that
#' is well defined, since the observed data is a single realization and has no
#' interval of its own. One figure per line rather than one pooled number: a
#' model can track the median and miss the spread entirely, and pooling hides
#' exactly that.
#'
#' Reads the `vpc_stats*.csv` written by the VPC renderer, and falls
#' back to that directory's `manifest.csv` when no stats file is readable.
#' Absent for every run fitted before the VPC gate existed.
#'
#' Two sources because the promotion rule and this computation disagree about
#' which file must reach `output/vpc/`: the promotion rule requires the PNG and the
#' manifest row, so a submission that follows it exactly has no stats file here.
#' The stats file stays authoritative when present -- it is the bin-level
#' computation, and the manifest only records what a render already concluded.
vpc_coverage <- function(vpc_dir) {
  out <- c(p05 = NA_real_, p50 = NA_real_, p95 = NA_real_)
  if (!dir.exists(vpc_dir)) return(out)

  from_stats <- vpc_coverage_from_stats(vpc_dir)
  if (!all(is.na(from_stats))) return(from_stats)

  vpc_coverage_from_manifest(vpc_dir)
}

#' Bin-level coverage pooled over every stats file in a VPC directory
#'
#' Stratified and unstratified renders carry different column sets -- a
#' stratified file adds the stratifying variable and `n_xvar` -- so the files are
#' bound on their common columns. A positional bind of them errors, and
#' swallowing that error silently returned NA for all three lines, which is how
#' a submission with a stratified VPC lost its coverage columns without saying so.
vpc_coverage_from_stats <- function(vpc_dir) {
  out <- c(p05 = NA_real_, p50 = NA_real_, p95 = NA_real_)

  files <- list.files(vpc_dir, full.names = TRUE)
  files <- files[startsWith(basename(files), "vpc_stats") &
                   endsWith(files, ".csv")]
  if (length(files) == 0) return(out)

  tabs <- lapply(files, function(f) {
    tryCatch(read.csv(f, stringsAsFactors = FALSE), error = function(e) NULL)
  })
  tabs <- tabs[!vapply(tabs, is.null, logical(1))]
  tabs <- Filter(function(x) all(c("qname", "covered") %in% names(x)), tabs)
  if (length(tabs) == 0) return(out)

  keep <- Reduce(intersect, lapply(tabs, names))
  vs <- do.call(rbind, lapply(tabs, function(x) x[, keep, drop = FALSE]))

  for (q in names(out)) {
    rows <- vs[vs$qname == q & !is.na(vs$covered), , drop = FALSE]
    if (nrow(rows) > 0) {
      out[[q]] <- round(sum(as.logical(rows$covered)) / nrow(rows), 3)
    }
  }
  out
}

#' Coverage as recorded per render in a VPC directory's manifest.csv
#'
#' Averaged over the manifest's rows, since each row is one render's already-
#' computed coverage. Coarser than the bin-level pooling above -- a 3-bin render
#' and a 30-bin one count equally -- so it is the fallback, not the default.
vpc_coverage_from_manifest <- function(vpc_dir) {
  out <- c(p05 = NA_real_, p50 = NA_real_, p95 = NA_real_)

  path <- file.path(vpc_dir, "manifest.csv")
  if (!file.exists(path)) return(out)
  mf <- tryCatch(read.csv(path, stringsAsFactors = FALSE),
                 error = function(e) NULL)
  if (is.null(mf) || nrow(mf) == 0) return(out)

  for (q in names(out)) {
    col <- paste0("cov_", q)
    if (!col %in% names(mf)) next
    vals <- suppressWarnings(as.numeric(mf[[col]]))
    vals <- vals[!is.na(vals)]
    if (length(vals) > 0) out[[q]] <- round(mean(vals), 3)
  }
  out
}

#' Every artifact-derived fit-quality metric for one submission
#'
#' @param out_dir A submission's conformant `output/` directory.
#' @param params Optionally the already-loaded parameters.csv, to avoid reading
#'   it twice. Read from `out_dir` when omitted.
#' @return list(max_rse_pct, max_abs_shrink_pct, gof_r2, gof_slope,
#'   vpc_cov_p05, vpc_cov_p50, vpc_cov_p95)
#'
#' `max_abs_bias_pct` is deliberately NOT here: it needs the sealed truth and
#' the parameter mapper, so it belongs to the scorer.
compute_fit_metrics <- function(out_dir, params = NULL) {
  if (is.null(params)) {
    ppath <- file.path(out_dir, "parameters.csv")
    params <- if (file.exists(ppath)) {
      read.csv(ppath, stringsAsFactors = FALSE)
    } else {
      NULL
    }
  }

  # The winner's diagnostic tables (residuals.csv / Eta.csv / omega.csv) sit in
  # output/control/. Without them the shrinkage and DV~IPRED columns stay NA:
  # "not measured", never a flattering zero.
  ctl_dir <- file.path(out_dir, "control")
  gof <- NULL
  shrink <- NULL
  adapter <- file.path(.fit_metrics_dir, "rsnlme_diagnostic_tables.R")
  if (file.exists(adapter) &&
      file.exists(file.path(ctl_dir, "residuals.csv"))) {
    local_env <- new.env(parent = globalenv())
    sys.source(adapter, envir = local_env)
    shrink <- tryCatch(local_env$read_rsnlme_eta_shrinkage(ctl_dir),
                       error = function(e) NULL)
    # DV ~ IPRED: a slope near 1 with a high R-squared says the individual
    # predictions track the observations without systematic compression. Both are
    # reported raw -- no threshold is attached, deliberately.
    gof <- tryCatch(local_env$fit_gof_stats(local_env$read_rsnlme_tab(ctl_dir)),
                    error = function(e) NULL)
  }
  max_abs_shrink_pct <- if (is.null(shrink) || all(is.na(shrink))) {
    NA_real_
  } else {
    round(max(abs(shrink), na.rm = TRUE), 1)
  }
  vpc_cov <- vpc_coverage(file.path(out_dir, "vpc"))

  list(
    max_rse_pct        = if (is.null(params)) NA_real_ else max_rse_from_params(params),
    max_abs_shrink_pct = max_abs_shrink_pct,
    gof_r2             = if (is.null(gof)) NA_real_ else round(gof$r2, 4),
    gof_slope          = if (is.null(gof)) NA_real_ else round(gof$slope, 4),
    vpc_cov_p05        = vpc_cov[["p05"]],
    vpc_cov_p50        = vpc_cov[["p50"]],
    vpc_cov_p95        = vpc_cov[["p95"]]
  )
}

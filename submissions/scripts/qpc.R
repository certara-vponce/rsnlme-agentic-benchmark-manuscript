# submissions/scripts/qpc.R
#
# Quantitative Predictive Check (QPC) for a submission's final model: one
# prediction-corrected VPC summarised as a scalar by tidyvpc::qpcstats().
#
# Every choice that could differ between cells is fixed here, so a cell's score
# depends on its own model and nothing else:
#   - prediction-corrected, unstratified (stratification is a cell's own choice)
#   - eqcut bins; the bin count comes from the BLINDED INPUT, never the cell
#   - x axis TIME for single-dose designs, TAD (time since last dose) for
#     multi-dose ones; decided from the input
#   - qpcstats() defaults: alpha = 0.05, default weights, sharp_ref and
#     interval_ref left NULL (self-normalising, so adding a cell never moves
#     another cell's score)
#
# Only the artifact-reading and writing pieces are shared with the scorer
# (read_qpc_stats); computing needs the simulation, so it runs at VPC time and
# leaves a small, committable output/vpc/qpc_stats.csv.

QPC_FIELDS <- c("qpc_score", "pen_cov_med", "pen_cov_tail", "pen_mae",
                "pen_drift", "pen_sharp", "pen_interval",
                "cov_p05", "cov_p50", "cov_p95")

QPC_MIN_BINS <- 4L
QPC_MAX_BINS <- 20L

# Blinded-input CSV with the optional `C,Data Desc,...` banner line some
# rungs carry above the header.
read_qpc_input <- function(input_csv) {
  first <- readLines(input_csv, n = 1L, warn = FALSE)
  skip <- if (grepl("^C,Data Desc", first)) 1L else 0L
  read.csv(input_csv, skip = skip, na.strings = c(".", "NA"),
           stringsAsFactors = FALSE)
}

#' Distinct analytes observed in the input (1 when there is no DVID column)
qpc_dvids <- function(input_csv) {
  x <- read_qpc_input(input_csv)
  x <- x[x$EVID == 0, , drop = FALSE]
  if (!"DVID" %in% names(x)) return(1L)
  sort(unique(as.integer(stats::na.omit(x$DVID))))
}

#' Number of eqcut bins: observation times per subject, clamped
#'
#' Roughly one nominal sampling time per bin. Derived from the design in the
#' blinded input, so every cell of a rung gets the same count whatever it fitted.
qpc_bin_count <- function(input_csv, dvid = NULL) {
  x <- read_qpc_input(input_csv)
  x <- x[x$EVID == 0, , drop = FALSE]
  if (!is.null(dvid) && "DVID" %in% names(x)) {
    x <- x[x$DVID == dvid, , drop = FALSE]
  }
  obs <- unique(x[c("ID", "TIME")])
  n_id <- length(unique(obs$ID))
  if (n_id == 0L) return(QPC_MIN_BINS)
  as.integer(max(QPC_MIN_BINS,
                 min(QPC_MAX_BINS, round(nrow(obs) / n_id))))
}

#' Is this a multi-dose design? Read from the input, never from a cell
qpc_is_multidose <- function(input_csv) {
  x <- read_qpc_input(input_csv)
  doses <- x[x$EVID == 1, , drop = FALSE]
  if (any(table(doses$ID) > 1L)) return(TRUE)
  "ADDL" %in% names(doses) && any(doses$ADDL > 0, na.rm = TRUE)
}

#' Add TAD (time since last dose) from the blinded input's dose records
#'
#' Older prepared VPC data carries no TAD, and the dose schedule is already in
#' the input: explicit dose records plus any ADDL/II expansion. A row with no
#' dose at or before it gets NA. Data that already has a TAD column is returned
#' unchanged, so a newer preparation step is never second-guessed.
qpc_add_tad <- function(prepared_df, input_csv) {
  if ("TAD" %in% names(prepared_df)) return(prepared_df)

  x <- read_qpc_input(input_csv)
  doses <- x[x$EVID == 1, , drop = FALSE]
  addl <- if ("ADDL" %in% names(doses)) doses$ADDL else rep(NA_real_, nrow(doses))
  ii <- if ("II" %in% names(doses)) doses$II else rep(NA_real_, nrow(doses))
  addl[is.na(addl)] <- 0
  ii[is.na(ii)] <- 0

  times <- lapply(seq_len(nrow(doses)), function(i) {
    data.frame(ID = doses$ID[i], DOSE_TIME = doses$TIME[i] + (0:addl[i]) * ii[i])
  })
  schedule <- do.call(rbind, times)
  by_id <- split(schedule$DOSE_TIME, schedule$ID)

  tad <- rep(NA_real_, nrow(prepared_df))
  for (id in unique(prepared_df$ID)) {
    rows <- which(prepared_df$ID == id)
    d <- sort(by_id[[as.character(id)]])
    if (length(d) == 0L) next
    last <- findInterval(prepared_df$TIME[rows], d)
    tad[rows] <- ifelse(last > 0L, prepared_df$TIME[rows] - d[pmax(last, 1L)],
                        NA_real_)
  }
  prepared_df$TAD <- tad
  prepared_df
}

#' QPC of one analyte from prepared VPC data
#'
#' @param prepared_df One row per (observation, replicate), as written by
#'   prepare_vpc_data.R: ID, TIME, REP, DV, DVSIM, PRED, plus TAD for xvar TAD.
#' @return One-row data.frame: dvid, xvar, n_bins, n_obs, n_replicates and the
#'   QPC_FIELDS.
qpc_compute <- function(prepared_df, nbins, xvar = "TIME", dvid = NULL) {
  xvar <- match.arg(xvar, c("TIME", "TAD"))
  needed <- unique(c("ID", "TIME", "REP", "DV", "DVSIM", "PRED", xvar))
  missing_cols <- setdiff(needed, names(prepared_df))
  if (length(missing_cols) > 0) {
    stop("Prepared VPC data lacks column(s): ",
         paste(missing_cols, collapse = ", "),
         if ("TAD" %in% missing_cols) {
           " -- re-run prepare_vpc_data.R to add TAD"
         }, call. = FALSE)
  }

  df <- prepared_df
  if (!is.null(dvid) && "DVID" %in% names(df)) {
    df <- df[df$DVID == dvid, , drop = FALSE]
  }
  # No preceding dose -> no time-since-dose; those rows cannot be placed.
  df <- df[!is.na(df[[xvar]]), , drop = FALSE]
  if (nrow(df) == 0L) stop("No rows left to score.", call. = FALSE)

  # tidyvpc pairs observed and simulated rows by position, so both sides are
  # sorted explicitly on absolute TIME rather than trusting the merge order.
  obs_df <- unique(df[c("ID", "TIME", "DV", "PRED", xvar)])
  obs_df <- obs_df[order(obs_df$ID, obs_df$TIME), , drop = FALSE]
  sim_df <- df[c("ID", "TIME", "REP", "DVSIM", xvar)]
  sim_df <- sim_df[order(sim_df$REP, sim_df$ID, sim_df$TIME), , drop = FALSE]
  obs_df$X_AXIS <- obs_df[[xvar]]
  sim_df$X_AXIS <- sim_df[[xvar]]

  vpc <- tidyvpc::observed(obs_df, x = X_AXIS, yobs = DV, pred = PRED)
  vpc <- tidyvpc::simulated(vpc, data = sim_df, ysim = DVSIM, xsim = X_AXIS,
                            repl = REP)
  vpc <- tidyvpc::binning(vpc, bin = "eqcut", nbins = nbins)
  vpc <- tidyvpc::predcorrect(vpc, pred = PRED, varcorr = TRUE)
  vpc <- tidyvpc::vpcstats(vpc)
  vpc <- tidyvpc::qpcstats(vpc)

  q <- as.data.frame(vpc$qpc.stats)
  if ("qpc_scope" %in% names(q)) q <- q[q$qpc_scope == "overall", , drop = FALSE]
  q <- q[1, , drop = FALSE]

  data.frame(
    dvid = if (is.null(dvid)) NA_integer_ else as.integer(dvid),
    xvar = xvar,
    n_bins = as.integer(nbins),
    n_obs = nrow(obs_df),
    n_replicates = length(unique(sim_df$REP)),
    qpc_score = q$qpc_score,
    pen_cov_med = q$coverage_penalty_med,
    pen_cov_tail = q$coverage_penalty_tails,
    pen_mae = q$mae_penalty_all,
    pen_drift = q$rho_penalty_all,
    pen_sharp = q$sharpness_penalty,
    pen_interval = q$interval_penalty,
    cov_p05 = q[["coverage_q0.05"]],
    cov_p50 = q[["coverage_q0.5"]] %||% q[["coverage_q0.50"]],
    cov_p95 = q[["coverage_q0.95"]],
    stringsAsFactors = FALSE
  )
}

`%||%` <- function(a, b) if (is.null(a)) b else a

#' Compute QPC for every analyte of a cell and write output/vpc/qpc_stats.csv
#'
#' @param prepared_rds The cell's prepared VPC data for its final model.
#' @param input_csv The rung's blinded input CSV (the source of bin count and
#'   of the single- vs multi-dose decision).
#' @return The written data.frame, one row per analyte.
write_qpc_stats <- function(prepared_rds, input_csv, out_csv) {
  prepared <- readRDS(prepared_rds)
  dvids <- qpc_dvids(input_csv)
  xvar <- if (qpc_is_multidose(input_csv)) "TAD" else "TIME"
  if (xvar == "TAD") prepared <- qpc_add_tad(prepared, input_csv)
  has_dvid <- "DVID" %in% names(prepared)

  rows <- lapply(dvids, function(v) {
    qpc_compute(prepared, nbins = qpc_bin_count(input_csv, v), xvar = xvar,
                dvid = if (has_dvid) v else NULL)
  })
  out <- do.call(rbind, rows)
  out$dvid <- as.integer(dvids)

  dir.create(dirname(out_csv), recursive = TRUE, showWarnings = FALSE)
  write.csv(out, out_csv, row.names = FALSE)
  out
}

#' In-run QPC for a submission's final model, called by the output writer
#'
#' Looks for the final model's prepared VPC data (<stem>_vpc_data.rds) in the run
#' dir's vpc/ or analysis/vpc/, and
#' the blinded input at <root>/datasets/<run-id>/input/<run-id>.csv, where <root> is
#' the project root, four levels above analysis/. Never errors: returns a one-line status string, so
#' a missing VPC cannot block the conformant output.
qpc_for_submission <- function(run_dir, stem, run_id, out_dir) {
  analysis_dir <- dirname(normalizePath(run_dir, winslash = "/", mustWork = FALSE))
  while (!identical(basename(analysis_dir), "analysis") &&
         !identical(dirname(analysis_dir), analysis_dir)) {
    analysis_dir <- dirname(analysis_dir)
  }
  rds_name <- paste0(stem, "_vpc_data.rds")
  rds <- c(file.path(run_dir, "vpc", rds_name), file.path(analysis_dir, "vpc", rds_name))
  rds <- rds[file.exists(rds)]
  if (length(rds) == 0L) {
    return(paste0("QPC not written: no prepared VPC data (", rds_name, ") yet. ",
                  "Run the final VPC, then write_qpc.R."))
  }
  # analysis -> <run-dir> -> <arch> -> submissions -> project root
  root <- dirname(dirname(dirname(dirname(analysis_dir))))
  input <- file.path(root, "datasets", run_id, "input", paste0(run_id, ".csv"))
  if (!file.exists(input)) {
    return(paste0("QPC not written: blinded input not found at ", input, "."))
  }
  out_csv <- file.path(out_dir, "vpc", "qpc_stats.csv")
  res <- tryCatch(write_qpc_stats(rds[1], input, out_csv),
                  error = function(e) conditionMessage(e))
  if (is.character(res)) return(paste0("QPC FAILED: ", res))
  sprintf("Wrote %s: qpc_score %s (%s, %s bins, %s replicates)", out_csv,
          paste(round(res$qpc_score, 3), collapse = "/"), res$xvar[1],
          paste(unique(res$n_bins), collapse = "/"),
          paste(unique(res$n_replicates), collapse = "/"))
}

#' QPC fields recorded for a cell, NA where none was computed
#'
#' Means over analytes on a multi-analyte rung. NA -- never 0 -- when the file
#' is absent: nobody measured, which is not the same as a perfect score.
#' @return A list of QPC_FIELDS plus n_dvid.
read_qpc_stats <- function(vpc_dir) {
  empty <- c(stats::setNames(as.list(rep(NA_real_, length(QPC_FIELDS))),
                             QPC_FIELDS), list(n_dvid = NA_integer_))
  path <- file.path(vpc_dir, "qpc_stats.csv")
  if (!file.exists(path)) return(empty)
  tab <- tryCatch(read.csv(path, stringsAsFactors = FALSE),
                  error = function(e) NULL)
  if (is.null(tab) || nrow(tab) == 0L || !"qpc_score" %in% names(tab)) {
    return(empty)
  }
  out <- empty
  for (f in intersect(QPC_FIELDS, names(tab))) {
    out[[f]] <- round(mean(as.numeric(tab[[f]]), na.rm = TRUE), 4)
  }
  out$n_dvid <- nrow(tab)
  out
}

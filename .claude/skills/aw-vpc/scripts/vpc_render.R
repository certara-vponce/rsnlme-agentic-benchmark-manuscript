#!/usr/bin/env Rscript
# .claude/skills/aw-vpc/scripts/vpc_render.R
#
# aw-vpc: cheap, repeatable VPC/pcVPC rendering from an already-prepared
# consolidated dataset (<tag>_vpc_data.rds, see scripts/rsnlme/vpc_candidate.R). No
# re-simulation, no re-merge -- change --strat/--pc/--bin-* as many times as needed.
#
# Usage (from project root):
#   Rscript .claude/skills/aw-vpc/scripts/vpc_render.R \
#     --data <path to the prepared _vpc_data.rds> \
#     [--strat <comma-separated column name(s), e.g. "DOSE" or "DOSE,SEXF">] \
#     [--pc TRUE|FALSE]                 (default FALSE) \
#     [--dvid <numeric>]                (required iff the data has >1 DVID) \
#     [--bin-method <eqcut|breaks|ntile|jenks|kmeans|pretty|...>] (default "eqcut") \
#     [--bin-count <int>]               (default: observations per subject) \
#     [--bin-breaks <comma-separated numeric>] \
#     [--max-bin-share <0-1>]           (default 0.25; warn above this) \
#     [--xvar auto|TIME|TAD]            (default "auto": TAD when a subject has >1
#                                        dose, else TIME; TAD = time after the most
#                                        recent dose -- a column of the prepared data) \
#     [--log-x TRUE|FALSE] [--log-y TRUE|FALSE]   (default FALSE) \
#     [--xlab <string>] [--ylab <string>] \
#     [--out <png path>] \
#     [--title <string>]
#
# Why "eqcut" and not "jenks" is the default. jenks minimises within-bin
# variance of the TIME values themselves, so on a schedule that samples densely
# early and sparsely late -- the shape of every PK design here -- it puts the
# whole absorption/distribution phase in one bin: measured, 309 of 593
# observations inside a single 0.01-12.4 h bin, in violation of this skill's own
# rule that no bin may span the absorption phase. That bin then averages early
# over-prediction against early under-prediction and the two cancel, so the
# misfit statistic reads BETTER than it should: median_miss 0.375 under jenks
# against 0.625 under design-based breaks on the same fit. The bias direction is
# always under-reporting misfit, which is the direction that matters. "eqcut"
# gives equal-count bins (quantile edges, cut on the value so equal times cannot
# be split across bins), so no bin can swallow a phase, and the default count is
# the design's own observations-per-subject -- roughly one nominal sampling time
# per bin. jenks remains available explicitly; --max-bin-share flags it when it
# misbehaves.

script_dir <- function() {
  cmd_args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("^--file=", cmd_args, value = TRUE)
  if (length(file_arg) == 1) {
    return(dirname(normalizePath(sub("^--file=", "", file_arg))))
  }
  ".claude/skills/aw-vpc/scripts"
}
source(file.path(script_dir(), "..", "references", "vpc_template.R"))

args <- commandArgs(trailingOnly = TRUE)
get_arg <- function(flag, default = NULL) {
  i <- which(args == flag)
  if (length(i) == 0) return(default)
  args[i + 1L]
}

#' A TRUE|FALSE flag. A bare flag (last argument, or followed by another --flag) means TRUE;
#' any other value that is not TRUE/FALSE stops. Bare `--log-y` used to read as FALSE silently.
get_flag <- function(flag, default = FALSE) {
  i <- which(args == flag)
  if (length(i) == 0) return(default)
  val <- if (i[1] < length(args)) args[i[1] + 1L] else NA_character_
  if (is.na(val) || startsWith(val, "--")) return(TRUE)
  out <- as.logical(val)
  if (is.na(out)) stop(flag, " takes TRUE or FALSE, got: ", val, call. = FALSE)
  out
}

data_path <- get_arg("--data")
if (is.null(data_path)) {
  stop(
    "Usage: vpc_render.R --data <path to prepared .rds> [--strat <cols>] ",
    "[--pc TRUE|FALSE] [--dvid <n>] [--bin-method <name>] [--bin-count <n>] ",
    "[--bin-breaks <csv>] [--max-bin-share <f>] [--xvar auto|TIME|TAD][--log-x TRUE|FALSE] ",
    "[--log-y TRUE|FALSE] [--xlab <s>] [--ylab <s>] [--out <png>] [--title <s>]",
    call. = FALSE
  )
}
if (!file.exists(data_path)) stop("Cannot find --data file: ", data_path, call. = FALSE)

strat_arg <- get_arg("--strat")
strat <- if (is.null(strat_arg)) character(0) else trimws(strsplit(strat_arg, ",")[[1]])
pc <- get_flag("--pc")
dvid_arg <- get_arg("--dvid")
dvid <- if (is.null(dvid_arg)) NULL else as.numeric(dvid_arg)
bin_method <- get_arg("--bin-method", "eqcut")
bin_count_arg <- get_arg("--bin-count")
breaks_arg <- get_arg("--bin-breaks")
bin_breaks <- if (is.null(breaks_arg)) NULL else as.numeric(strsplit(breaks_arg, ",")[[1]])
max_bin_share <- as.numeric(get_arg("--max-bin-share", "0.25"))
xvar <- get_arg("--xvar", "auto")
if (!xvar %in% c("auto", "TIME", "TAD")) {
  stop("--xvar must be auto, TIME or TAD, got: ", xvar, call. = FALSE)
}
log_x <- get_flag("--log-x")
log_y <- get_flag("--log-y")
xlab <- get_arg("--xlab")
ylab <- get_arg("--ylab")
title <- get_arg("--title")

prepared_df <- readRDS(data_path)

# Benchmark settings (aw-engine-selection §4): TAD on multi-dose designs, TIME otherwise.
# Multi-dose = some subject's observations follow more than one distinct dose time.
if (identical(xvar, "auto")) {
  doses_per_id <- if ("DOSE_TIME" %in% names(prepared_df)) {
    tapply(prepared_df$DOSE_TIME, prepared_df$ID,
           function(v) length(unique(stats::na.omit(v))))
  } else {
    0L
  }
  xvar <- if (any(doses_per_id > 1L) && "TAD" %in% names(prepared_df)) "TAD" else "TIME"
}

#' Observations per subject -- the design's own number of sampling times
#'
#' Used as the default bin count so that, with equal-count binning, roughly one
#' nominal sampling time lands in each bin (the binning rule this skill states:
#' each nominal time near the middle of its bin, never one bin per phase).
#' Clamped: too few bins dilutes the comparison, too many empties them.
design_bin_count <- function(df, dvid = NULL) {
  if (!is.null(dvid) && "DVID" %in% names(df)) df <- df[df$DVID == dvid, , drop = FALSE]
  obs <- unique(df[c("ID", "TIME")])
  n_id <- length(unique(obs$ID))
  if (n_id == 0L) return(8L)
  max(4L, min(20L, as.integer(round(nrow(obs) / n_id))))
}

bin_count <- if (is.null(bin_count_arg)) {
  design_bin_count(prepared_df, dvid)
} else {
  as.integer(bin_count_arg)
}

# The same observed-row set the render itself uses -- one row per observation,
# replicate dimension dropped -- needed here to count how many observations
# each bin ended up holding.
obs_used <- prepared_df
if (!is.null(dvid) && "DVID" %in% names(obs_used)) {
  obs_used <- obs_used[obs_used$DVID == dvid, , drop = FALSE]
}
obs_used <- unique(obs_used[unique(c("ID", "TIME", "DV", "PRED", xvar, strat))])

data_dir <- dirname(data_path)
strat_tag <- if (length(strat) > 0) paste(tolower(strat), collapse = "-") else "overall"
pc_tag <- if (isTRUE(pc)) "pc" else "npc"

# The MODEL belongs in the default filename. Prepared .rds files can sit in a
# shared analysis/vpc/ directory, so several candidates naturally
# land there; without the stem, every candidate's render resolved to
# vpc_<strat>_<pc>.png and each silently destroyed the previous model's PNG and
# stats CSV while appending its own manifest row -- four renders, one surviving
# file, and a manifest claiming all four existed. §1c directs a VPC per
# finalist, which is exactly the situation that guarantees the collision.
model_stem <- sub("_vpc_data$", "", tools::file_path_sans_ext(basename(data_path)))

# The analyte belongs there too on multi-DVID data. Without it, successive
# renders for different --dvid values all resolve to the same path.
dvid_levels <- if ("DVID" %in% names(prepared_df)) {
  unique(stats::na.omit(prepared_df$DVID))
} else {
  numeric(0)
}
dvid_tag <- if (length(dvid_levels) > 1L && !is.null(dvid)) paste0("_dvid", dvid) else ""

# TIME and TAD renders of the same strat/pc/dvid combination are genuinely
# different plots (different binning, different x-axis) -- without this tag
# the second render would silently overwrite the first's PNG and stats CSV,
# the same collision the model_stem fix above addresses.
xvar_tag <- if (identical(xvar, "TAD")) "_tad" else ""

default_out <- file.path(
  data_dir, sprintf("vpc_%s_%s_%s%s%s.png", model_stem, strat_tag, pc_tag, dvid_tag, xvar_tag)
)
out_png <- get_arg("--out", default_out)

result <- tryCatch(
  render_vpc(
    prepared_df, strat = strat, pc = pc, dvid = dvid,
    bin_method = bin_method, bin_count = bin_count, bin_breaks = bin_breaks,
    out_png = out_png, title = title, xvar = xvar,
    log_x = log_x, log_y = log_y, xlab = xlab, ylab = ylab
  ),
  error = function(e) {
    cat("VPC render failed: ", conditionMessage(e), "\n", sep = "")
    cat("See aw-vpc SKILL.md section 4 (common tidyvpc failure modes) for likely causes.\n")
    stop(e)
  }
)

stats_df <- result$stats
strat_cols <- intersect(strat, names(stats_df))
stratum_key <- if (length(strat_cols) > 0) {
  do.call(paste, c(stats_df[strat_cols], sep = "|"))
} else {
  rep("", nrow(stats_df))
}

# The stratification column NAME was recorded but not the LEVEL, so §1c's
# "confined to a single small-N stratum" carve-out -- the rule that decides
# whether a misfit matters -- was unanswerable from the file this skill
# designates as authoritative. tidyvpc does emit a column per stratification
# variable; strat_level pairs with strat_by so a reader who does not know the
# variable's name can still tell the strata apart.
stats_df$strat_level <- if (length(strat_cols) > 0) stratum_key else NA_character_

# n_bins was reported as the --bin-count argument, which the `breaks` path never
# uses at all: manifests claimed 8 bins for 13- and 16-bin renders, including in
# the promoted output/vpc/manifest.csv the scorer falls back to. Some of those
# manifests contradicted themselves, carrying coverage values that are exact
# thirteenths while claiming 8 bins. Count what the render actually produced.
n_bins <- result$n_bins
n_bin_cells <- sum(stats_df$qname == "p50")

#' Share of observations in each bin, read back from the render's own labels
#'
#' tidyvpc labels a bin with its interval ("[0.01,8.4)"), so the edges of the
#' binning that actually ran can be recovered without re-deriving them. Returns
#' NULL when the labels are not intervals (bin = "centers", say), in which case
#' the check is skipped rather than guessed at.
bin_shares <- function(labels, x) {
  parsed <- regmatches(labels, regexec("^[[(]([^,]+),([^])]+)[])]$", labels))
  if (any(vapply(parsed, length, integer(1)) != 3L)) return(NULL)
  lo <- suppressWarnings(as.numeric(vapply(parsed, `[`, character(1), 2L)))
  hi <- suppressWarnings(as.numeric(vapply(parsed, `[`, character(1), 3L)))
  if (anyNA(lo) || anyNA(hi) || length(x) == 0L) return(NULL)
  ord <- order(lo)
  lo <- lo[ord]
  hi <- hi[ord]
  n <- vapply(seq_along(lo), function(k) {
    inside <- x >= lo[k] & x < hi[k]
    if (k == length(lo)) inside <- inside | (x >= lo[k] & x <= hi[k])
    sum(inside)
  }, numeric(1))
  data.frame(lo = lo, hi = hi, n = n, share = n / length(x))
}

# Checked per stratum, because binning is per stratum by default.
overloaded <- NULL
for (g in unique(stratum_key)) {
  labs <- unique(as.character(stats_df$bin[stratum_key == g]))
  x <- if (length(strat_cols) > 0) {
    keep <- rep(TRUE, nrow(obs_used))
    for (k in seq_along(strat_cols)) {
      keep <- keep & as.character(obs_used[[strat_cols[k]]]) ==
        strsplit(g, "|", fixed = TRUE)[[1]][k]
    }
    obs_used[[xvar]][keep]
  } else {
    obs_used[[xvar]]
  }
  sh <- bin_shares(labs, x)
  if (is.null(sh)) next
  worst <- sh[which.max(sh$share), , drop = FALSE]
  if (worst$share > max_bin_share) {
    overloaded <- rbind(
      overloaded,
      data.frame(stratum = if (nzchar(g)) g else "(all)", lo = worst$lo,
                 hi = worst$hi, n = worst$n, share = round(worst$share, 3))
    )
  }
}

stats_png_stem <- tools::file_path_sans_ext(basename(result$png))
stats_path <- file.path(data_dir, paste0("vpc_stats_", sub("^vpc_", "", stats_png_stem), ".csv"))
write.csv(stats_df, stats_path, row.names = FALSE)

manifest_path <- file.path(data_dir, "manifest.csv")
manifest_row <- data.frame(
  file = basename(result$png),
  model = model_stem,
  strat = strat_tag,
  pc = pc,
  # Recorded so a multi-analyte manifest says which analyte each row is, rather
  # than leaving it to be inferred from the filename.
  dvid = if (is.null(dvid)) NA_real_ else dvid,
  xvar = result$xvar,
  n_obs = result$n_obs,
  n_replicates = result$n_replicates,
  bin_method = result$bin_method,
  n_bins = n_bins,
  # Bins x strata: the denominator the coverage fractions below are computed
  # over, which is not n_bins once a render is stratified.
  n_bin_cells = n_bin_cells,
  log_x = log_x,
  log_y = log_y,
  # Fraction of bins in which the observed percentile falls inside the
  # simulated interval, one figure per quantile line. A model can track the
  # median and miss the spread entirely, so these are not pooled.
  cov_p05 = result$coverage[["p05"]],
  cov_p50 = result$coverage[["p50"]],
  cov_p95 = result$coverage[["p95"]],
  stats_file = basename(stats_path),
  caption = result$caption,
  stringsAsFactors = FALSE
)
if (file.exists(manifest_path)) {
  existing <- read.csv(manifest_path, stringsAsFactors = FALSE)
  existing <- existing[existing$file != manifest_row$file, , drop = FALSE]
  # A manifest written before the coverage columns existed has fewer columns
  # than the new row, and a bare rbind() dies on the mismatch -- which would
  # make re-rendering a candidate impossible in exactly the directories that
  # already have a VPC. Reconcile both ways instead: absent columns become NA
  # on whichever side lacks them.
  for (col in setdiff(names(manifest_row), names(existing))) existing[[col]] <- NA
  for (col in setdiff(names(existing), names(manifest_row))) manifest_row[[col]] <- NA
  manifest <- rbind(existing[, names(manifest_row), drop = FALSE], manifest_row)
} else {
  manifest <- manifest_row
}
write.csv(manifest, manifest_path, row.names = FALSE)

cat("VPC written: ", result$png, "\n", sep = "")
cat("Per-bin stats: ", stats_path, "\n", sep = "")
cat(
  "Bin coverage (observed percentile inside the simulated interval): ",
  "5th ", result$coverage[["p05"]],
  " | median ", result$coverage[["p50"]],
  " | 95th ", result$coverage[["p95"]],
  "  (over ", n_bin_cells, " bin x stratum cells)\n",
  sep = ""
)
cat(
  "Stratified by: ", if (length(strat) > 0) paste(strat, collapse = ", ") else "(none)",
  "  |  Prediction-corrected: ", pc, "  |  Replicates: ", result$n_replicates, "\n",
  sep = ""
)
cat(
  "Bins: ", n_bins, " (", result$bin_method, ", requested ", bin_count,
  ")  |  Observed N: ", result$n_obs,
  "  |  DVID filter: ", if (is.null(dvid)) "none" else dvid,
  "  |  X variable: ", result$xvar,
  "  |  Axes: ", if (log_x) "log-x" else "linear-x", "/",
  if (log_y) "log-y" else "linear-y", "\n",
  sep = ""
)
if (!is.null(overloaded)) {
  cat(
    "WARNING: a bin holds more than ", round(100 * max_bin_share), "% of the ",
    "observations, so it spans a phase rather than resolving one. A bin that ",
    "wide averages over- against under-prediction and reports LESS misfit than ",
    "there is.\n",
    sep = ""
  )
  for (i in seq_len(nrow(overloaded))) {
    cat(
      "  stratum ", overloaded$stratum[i], ": bin [", overloaded$lo[i], ",",
      overloaded$hi[i], ") holds ", overloaded$n[i], " observations (",
      round(100 * overloaded$share[i]), "%)\n",
      sep = ""
    )
  }
  cat(
    "  Re-render with the default --bin-method eqcut, or with --bin-breaks at ",
    "the nominal sampling times, before reading any misfit number off this ",
    "plot.\n",
    sep = ""
  )
}

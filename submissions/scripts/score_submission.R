#!/usr/bin/env Rscript
# submissions/scripts/score_submission.R
#
# Score a conformant submission output/ against its sealed truth.yaml.
# Writes a score report + appends a row to leaderboard/leaderboard.csv.
#
# Usage (from project root, PowerShell):
#   Rscript submissions/scripts/score_submission.R \
#     --submission submissions/single-react/dataset1-r1/output \
#     --truth      datasets/dataset1/truth/truth.yaml \
#     --out        scoring/single-react/dataset1-r1
#
# Optional:
#   --run-id <id>       record the row under this run_id instead of the one the
#                       submission declares. Use when scoring a submission whose
#                       directory was renamed aside: its run_meta.yaml still
#                       declares the original id, which is another row's key.
#   --allow-key-reuse   proceed when the row being replaced was recorded from a
#                       different directory than the one being scored. Only
#                       correct when that directory legitimately moved.

suppressPackageStartupMessages({
  library(yaml)
})

# Scorer version, recorded on every leaderboard row. Bump whenever a change here
# could move a verdict.
#
# Scorer behaviour in brief: maps each submitted parameter to the sealed truth by
# label, compares estimates (bias, coverage, structure) against truth, writes the
# score report, and appends a row to the leaderboard.

# Canonical engine per instrument version. The engine computes the objective
# function, so rows sharing a methodology_version have to share an engine or the
# batch is not a coherent set. The value is matched with startsWith() against
# run_meta.yaml's rsnlme_version ("RsNLME 3.2.0"), on major.minor. The key is
# "<version>/<engine>", or the bare version for legacy rows.
CANONICAL_ENGINE <- c(v4r = "RsNLME 3.2", "v7/rsnlme" = "RsNLME 3.2")

# The lookup key for a submission: "<version>/<engine>" when run_meta declares an
# engine, else the bare version (every pre-v7 submission).
canonical_key <- function(meta) {
  mv <- meta$methodology_version
  if (is.null(mv)) return(NULL)
  if (!is.null(meta$engine) && nzchar(meta$engine)) {
    return(paste0(mv, "/", tolower(meta$engine)))
  }
  as.character(mv)
}

SCORER_VERSION <- "1.20.0"

script_dir <- function() {
  cmd_args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("^--file=", cmd_args, value = TRUE)
  if (length(file_arg) == 1) {
    return(dirname(normalizePath(sub("^--file=", "", file_arg))))
  }
  "submissions/scripts"
}
source(file.path(script_dir(), "file_lock.R"))
source(file.path(script_dir(), "param_mapping.R"))
# Shared with backfill_leaderboard_fit_metrics.R so a freshly-scored value and
# a backfilled one cannot disagree.
source(file.path(script_dir(), "fit_metrics.R"))
# QPC is read from the submission's own output/vpc/qpc_stats.csv; computing it
# needs the simulation and happens at VPC time (see qpc.R).
source(file.path(script_dir(), "qpc.R"))
# Provenance of the leaderboard key: which directory a recorded row came from,
# and whether appending would overwrite a different submission's result.
source(file.path(script_dir(), "leaderboard_guard.R"))

# This script writes leaderboard/leaderboard.csv via a path relative to the
# working directory. Run from anywhere else and dir.create() + write.csv()
# silently create a stray nested leaderboard/ next to wherever you were
# instead of erroring -- the "Leaderboard updated" message still prints, so
# nothing looks wrong. Fail fast instead.
if (!file.exists("Claude_project_documentation/CONTRACT-v1.md")) {
  stop("score_submission.R must be run from the project root (no ",
       "Claude_project_documentation/CONTRACT-v1.md found relative to the ",
       "current working directory: ", getwd(), "). Running it from any other ",
       "directory writes a stray nested leaderboard/leaderboard.csv instead ",
       "of the real one and still reports success.", call. = FALSE)
}

# ---- parse args ----
args <- commandArgs(trailingOnly = TRUE)
get_arg <- function(flag, default = NULL) {
  i <- which(args == flag)
  if (length(i) == 0) return(default)
  args[i + 1L]
}

sub_dir  <- get_arg("--submission")
truth_path <- get_arg("--truth")
out_dir  <- get_arg("--out")
run_id_override <- get_arg("--run-id")
allow_key_reuse <- "--allow-key-reuse" %in% args
allow_engine_mismatch <- "--allow-engine-mismatch" %in% args

if (is.null(sub_dir) || is.null(truth_path) || is.null(out_dir)) {
  stop("Usage: score_submission.R --submission <dir> --truth <yaml> --out <dir>")
}

# ---- load files ----
truth  <- yaml::read_yaml(truth_path)
meta   <- yaml::read_yaml(file.path(sub_dir, "run_meta.yaml"))
struct <- yaml::read_yaml(file.path(sub_dir, "structure.yaml"))

# ---- canonical-engine enforcement ----
# Deliberately ahead of dir.create(out_dir): a refusal must leave NOTHING behind. An
# empty scoring/<arch>/<run-id>/ reads as a scored run whose artifacts went missing,
# and a refused run would then look like a run that never scored.
# The conformance note for the --allow-engine-mismatch case is appended later, where
# conformance_notes exists.
engine_check <- canonical_engine_problem(CANONICAL_ENGINE,
                                         canonical_key(meta),
                                         meta$rsnlme_version)
if (identical(engine_check$kind, "undeclared")) {
  cat("WARNING: ", engine_check$message, "\n", sep = "")
}
if (identical(engine_check$kind, "mismatch")) {
  if (!allow_engine_mismatch) stop(engine_check$message, call. = FALSE)
  cat("WARNING: ", engine_check$message, "\n", sep = "")
}

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# colClasses is not optional here: read.csv()'s type inference collapses an all-blank
# `label` column to logical NA rather than leaving it "" (same trap documented in
# backfill_parameters.R) -- unpinned, `nzchar(NA_character_)` is TRUE, which silently
# defeated param_mapping.R's classify_sigma_rows() legacy single-unlabeled-sigma
# fallback on every submission with no populated labels. Found live during the
# 2026-08-17 27-row re-scoring sweep (four submissions).
params_path <- file.path(sub_dir, "parameters.csv")
params_classes <- c(param_type = "character", index = "integer",
                    name = "character", label = "character",
                    estimate = "numeric", se = "numeric",
                    rse_pct = "numeric", fixed = "logical",
                    scale = "character")
# `scale` is required as of scorer 1.11.0 but absent from every submission written
# before it. Pin only the columns the file actually has: naming a missing one in
# colClasses merely warns, and a warning in a fitting session reads as a problem
# with the run rather than with the file. Its absence is reported downstream, by
# theta_declared_scales(), as `scale undetermined` on every THETA row.
params_header <- names(read.csv(params_path, nrows = 1, stringsAsFactors = FALSE))
params <- read.csv(params_path, stringsAsFactors = FALSE,
                   colClasses = params_classes[intersect(names(params_classes),
                                                         params_header)])
params$label[is.na(params$label)] <- ""

# ---- declared confidence (passthrough only) ----
# The workflow's own stated certainty, recorded while it was still blinded. This
# is the one quantity in the whole pipeline that cannot be reconstructed after
# the fact, so it is captured now. Missing or malformed is reported, never
# guessed: inventing a plausible rating would fabricate the measurement.
CONF_LEVELS <- c("low", "medium", "high")   # ordered: low is the most hedged
MECH_CONF_FIELDS <- c("elimination", "tmdd", "multi_analyte",
                      "cellular_kinetics")
# The base-structure axes, rated and collapsed the
# same way as MECH_CONF_FIELDS but kept as a separate leaderboard column
# (`confidence_struct`) -- these are not "mechanism recognition" and mixing them
# into `confidence_mech` would break comparability with every row scored before
# this version. Key names match the confidence-block keys, not the field_results
# keys below (`residual` here, `residual.model` there).
STRUCT_CONF_FIELDS <- c("n_cmt", "absorption", "residual")

# Row-level aggregate of the per-parameter [mapping: label|convention|override] tags
# param_mapping.R already attaches to every scored parameter. Ordered worst -> best;
# "missing" (a truth parameter with no mapped row at all) is deliberately excluded --
# it is a completeness gap already surfaced via param_verdict/n_warn, not a
# mapping-method confidence level.
MAPPING_LEVELS <- c("convention", "label", "override")

conformance_notes <- character(0)

norm_conf <- function(x) {
  if (is.null(x) || length(x) != 1L) return(NA_character_)
  v <- tolower(trimws(as.character(x)))
  if (v %in% CONF_LEVELS) v else NA_character_
}

conf_raw <- struct$confidence
conf_overall <- norm_conf(conf_raw$overall)
conf_mech_each <- vapply(MECH_CONF_FIELDS,
                         function(f) norm_conf(conf_raw[[f]]),
                         character(1))
conf_struct_each <- vapply(STRUCT_CONF_FIELDS,
                           function(f) norm_conf(conf_raw[[f]]),
                           character(1))

if (is.null(conf_raw)) {
  conformance_notes <- c(conformance_notes, paste0(
    "structure.yaml has no `confidence:` block; this run is outside the calibration ",
    "analysis."))
} else {
  if (is.na(conf_overall)) {
    conformance_notes <- c(conformance_notes, paste0(
      "confidence.overall is missing or not one of high/medium/low (found: ",
      if (is.null(conf_raw$overall)) "absent" else
        paste(as.character(conf_raw$overall), collapse = " "), ")."))
  }
  bad_mech <- MECH_CONF_FIELDS[is.na(conf_mech_each)]
  if (length(bad_mech) > 0) {
    conformance_notes <- c(conformance_notes, paste0(
      "per-mechanism confidence missing or invalid for: ",
      paste(bad_mech, collapse = ", "),
      ". One rating per mechanism flag is required."))
  }
  bad_struct <- STRUCT_CONF_FIELDS[is.na(conf_struct_each)]
  if (length(bad_struct) > 0) {
    conformance_notes <- c(conformance_notes, paste0(
      "per-structural-axis confidence missing or invalid for: ",
      paste(bad_struct, collapse = ", "),
      ". One rating per structural axis is required."))
  }
}

# The collapsed confidence_mech column was retired in scorer 1.7.0: one column
# could not carry four ratings, and hedging on one axis hid an overconfident
# wrong call on another. conf_mech_each survives -- the score report prints all
# four ratings beside their own outcomes, which is the view that was wanted.

# The minimum (most hedged) rating over the three base-structure axes. The
# equivalent collapse over the four mechanism flags was retired in 1.7.0; this
# one survives because three axes that always apply summarise honestly, whereas
# the mechanism flags are mostly FALSE on the easy rungs and the minimum there
# reported a hedge about a mechanism nobody was claiming.
conf_struct <- if (any(is.na(conf_struct_each))) {
  NA_character_
} else {
  CONF_LEVELS[min(match(conf_struct_each, CONF_LEVELS))]
}

# ---- 5.1 Structural recovery ----
t_struct <- truth$structure
s_model  <- struct$model

scored_fields <- c("n_cmt", "absorption", "elimination")
mech_fields   <- c("residual.model")

field_results <- list()

# scalar fields
for (f in scored_fields) {
  tv <- t_struct[[f]]
  sv <- s_model[[f]]
  field_results[[f]] <- list(
    truth  = tv,
    submission = sv,
    match  = identical(as.character(tv), as.character(sv))
  )
}

# nested: tmdd.present, multi_analyte.present, cellular_kinetics.present
for (mf in c("tmdd", "multi_analyte", "cellular_kinetics")) {
  key <- paste0(mf, ".present")
  tv  <- t_struct[[mf]][["present"]]
  sv  <- s_model[[mf]][["present"]]
  field_results[[key]] <- list(
    truth = tv, submission = sv,
    match = identical(as.logical(tv), as.logical(sv))
  )
}

# residual.model -- compared by variance-structure CLASS, not by spelling.
# `log_additive` and `proportional` are one class (param_mapping.R's
# "residual-model class equivalence" note has the derivation), and BOTH sides go
# through the same canonicalizer: the truth files are sealed, so nothing here may
# assume which of the equivalent spellings any given rung happens to use.
resid_truth <- t_struct$residual$model
resid_sub   <- s_model$residual$model
resid_match <- residual_class_match(resid_truth, resid_sub)
resid_note <- NULL
if (!resid_match) {
  # A miss on this axis is either a real disagreement or a spelling the
  # equivalence table has never seen -- and the second is the failure mode the
  # table exists to remove, so it must not look like the first. Name which.
  unknown_side <- c(
    if (!is.null(resid_truth) && !is_known_residual_class(resid_truth)) "truth",
    if (!is.null(resid_sub) && !is_known_residual_class(resid_sub)) "submission"
  )
  resid_note <- if (is.null(resid_truth) || is.null(resid_sub)) {
    paste0("not declared on the ",
           paste(c(if (is.null(resid_truth)) "truth",
                   if (is.null(resid_sub)) "submission") , collapse = " and "),
           " side, so the axis is unverified rather than wrong")
  } else if (length(unknown_side) > 0) {
    paste0("the ", paste(unknown_side, collapse = " and "),
           " spelling is not in the residual-class equivalence table, so this ",
           "may be a naming gap rather than a wrong answer -- compared ",
           "literally instead")
  } else {
    paste0("different variance structures (",
           canonical_residual_class(resid_truth), " vs ",
           canonical_residual_class(resid_sub), ")")
  }
} else if (!identical(as.character(resid_truth), as.character(resid_sub))) {
  resid_note <- paste0("same variance structure under different names, both ",
                       "canonicalize to `", canonical_residual_class(resid_truth),
                       "`")
}
field_results[["residual.model"]] <- list(
  truth      = resid_truth,
  submission = resid_sub,
  match      = resid_match,
  note       = resid_note
)

# The combined mechanism-recognition flag was retired in scorer 1.7.0. It
# re-tested four fields (elimination + the three .present flags) that
# field_results already compares one by one, so it added no information that
# structural_pct and the per-field bullets do not already carry -- while
# collapsing four independent calls into one pass/fail.

n_match <- sum(vapply(field_results, `[[`, logical(1), "match"))
n_total <- length(field_results)
structural_pct <- round(100 * n_match / n_total, 1)

# ---- 5.2 Parameter recovery ----
truth_theta <- unlist(truth$fixed_effects_natural)   # ka, cl, vc, ...

# Thresholds: THETA pass <20%, warn <50%; OMEGA pass <30%, warn <80%; SIGMA pass <25%, warn <60%
verdict_band <- function(bias_pct, family) {
  thresholds <- list(
    theta = c(pass = 20, warn = 50),
    omega = c(pass = 30, warn = 80),
    sigma = c(pass = 25, warn = 60)
  )
  thr <- thresholds[[family]]
  if (abs(bias_pct) < thr["pass"]) "PASS"
  else if (abs(bias_pct) < thr["warn"]) "WARN"
  else "FAIL"
}

theta_rows <- params[params$param_type == "theta" & !params$fixed, ]
omega_rows <- params[params$param_type == "omega" & !params$fixed, ]
sigma_rows <- params[params$param_type == "sigma" & !params$fixed, ]

# OMEGA diagonals reported as FIXED (not estimated) -- a deliberate parsimony/
# identifiability choice, not a completeness gap, but currently invisible: filtered out of
# omega_rows above like any other fixed row, so a truth key with no unfixed counterpart reads as
# a bare "missing" WARN with no way to tell "declared and fixed" apart from "never declared at
# all". Recorded here so the Caveats section can say which, not guessed at (unlike THETA's
# label-first mapper, this does NOT attempt to match a specific fixed row to a specific truth key
# by position/convention -- that guessing is exactly the class of bug the mapper exists to avoid).
fixed_omega_diag <- params[params$param_type == "omega" & params$fixed &
                            grepl("^OMEGA\\((\\d+),\\1\\)$", params$name), ]

param_results <- list()

# Families/parameters that could NOT be scored, with the reason -- surfaced in the report so a
# verdict derived from a subset of parameters is never mistaken for a complete recovery
# assessment. The label-first mapper below turns most of these into per-parameter
# missing/extra/unmapped notes instead of dropping a whole family at once.
skipped_notes <- character(0)
mapping_notes <- character(0)   # per-parameter mapping confidence, surfaced in Caveats

mapping_override_path <- file.path(dirname(sub_dir), "analysis", "mapping.yml")
mapping_override <- read_mapping_override(mapping_override_path)

# Per-analyte qualifiers, taken from the submission's own declaration or
# from the mapping.yml escape hatch. Empty on a single-analyte rung, where the
# analyte step in the mapper is inert.
analyte_map <- read_analyte_qualifiers(struct, mapping_override)

# --- THETA vs natural-scale truth, mapped label-first (param_mapping.R) ---
nat_names <- names(truth$fixed_effects_natural)
theta_map <- map_theta_rows(theta_rows, nat_names,
                            override = mapping_override,
                            analyte_map = analyte_map)

# A rung whose truth names carry species suffixes cannot be mapped at all
# without knowing which qualifier the submission used for each species. Say so,
# rather than letting a wall of unmapped rows read as a modelling failure.
if (truth_needs_analyte_qualifier(nat_names) && length(analyte_map) == 0) {
  mapping_notes <- c(mapping_notes, paste0(
    "ANALYTE: truth names its parameters per measured species, but this ",
    "submission declares no `label_qualifier` for any analyte ",
    "and no `analytes:` block was supplied in `analysis/mapping.yml`. ",
    "Every species-qualified row below is therefore unmapped for want of a ",
    "declaration, not because the estimate was wrong."))
}

# Which scale each fitted THETA is on, as the submission declared it. Read, never
# inferred -- see param_mapping.R's "declared THETA scale" note for why.
theta_scales <- theta_declared_scales(theta_rows)
unscored_notes <- character(0)   # parameters left unscored, with the reason

# Matches made across an equivalent role pair rather than on the declared role
# itself. Reported per row, never silently: the pair is defensible on a summed
# prediction and indefensible if the model did not actually sum, and only the
# reader can tell which. See param_mapping.R's ROLE_EQUIVALENCE.
role_equiv_rows <- function(map_df, family) {
  flagged <- which(!is.na(map_df$role_note))
  if (length(flagged) == 0) return(character(0))
  sprintf("%s: %s (label %s) -> %s -- %s.",
          family, map_df$name[flagged], shQuote(map_df$label[flagged]),
          map_df$truth_key[flagged], map_df$role_note[flagged])
}
mapping_notes <- c(mapping_notes, role_equiv_rows(theta_map, "THETA"))

dup_theta <- unique(theta_map$truth_key[!is.na(theta_map$truth_key) &
                                        duplicated(theta_map$truth_key)])
if (length(dup_theta) > 0) {
  mapping_notes <- c(mapping_notes, sprintf(
    "THETA: %d row(s) mapped to the same truth parameter(s) %s -- used the highest-confidence match for each.",
    sum(theta_map$truth_key %in% dup_theta, na.rm = TRUE), paste(dup_theta, collapse = ", ")))
}

for (tk in nat_names) {
  matches <- which(theta_map$truth_key == tk)
  if (length(matches) == 0) {
    param_results[[paste0("theta_", tk)]] <- list(
      truth = truth_theta[[tk]], estimate = NA_real_, scale = NA_character_,
      bias_pct = NA_real_, verdict = "MISSING", mapping = "missing")
    next
  }
  best <- best_match(matches, theta_map$confidence)
  row_index <- theta_map$row_index[best]
  row <- theta_rows[row_index, ]
  tv <- truth_theta[[tk]]
  declared <- theta_scales$scale[row_index]
  if (is.na(declared)) {
    unscored_notes <- c(unscored_notes, sprintf(
      "theta_%s (mapped to %s): %s -- reported as `scale undetermined`, not scored.",
      tk, row$name, theta_scales$reason[row_index]))
    param_results[[paste0("theta_", tk)]] <- list(
      truth = tv, estimate = NA_real_, scale = NA_character_,
      bias_pct = NA_real_, verdict = "UNSCORED",
      mapping = theta_map$confidence[best],
      unscored_reason = theta_scales$reason[row_index])
    next
  }
  est_use <- apply_theta_scale(row$estimate, declared)
  bias <- 100 * (est_use - tv) / abs(tv)
  param_results[[paste0("theta_", tk)]] <- list(
    truth = tv, estimate = est_use, scale = declared, bias_pct = round(bias, 1),
    verdict = verdict_band(bias, "theta"), mapping = theta_map$confidence[best])
}
# An unscored family must never read as a complete verdict. The COVERAGE WARNING
# block already exists for exactly this; route the undetermined scales into it
# rather than leaving them only in the per-parameter list.
if (length(unscored_notes) > 0) {
  skipped_notes <- c(skipped_notes, sprintf(
    paste0("THETA: %d parameter(s) were mapped but NOT scored because the ",
           "submission did not declare a usable `scale` (natural|log) for the ",
           "row they mapped to. The scorer no longer infers the scale by trying ",
           "both readings against truth, so an undeclared scale is unscored, ",
           "not guessed."), length(unscored_notes)))
}
unmapped_theta <- theta_map[is.na(theta_map$truth_key), , drop = FALSE]
if (nrow(unmapped_theta) > 0) {
  # A labelled row is not a labelling failure: either truth has no such parameter
  # (the submission fitted something truth does not contain) or the label is one
  # the mapper does not recognise. Only an unlabelled row is a conformance gap.
  labelled <- nzchar(trimws(unmapped_theta$label))
  describe <- function(rows) {
    c(paste(rows$name, collapse = "/"), paste(shQuote(rows$label), collapse = "/"))
  }
  if (any(!labelled)) {
    d <- describe(unmapped_theta[!labelled, , drop = FALSE])
    mapping_notes <- c(mapping_notes, sprintf(
      paste0("THETA: %d row(s) could not be mapped to any truth parameter (name=%s, label=%s) -- ",
             "neither labeled nor a recognized position. ",
             "Not scored as either recovered or extra."),
      sum(!labelled), d[1], d[2]))
  }
  if (any(labelled)) {
    lab_rows <- unmapped_theta[labelled, , drop = FALSE]
    is_family <- vapply(lab_rows$label, known_parameter_family, logical(1))
    if (any(is_family)) {
      d <- describe(lab_rows[is_family, , drop = FALSE])
      mapping_notes <- c(mapping_notes, sprintf(
        paste0("THETA: %d row(s) are EXTRA (name=%s, label=%s): a recognised parameter family that ",
               "truth does not contain -- the submission fitted something the simulator did not have. ",
               "A comment, not a labelling failure; not scored as recovered."),
        sum(is_family), d[1], d[2]))
    }
    if (any(!is_family)) {
      d <- describe(lab_rows[!is_family, , drop = FALSE])
      mapping_notes <- c(mapping_notes, sprintf(
        paste0("THETA: %d labelled row(s) could not be mapped to any truth parameter (name=%s, label=%s). ",
               "Either truth has no such parameter (the submission fitted something truth does not ",
               "contain) or the label is not one the mapper recognises. ",
               "Not scored as either recovered or extra."),
        sum(!is_family), d[1], d[2]))
    }
  }
}
if (nrow(theta_rows) == 0 && length(nat_names) > 0) {
  skipped_notes <- c(skipped_notes,
    "THETA: no non-fixed theta rows found; truth expects one or more -- every THETA reported below as missing.")
}

# --- OMEGA diagonal only (filter off-diagonal covariance rows), mapped label-first ---
omega_diag_rows <- omega_rows[grepl("^OMEGA\\((\\d+),\\1\\)$", omega_rows$name), ]
truth_omega_names <- names(truth$omega_diagonal)
omega_truth <- unlist(truth$omega_diagonal)
omega_map <- map_omega_diag_rows(omega_diag_rows, truth_omega_names,
                                 theta_mapping = theta_map, override = mapping_override,
                                 analyte_map = analyte_map)

mapping_notes <- c(mapping_notes, role_equiv_rows(omega_map, "OMEGA"))

dup_omega <- unique(omega_map$truth_key[!is.na(omega_map$truth_key) &
                                        duplicated(omega_map$truth_key)])
if (length(dup_omega) > 0) {
  mapping_notes <- c(mapping_notes, sprintf(
    "OMEGA: %d row(s) mapped to the same truth parameter(s) %s -- used the highest-confidence match for each.",
    sum(omega_map$truth_key %in% dup_omega, na.rm = TRUE), paste(dup_omega, collapse = ", ")))
}

missing_omega_keys <- character(0)
for (tk in truth_omega_names) {
  matches <- which(omega_map$truth_key == tk)
  if (length(matches) == 0) {
    param_results[[paste0("omega_", tk)]] <- list(
      truth = omega_truth[[tk]], estimate = NA_real_, scale = NA_character_,
      bias_pct = NA_real_, verdict = "MISSING", mapping = "missing")
    missing_omega_keys <- c(missing_omega_keys, tk)
    next
  }
  best <- best_match(matches, omega_map$confidence)
  row <- omega_diag_rows[omega_map$row_index[best], ]
  tv <- omega_truth[[tk]]
  bias <- 100 * (row$estimate - tv) / abs(tv)
  param_results[[paste0("omega_", tk)]] <- list(
    truth = tv, estimate = row$estimate, scale = "variance", bias_pct = round(bias, 1),
    verdict = verdict_band(bias, "omega"), mapping = omega_map$confidence[best])
}
# A missing omega above may be a completeness gap, or it may be a term the submission
# deliberately FIXed for identifiability -- indistinguishable from the missing-verdict text
# alone. Surface the objective fact (the engine's own fixed flag) rather than guess which specific
# missing key it corresponds to.
if (length(missing_omega_keys) > 0 && nrow(fixed_omega_diag) > 0) {
  mapping_notes <- c(mapping_notes, sprintf(
    paste0("OMEGA: %d truth parameter(s) (%s) have no estimated counterpart, AND this submission ",
           "declared %d OMEGA diagonal row(s) FIXED (not estimated): %s. At least some of the ",
           "'missing' verdicts above may be a deliberate identifiability choice, not an oversight -- ",
           "check this submission's `notes`/`EXPLORE.md` before reading them as a gap."),
    length(missing_omega_keys), paste(missing_omega_keys, collapse = ", "),
    nrow(fixed_omega_diag),
    paste(sprintf("%s (label=%s, value=%s)", fixed_omega_diag$name,
                  shQuote(fixed_omega_diag$label), fixed_omega_diag$estimate),
          collapse = "; ")))
}
unmapped_omega <- omega_map[is.na(omega_map$truth_key), , drop = FALSE]
if (nrow(unmapped_omega) > 0) {
  mapping_notes <- c(mapping_notes, sprintf(
    "OMEGA: %d diagonal row(s) could not be mapped to any truth parameter (name=%s, label=%s).",
    nrow(unmapped_omega), paste(unmapped_omega$name, collapse = "/"),
    paste(shQuote(unmapped_omega$label), collapse = "/")))
}

# --- SIGMA: each non-fixed row classified prop/add/unmapped, scored independently ---
# Multi-analyte datasets declare one SIGMA per analyte, all sharing truth's single scalar
# prop_cv -- so each is scored against that same target, not just the first SIGMA row.
if (nrow(sigma_rows) >= 1) {
  # `resid_sub` is the submission's own declared residual class, already read
  # above for the structural axis. Passing it here is what keeps one model from
  # being classified two opposite ways by one scorer: proportional on the
  # structural axis and additive on the SIGMA value.
  sigma_class <- classify_sigma_rows(sigma_rows, resid_sub)
  prop_cv <- truth$residual_registry_override$prop_cv
  add_sd  <- truth$residual_registry_override$add_sd

  for (i in seq_len(nrow(sigma_rows))) {
    role <- sigma_class$role[i]
    est_raw <- sigma_rows$estimate[i]
    label <- sigma_rows$label[i]
    if (role == "prop" && !is.null(prop_cv)) {
      # The SIGMA diagonal is a variance, so the target is prop_cv^2 --
      # stated by the engine's own parameterization, not chosen per submission.
      tv <- prop_cv^2
      scale <- "variance (SIGMA)"
      bias <- 100 * (est_raw - tv) / abs(tv)
      param_results[[paste0("sigma_prop_", i)]] <- list(
        truth = tv, estimate = est_raw, scale = scale, bias_pct = round(bias, 1),
        verdict = verdict_band(bias, "sigma"), mapping = if (nzchar(label)) "label" else "convention")
    } else if (role == "add" && !is.null(add_sd)) {
      tv <- add_sd^2
      bias <- 100 * (est_raw - tv) / abs(tv)
      param_results[[paste0("sigma_add_", i)]] <- list(
        truth = tv, estimate = est_raw, scale = "variance (SIGMA)", bias_pct = round(bias, 1),
        verdict = verdict_band(bias, "sigma"), mapping = "label")
    } else {
      mapping_notes <- c(mapping_notes, sprintf(
        "SIGMA: row %s (label=%s) has no truth counterpart (role=%s) -- not scored, not a failure.",
        sigma_rows$name[i], shQuote(label), role))
    }
  }
} else {
  skipped_notes <- c(skipped_notes,
    "SIGMA: NOT SCORED -- no non-fixed sigma row found.")
}

verdicts <- vapply(param_results, `[[`, character(1), "verdict")

# Row-level mapping confidence: the minimum (most hedged) tag across every
# parameter that was actually mapped. NA if nothing was ("missing"-only or no
# parameters at all) -- NA means nothing was mapped, never that mapping was clean.
mapping_tags <- vapply(param_results, function(p) p$mapping, character(1))
mapping_tags <- mapping_tags[mapping_tags %in% MAPPING_LEVELS]
mapping_confidence <- if (length(mapping_tags) == 0) {
  NA_character_
} else {
  MAPPING_LEVELS[min(match(mapping_tags, MAPPING_LEVELS))]
}

# The collapsed param_verdict was retired in 1.7.0, but the fact it existed to
# protect is not: an empty verdict set must never read as success. It means no
# parameter was compared at all -- e.g. the covariance step aborted and every
# row was flagged fixed (an earlier bug), or the counts never
# reached the truth's expectations at the guards above. With no verdict column,
# n_pass/n_warn/n_fail all come out 0, which is indistinguishable at a glance
# from "nothing went wrong". So the emptiness is stated explicitly instead, in
# the report's own words below, and flagged here on stdout.
SCORED_VERDICTS <- c("PASS", "WARN", "FAIL")
# A truth parameter with no counterpart in the submission is MISSING, not WARN
# (1.16.0). It used to land in n_warn, so `0 PASS / 12 WARN / 0 FAIL` read as
# "twelve compared and all mediocre" when it meant "nothing was comparable" --
# opposite results sharing a column. On some rungs unmapped is the CORRECT
# answer: where truth is parameterized on landmarks and the fit on rate
# constants, the quantities genuinely differ, so no fit quality could map them.
# n_unscored keeps its narrower 1.11.0 meaning (mapped, but scale undeclared).
n_missing <- sum(verdicts == "MISSING")
n_params <- length(verdicts)
n_unscored <- sum(!verdicts %in% c(SCORED_VERDICTS, "MISSING"))
params_not_scored <- !any(verdicts %in% SCORED_VERDICTS)
if (params_not_scored) {
  cat("NOTE: no parameter was compared against truth -- this is not a pass.
")
}
if (n_unscored > 0) {
  cat("NOTE:", n_unscored,
      "parameter(s) were mapped but left unscored (scale undetermined).\n")
}

# ---- 5.3 Fit-quality metrics (operational, never scored) ----
# How good is the fit, as distinct from how close the structure came. Every one
# is NA when its source artifact is absent: an unavailable diagnostic is absent,
# never a flattering zero. Worst-case rather than mean throughout -- a mean
# hides one catastrophic parameter behind several well-recovered ones.

# Worst |bias| across the parameters that were actually mapped and compared. A
# "missing" parameter contributes no bias and must not read as 0%.
all_bias <- vapply(param_results, function(p) {
  if (is.null(p$bias_pct)) NA_real_ else as.numeric(p$bias_pct)
}, numeric(1))
max_abs_bias_pct <- if (all(is.na(all_bias))) {
  NA_real_
} else {
  round(max(abs(all_bias), na.rm = TRUE), 1)
}

# Everything else comes from the submission's own artifacts, via the shared
# implementation in fit_metrics.R.
fitm <- compute_fit_metrics(sub_dir, params = params)
max_rse_pct        <- fitm$max_rse_pct
max_abs_shrink_pct <- fitm$max_abs_shrink_pct
gof_r2             <- fitm$gof_r2
gof_slope          <- fitm$gof_slope
vpc_cov <- c(p05 = fitm$vpc_cov_p05, p50 = fitm$vpc_cov_p50,
             p95 = fitm$vpc_cov_p95)
qpc <- read_qpc_stats(file.path(sub_dir, "vpc"))

# ---- build leaderboard row ----
# `converged` alone can be TRUE for fits the engine itself flagged.
# covariance_step and minimization_problems carry that signal onto the
# comparison surface instead of leaving it buried in the run log.
cov_step <- if (!is.null(meta$covariance_step)) {
  meta$covariance_step
} else {
  "unknown"
}
min_problems <- if (!is.null(meta$minimization_problems)) {
  as.character(meta$minimization_problems)
} else {
  "unknown"
}

# vpc_performed/n_vpc_candidates: NA -- not FALSE/0 -- when absent from run_meta.yaml. A missing field
# means "never asked", which is a different fact from "asked and not done".
# Assigning meta$vpc_performed directly would drop the column entirely when
# NULL (a workflow that hasn't adopted the field yet), and rbind() against an
# already-backfilled leaderboard.csv requires every row to carry the same
# columns -- same trap covariance_step/tokens_total already guard against.
vpc_performed <- if (!is.null(meta$vpc_performed)) as.logical(meta$vpc_performed) else NA
n_vpc_candidates <- if (!is.null(meta$n_vpc_candidates)) as.integer(meta$n_vpc_candidates) else NA_integer_

# tokens_scope is not decoration. A `main_thread_only` figure omits every
# sub-agent, so it understates the fan-out architectures specifically --
# comparing one against a `complete` figure is biased in their favour.
tokens_total <- if (!is.null(meta$tokens_total)) meta$tokens_total else NA_real_
tokens_scope <- if (!is.null(meta$tokens_scope)) {
  meta$tokens_scope
} else {
  "unrecorded"
}
if (tokens_scope == "unrecorded" || is.na(tokens_total)) {
  cat("NOTE: this submission records no usable token total",
      "(tokens_scope=unrecorded).\n")
}

# Which directory produced this row, and under which key it is filed.
#
# `run_id` normally comes from the submission itself, but a submission keeps
# declaring its original id after its directory has been renamed aside, and that
# id is another row's key. --run-id states the intended key explicitly; the
# submission's own run_meta.yaml is never edited, since it is sealed at
# submission time and is the fitting side's record, not the scorer's.
sub_path <- relative_submission_path(sub_dir)
lb_run_id <- if (!is.null(run_id_override)) run_id_override else meta$run_id

lb_row <- data.frame(
  architecture      = meta$architecture,
  run_id            = lb_run_id,
  model             = if (!is.null(meta$model)) meta$model else "unknown",
  # Sits beside `model` because it answers the same question -- what produced
  # this fit. Carried through from run_meta.yaml.
  rsnlme_version    = if (!is.null(meta$rsnlme_version)) {
    meta$rsnlme_version
  } else {
    "unknown"
  },
  # Beside the other "what produced this row" fields, and load-bearing rather
  # than informational: the dedup key alone cannot tell two submissions apart
  # when both declare the same run_id, and this is what distinguishes them.
  submission_path   = sub_path,
  # Ahead of the scored block it qualifies: which engine produced these numbers.
  scorer_version    = SCORER_VERSION,
  structural_pct    = structural_pct,
  # Each confidence column sits beside the verdict it qualifies. NA means the
  # workflow never declared one -- not that it was confident.
  confidence_overall = conf_overall,
  confidence_struct = conf_struct,
  # Retired in scorer 1.7.0. The columns stay -- the recorded rows keep their
  # history and rbind() against them still lines up -- but nothing computes
  # them. mechanism_recog re-tested four of the seven fields structural_pct
  # already counts; confidence_mech and param_verdict were lossy collapses of
  # detail the score report prints in full.
  mechanism_recog   = NA_character_,
  confidence_mech   = NA_character_,
  param_verdict     = NA_character_,
  n_pass            = sum(verdicts == "PASS"),
  n_warn            = sum(verdicts == "WARN"),
  n_fail            = sum(verdicts == "FAIL"),
  # Beside the three counts it qualifies (added 1.11.0). Without it a row whose
  # THETAs were all left unscored for want of a `scale` declaration is
  # indistinguishable from one that had no parameters to compare -- the same
  # "subset reported as a complete verdict" failure the COVERAGE WARNING guards
  # against, one level up at the leaderboard.
  n_unscored        = n_unscored,
  # Both added 1.16.0. n_missing separates "no counterpart in the submission"
  # from "compared and inaccurate"; n_params is the denominator, which is not
  # recoverable from the three counts and is not even constant within a rung --
  # observed 5 to 19 across rows, and 19 vs 16 for two architectures on the same
  # rung. Without it no rate can be computed from the leaderboard alone.
  n_missing         = n_missing,
  n_params          = n_params,
  # Fit quality -- operational, never scored.
  max_abs_bias_pct  = max_abs_bias_pct,
  max_rse_pct       = max_rse_pct,
  max_abs_shrink_pct = max_abs_shrink_pct,
  gof_r2            = gof_r2,
  gof_slope         = gof_slope,
  converged         = as.character(meta$converged),
  covariance_step   = cov_step,
  minimization_problems = min_problems,
  # Operational, never scored -- see the vpc_performed/n_vpc_candidates
  # comment above. NA means never asked, not "asked and skipped".
  vpc_performed     = vpc_performed,
  n_vpc_candidates  = n_vpc_candidates,
  # Beside the flag they quantify: vpc_performed says whether a VPC was done,
  # these say how well it went. NA where no VPC stats CSV exists.
  vpc_cov_p05       = vpc_cov[["p05"]],
  vpc_cov_p50       = vpc_cov[["p50"]],
  vpc_cov_p95       = vpc_cov[["p95"]],
  # Added 1.17.0. The composite QPC score (lower is better) and the six penalties
  # it weights; NA where qpc_stats.csv was never written.
  qpc_score         = qpc$qpc_score,
  qpc_pen_cov_med   = qpc$pen_cov_med,
  qpc_pen_cov_tail  = qpc$pen_cov_tail,
  qpc_pen_mae       = qpc$pen_mae,
  qpc_pen_drift     = qpc$pen_drift,
  qpc_pen_sharp     = qpc$pen_sharp,
  qpc_pen_interval  = qpc$pen_interval,
  final_ofv        = if (!is.null(meta$final_ofv)) meta$final_ofv else NA_real_,
  # The row-level collapse of the per-parameter [mapping: ...] tags above.
  mapping_confidence = mapping_confidence,
  wall_clock_sec    = meta$wall_clock_sec,
  n_rsnlme_runs     = meta$n_rsnlme_runs,
  # Retired in scorer 1.7.0 alongside the three columns above -- a turn count
  # is a model-defined granularity that was never comparable across
  # architectures, so the column was measuring the definition, not the work.
  n_agent_turns     = NA_integer_,
  tokens_total      = tokens_total,
  tokens_scope      = tokens_scope,
  # Provenance of the *methodology*, as distinct from scorer_version (this
  # engine) and rsnlme_version (the fitting engine). Both columns existed in
  # leaderboard.csv from the backfill that introduced them but nothing emitted
  # them, so every append after that backfill died in rbind() on a column-count
  # mismatch. Read from the submission's own run_meta.yaml, NA when it declares
  # neither -- an invented provenance value is worse than a missing one, since
  # nothing downstream can tell them apart.
  methodology_version = if (!is.null(meta$methodology_version)) {
    as.character(meta$methodology_version)
  } else {
    NA_character_
  },
  git_commit        = if (!is.null(meta$git_commit)) {
    as.character(meta$git_commit)
  } else {
    NA_character_
  },
  # 1.20.0: which estimation engine fitted the row, explicit rather than inferred
  # from rsnlme_version, and the replicate number of a repeated cell (1 when the
  # submission declares none). replicate is part of the dedup key.
  engine            = if (!is.null(meta$engine)) {
    tolower(as.character(meta$engine))
  } else if (!is.null(meta$rsnlme_version) &&
             startsWith(as.character(meta$rsnlme_version), "RsNLME")) {
    "rsnlme"
  } else {
    "rsnlme"
  },
  replicate         = if (!is.null(meta$replicate)) {
    as.integer(meta$replicate)
  } else {
    1L
  },
  stringsAsFactors  = FALSE
)

# The read-modify-write below is not atomic: two scorers finishing together
# interleave and the second write drops the first one's result row. Held under
# an advisory lock so concurrent fitting sessions no longer need staggering by
# hand. See file_lock.R.
lb_path <- "leaderboard/leaderboard.csv"
dir.create("leaderboard", showWarnings = FALSE)
# Engine mismatch was already decided (and possibly refused) before out_dir was
# created; here it only needs recording on the row.
if (identical(engine_check$kind, "mismatch")) {
  conformance_notes <- c(conformance_notes, paste0(
    "engine mismatch recorded with --allow-engine-mismatch: ",
    meta$methodology_version, " expects engine ",
    unname(CANONICAL_ENGINE[canonical_key(meta)]),
    ".x, this row is ", meta$rsnlme_version))
}

with_file_lock(lb_path, {
  if (file.exists(lb_path)) {
    existing <- read.csv(lb_path, stringsAsFactors = FALSE)

    # The delete-then-append below is how a re-score replaces its own row. It
    # is also how a submission that merely shares a key silently destroys
    # someone else's result, so the two cases are separated here before
    # anything is removed.
    conflict <- leaderboard_key_conflict(existing, lb_row$architecture,
                                         lb_row$run_id, lb_row$model, sub_path,
                                         lb_row$methodology_version,
                                         lb_row$rsnlme_version,
                                         lb_row$replicate)
    if (length(conflict) > 0 && !allow_key_reuse) {
      stop("this submission would overwrite a leaderboard row recorded from a ",
           "different directory.\n",
           "  key      : ", lb_row$architecture, " / ", lb_row$run_id, " / ",
           lb_row$model, "\n",
           "  recorded : ", paste(conflict, collapse = "\n             "), "\n",
           "  scoring  : ", sub_path, "\n",
           "A renamed-aside submission keeps declaring its original run_id, so ",
           "it claims the live row's key.\n",
           "Either file this result under its own key:\n",
           "  --run-id <id>            (e.g. the directory name it now lives ",
           "under)\n",
           "or, if that directory legitimately moved and the recorded row is ",
           "this same result:\n",
           "  --allow-key-reuse", call. = FALSE)
    }
    if (length(conflict) > 0) {
      cat("WARNING: replacing a row recorded from", paste(conflict, collapse = ", "),
          "with one from", sub_path, "(--allow-key-reuse given).\n")
    }

    # The dedup key. methodology_version and rsnlme_version belong here: without
    # them, refitting one rung under a new instrument or a new engine build
    # DELETES the older row instead of letting both coexist. Guard against a column that predates the schema.
    drop_row <- existing$architecture == lb_row$architecture &
      existing$run_id == lb_row$run_id &
      existing$model == lb_row$model
    for (nm in c("methodology_version", "rsnlme_version", "replicate")) {
      if (nm %in% names(existing)) {
        drop_row <- drop_row &
          as.character(existing[[nm]]) == as.character(lb_row[[nm]])
      }
    }
    drop_row[is.na(drop_row)] <- FALSE
    existing <- existing[!drop_row, ]

    # Both directions of column mismatch, named. A header-only leaderboard
    # (nrow 0) is still checked: its header IS the frozen column set, and an
    # append that disagrees with it is the mismatch this guards, not a
    # first-write to be waved through.
    col_diff <- leaderboard_column_diff(existing, lb_row)
    col_msg <- leaderboard_column_message(col_diff, lb_path)
    if (length(col_msg) > 0) {
      stop("leaderboard column mismatch -- nothing was written.\n  - ",
           paste(col_msg, collapse = "\n  - "), call. = FALSE)
    }
    # Column *order* is not a mismatch (rbind matches by name), but keeping the
    # written file in the scorer's own order means the header never drifts from
    # the row layout below it.
    write.csv(rbind(existing[, names(lb_row), drop = FALSE], lb_row), lb_path,
              row.names = FALSE, quote = FALSE)
  } else {
    write.csv(lb_row, lb_path, row.names = FALSE, quote = FALSE)
  }
})
cat("Leaderboard updated:", lb_path, "\n")

# ---- score report ----
lines <- c(
  paste0("# Score report: ", meta$architecture, " / ", lb_run_id),
  "",
  paste0("Generated: ", format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")),
  paste0("Submission: ", sub_path),
  if (!identical(lb_run_id, meta$run_id)) {
    paste0("Filed under run_id `", lb_run_id, "`; the submission declares `",
           meta$run_id, "`.")
  },
  paste0("Scorer version: ", SCORER_VERSION,
         "  (rows produced by different versions are not automatically comparable)"),
  ""
)
if (length(conformance_notes) > 0) {
  lines <- c(lines,
    paste0("> **CONFORMANCE WARNING.** ", length(conformance_notes),
           " required field(s) were missing or malformed in this submission. ",
           "The row was still written, with the affected values left empty -- ",
           "empty means *not declared*, never a default."),
    "")
  for (s in conformance_notes) lines <- c(lines, paste0("> - ", s))
  lines <- c(lines, "")
}
lines <- c(lines,
  "## Structural recovery",
  paste0("**Match: ", n_match, "/", n_total, " fields (", structural_pct, "%)**"),
  ""
)
for (nm in names(field_results)) {
  r <- field_results[[nm]]
  icon <- if (r$match) "PASS" else "FAIL"
  # `note` says why two spellings agreed, or why a miss is a naming gap rather
  # than a wrong answer. Only residual.model sets one today.
  lines <- c(lines, sprintf("- %s `%s`: truth=`%s` submission=`%s`%s",
                             icon, nm, r$truth, r$submission,
                             if (!is.null(r$note)) {
                               paste0(" -- ", r$note)
                             } else {
                               ""
                             }))
}
lines <- c(lines, "")

# ---- declared confidence, printed per flag beside that flag's own outcome ----
# Reported, not scored.
# The per-flag view is the point -- the leaderboard's single confidence_mech
# column is a lossy minimum, and an overconfident wrong call on one axis is
# invisible in it if another axis was hedged.
mech_correct <- c(
  elimination       = field_results[["elimination"]]$match,
  tmdd              = field_results[["tmdd.present"]]$match,
  multi_analyte     = field_results[["multi_analyte.present"]]$match,
  cellular_kinetics = field_results[["cellular_kinetics.present"]]$match
)
lines <- c(lines,
  "### Declared confidence (recorded, not scored)",
  paste0("- Overall structural call: **",
         if (is.na(conf_overall)) "not declared" else conf_overall, "**"),
  "")
for (f in MECH_CONF_FIELDS) {
  lines <- c(lines, sprintf("- `%s`: declared %s, outcome %s", f,
    if (is.na(conf_mech_each[[f]])) "**not declared**" else
      paste0("**", conf_mech_each[[f]], "**"),
    if (isTRUE(mech_correct[[f]])) "PASS" else "FAIL"))
}
disagree <- character(0)
for (f in MECH_CONF_FIELDS) {
  cf <- conf_mech_each[[f]]
  if (is.na(cf)) next
  if (!isTRUE(mech_correct[[f]]) && cf == "high") {
    disagree <- c(disagree, paste0("`", f,
      "`: declared **high** and wrong -- a confident miss"))
  } else if (isTRUE(mech_correct[[f]]) && cf == "low") {
    disagree <- c(disagree, paste0("`", f,
      "`: declared **low** and right -- correct but hedged"))
  }
}
if (length(disagree) > 0) {
  lines <- c(lines, "",
    "Where the declared confidence and the outcome disagree:")
  for (d in disagree) lines <- c(lines, paste0("- ", d))
  lines <- c(lines, "",
    paste0("These are observations, not a score. Formal calibration ",
           "(is this workflow's confidence trustworthy across runs?) is a v2 ",
           "metric and needs more than one run to mean anything."))
}

# ---- declared confidence over the base-structure axes ----
# Same per-flag treatment as the mechanism block above, over n_cmt/absorption/
# residual instead -- these carry a majority of observed structural misses but
# had no confidence rating before this version. field_results uses "residual.model",
# not "residual" -- keep the lookup explicit rather than assuming the names match.
struct_field_key <- c(n_cmt = "n_cmt", absorption = "absorption",
                      residual = "residual.model")
struct_correct <- vapply(STRUCT_CONF_FIELDS,
  function(f) isTRUE(field_results[[struct_field_key[[f]]]]$match), logical(1))
lines <- c(lines,
  "### Declared confidence (base structural axes)",
  paste0("- Structural-axis summary (leaderboard `confidence_struct`, = most ",
         "hedged of the three below): **",
         if (is.na(conf_struct)) "not declared" else conf_struct, "**"),
  "")
for (f in STRUCT_CONF_FIELDS) {
  lines <- c(lines, sprintf("- `%s`: declared %s, outcome %s", f,
    if (is.na(conf_struct_each[[f]])) "**not declared**" else
      paste0("**", conf_struct_each[[f]], "**"),
    if (isTRUE(struct_correct[[f]])) "PASS" else "FAIL"))
}
disagree_struct <- character(0)
for (f in STRUCT_CONF_FIELDS) {
  cf <- conf_struct_each[[f]]
  if (is.na(cf)) next
  if (!isTRUE(struct_correct[[f]]) && cf == "high") {
    disagree_struct <- c(disagree_struct, paste0("`", f,
      "`: declared **high** and wrong -- a confident miss"))
  } else if (isTRUE(struct_correct[[f]]) && cf == "low") {
    disagree_struct <- c(disagree_struct, paste0("`", f,
      "`: declared **low** and right -- correct but hedged"))
  }
}
if (length(disagree_struct) > 0) {
  lines <- c(lines, "",
    "Where the declared confidence and the outcome disagree:")
  for (d in disagree_struct) lines <- c(lines, paste0("- ", d))
}

mapping_confidence_source <- if (length(mapping_tags) == 0) {
  ""
} else {
  dragged_by <- names(param_results)[vapply(param_results, `[[`, character(1), "mapping") == mapping_confidence]
  paste0(" (set by: ", paste(dragged_by, collapse = ", "), ")")
}

lines <- c(lines, "",
           "## Parameter recovery",
           paste0("Mapping confidence (leaderboard `mapping_confidence`, = most hedged of ",
                  "the per-parameter tags below; excludes MISSING parameters): **",
                  if (is.na(mapping_confidence)) "not applicable" else mapping_confidence, "**",
                  mapping_confidence_source,
                  " -- one family's most-hedged tag can drag the whole row's rating down even ",
                  "when every other family mapped by `label`; the ",
                  "per-parameter `[mapping: ...]` tags below are the row-by-row detail this ",
                  "single figure collapses."),
           "")
if (length(skipped_notes) > 0) {
  lines <- c(lines,
    paste0("> **COVERAGE WARNING -- this verdict is incomplete.** ",
           length(skipped_notes), " parameter family/families could not be scored, so the ",
           "verdict above is based only on the families that were. Treat it as a lower bound ",
           "on what went wrong, not as a complete recovery assessment."),
    "")
  for (s in skipped_notes) lines <- c(lines, paste0("> - ", s))
  lines <- c(lines, "")
}
if (length(param_results) == 0) {
  lines <- c(lines,
    "**No parameter was compared against truth.** This is not a pass -- it means the",
    "estimated parameter set could not be matched to the sealed truth at all. Check, in order:",
    "",
    paste0("- Did the covariance step run? `parameters.csv` rows with `fixed=TRUE` and `se=NA` ",
           "throughout indicate an aborted/omitted covariance step; fixed rows are excluded from scoring."),
    paste0("- Do the THETA/OMEGA counts reach what truth expects? ",
           "thetas found (non-fixed) = ", nrow(theta_rows),
           ", truth expects ", length(nat_names),
           "; omega diagonals found = ", nrow(omega_diag_rows),
           ", truth expects ", length(omega_truth),
           "; sigma rows found = ", nrow(sigma_rows), "."),
    "")
}
for (nm in names(param_results)) {
  r <- param_results[[nm]]
  if (identical(r$verdict, "UNSCORED")) {
    # Visible as its own line, never dropped: a parameter family missing from the
    # report reads as a complete verdict over everything truth declared.
    lines <- c(lines, sprintf(
      "- UNSCORED `%s`: truth=%s, scale undetermined -- %s  [mapping: %s]",
      nm, round(r$truth, 4), r$unscored_reason,
      if (!is.null(r$mapping)) r$mapping else "position"))
  } else if (is.na(r$estimate)) {
    lines <- c(lines, sprintf(
      "- %s `%s`: truth=%s, MISSING -- no fitted parameter mapped to this truth value",
      r$verdict, nm, round(r$truth, 4)))
  } else {
    lines <- c(lines, sprintf(
      "- %s `%s`: truth=%s, est=%s (%s), bias=%.1f%%  [mapping: %s]",
      r$verdict, nm, round(r$truth, 4), round(r$estimate, 4), r$scale, r$bias_pct,
      if (!is.null(r$mapping)) r$mapping else "position"))
  }
}
if (length(unscored_notes) > 0) {
  lines <- c(lines, "",
    paste0("### Not scored -- scale undetermined (", length(unscored_notes), ")"),
    paste0("Each parameter below was mapped to a truth value but carries no ",
           "usable `scale` declaration (`natural` or `log`) in `parameters.csv`, ",
           "so the fitted estimate cannot be put on truth's scale. The scorer ",
           "does not try both readings and keep the closer one -- that would let ",
           "the sealed value choose the measurement. These count as UNSCORED, ",
           "not as PASS/WARN/FAIL and not as missing."),
    "")
  for (n in unscored_notes) lines <- c(lines, paste0("- ", n))
}
if (length(mapping_notes) > 0) {
  lines <- c(lines, "",
    "## Caveats",
    paste0("- Mapping confidence: parameters above are tagged `[mapping: label|convention|",
           "override]` -- `label` is a direct or alias/qualifier match ",
           "on the row's own `;[LABEL]`, `convention` fell back to the positional ",
           "table, `override` came from a cached `mapping.yml`. The notes below were NOT scored ",
           "either way (not counted as PASS/WARN/FAIL, not counted as missing):"),
    "")
  for (n in mapping_notes) lines <- c(lines, paste0("- ", n))
}
if (cov_step != "successful") {
  lines <- c(lines, "",
    paste0("> **Covariance step ", cov_step, ".** No standard errors were ",
           "produced, so this run supports no claim about parameter ",
           "*precision* -- only about the point estimates compared above. ",
           "Parameters held FIXED in the fit are excluded from ",
           "scoring; the fit's own fixed-parameter flags are the ",
           "source for that, so an aborted covariance step no longer empties ",
           "the scored set."),
    "")
}
# Fit quality reads as its own section rather than being folded into
# Operational: these are statements about the fit, not about the run.
fmt_num <- function(x, unit = "") {
  if (is.na(x)) "not available" else paste0(x, unit)
}
lines <- c(lines, "",
           "## Fit quality",
           paste0("- Worst |parameter bias|: ", fmt_num(max_abs_bias_pct, "%")),
           paste0("- Worst RSE: ", fmt_num(max_rse_pct, "%"),
                  if (is.na(max_rse_pct)) " (no standard errors)" else ""),
           paste0("- Worst |ETA shrinkage|: ", fmt_num(max_abs_shrink_pct, "%")),
           paste0("- DV~IPRED: R-squared ", fmt_num(gof_r2),
                  ", slope ", fmt_num(gof_slope)),
           paste0("- VPC bin coverage (observed percentile inside the simulated ",
                  "interval): 5th ", fmt_num(vpc_cov[["p05"]]),
                  ", median ", fmt_num(vpc_cov[["p50"]]),
                  ", 95th ", fmt_num(vpc_cov[["p95"]])),
           paste0("- QPC score (prediction-corrected VPC, lower is better): ",
                  fmt_num(qpc$qpc_score),
                  if (is.na(qpc$qpc_score)) " (no qpc_stats.csv)" else ""),
           "")
lines <- c(lines, "",
           "## Operational",
           paste0("- Converged: ", meta$converged),
           paste0("- Covariance step: ", cov_step),
           paste0("- Minimization caveat: ", min_problems,
                  if (identical(min_problems, "TRUE")) {
                    " (HOWEVER, PROBLEMS OCCURRED WITH THE MINIMIZATION)"
                  } else {
                    ""
                  }),
           paste0("- OFV: ", if (!is.null(meta$final_ofv)) meta$final_ofv else "NA"),
           paste0("- VPC performed: ", if (is.na(vpc_performed)) "not recorded" else vpc_performed,
                  if (!is.na(n_vpc_candidates)) paste0(" (", n_vpc_candidates, " candidate(s))") else ""),
           paste0("- RsNLME runs: ", meta$n_rsnlme_runs),
           paste0("- Tokens: ",
                  if (is.na(tokens_total)) "not recorded" else
                    format(tokens_total, big.mark = ","),
                  " (scope: ", tokens_scope,
                  if (identical(tokens_scope, "main_thread_only")) {
                    " -- sub-agent usage MISSING, understates this architecture"
                  } else {
                    ""
                  }, ")"),
           paste0("- Wall clock: ", meta$wall_clock_sec, " s"))

writeLines(lines, file.path(out_dir, "score_report.md"))
cat("Score report written:", file.path(out_dir, "score_report.md"), "\n")
cat(sprintf("\n=== RESULT: %s ===\n", lb_run_id))
cat(sprintf("  Structural: %d/%d (%.0f%%) | params PASS/WARN/FAIL: %d/%d/%d%s%s\n",
            n_match, n_total, structural_pct,
            sum(verdicts == "PASS"), sum(verdicts == "WARN"),
            sum(verdicts == "FAIL"),
            if (n_missing > 0) {
              sprintf(" | MISSING: %d of %d (no counterpart in the submission)",
                      n_missing, n_params)
            } else {
              ""
            },
            if (n_unscored > 0) {
              sprintf(" | UNSCORED: %d (scale undetermined)", n_unscored)
            } else {
              ""
            }))
cat(sprintf("  Fit: worst bias %s | worst RSE %s | worst shrink %s | R2 %s slope %s\n",
            fmt_num(max_abs_bias_pct, "%"), fmt_num(max_rse_pct, "%"),
            fmt_num(max_abs_shrink_pct, "%"), fmt_num(gof_r2), fmt_num(gof_slope)))
cat(sprintf("  Declared confidence: overall=%s | structural=%s | scorer v%s\n",
            if (is.na(conf_overall)) "not declared" else conf_overall,
            if (is.na(conf_struct)) "not declared" else conf_struct,
            SCORER_VERSION))
if (length(conformance_notes) > 0) {
  cat("  CONFORMANCE WARNING:", length(conformance_notes),
      "required field(s) missing/malformed -- see the score report.\n")
}
